"""Motion for the Reels and TikToks.

A post is a page. To make it move, the page is split into its parts (the sign, the headline, each
sticker and its price tag, each board row, the ticket lines, the card, the footer, the logo). Each part is
captured on a transparent background by Chrome, once, and then animated here with Pillow: parts pop in one
after another down the page (stickers spin in, rows slide from the sides, the logo drops and bounces), the
stickers float and the logo and footer pulse while it plays, and the camera pushes in slowly. The frames go
straight to ffmpeg. The result is silent, 1080 x 1920, 30 fps, H.264, 8 seconds.

The layout is the story size, so the Reels and TikTok interface zones stay clear.

When every part has arrived (and with the idle motion and the camera push off) the frame is the still post:
test_motion checks that, so the parts really are the post and nothing is lost in the split.
"""

import html as htmllib
import json
import math
import os
import subprocess
from dataclasses import dataclass
from pathlib import Path

import paths  # noqa: F401

from PIL import Image

DURATION = 8.0
FPS = 30
PAD = 32                    # room around a part for its hard shadow
ENTRANCE = 0.55             # seconds a part takes to arrive
LOGO_ENTRANCE = 0.9
SEL = (".brand-logo, .foot > *, .signboard, .head, .dishname, .support, .sticker, .tagp, .hero-fig, .hero-tag, "
       ".board, .board-head, .row, .sum, .ticket, .lines li, .result, .calc, .mac, .mark, .chips, .stage > .chip, .ing")

SPIN = {"sticker", "tagp", "hero-tag", "mark"}
SIDE = {"row", "mac", "calc", "chips", "chip", "board-head", "sum"}
FLOAT = {"sticker", "mark", "hero-tag"}
FOOTER = {"ask", "badges", "foot-item"}

# Runs inside the page, three ways chosen by the URL fragment: #info lists the parts and where they are,
# #bg draws the page without them, #layer-N draws only part N (and its non-part descendants) on transparent.
PAGE_SCRIPT = """<script>
(function () {
  var mode = location.hash.slice(1) || 'info';
  var st = document.createElement('style');
  st.textContent = '*{animation:none!important;transition:none!important}';
  document.head.appendChild(st);
  var els = Array.prototype.slice.call(document.querySelectorAll(%(sel)s));
  els.forEach(function (e, i) { e.setAttribute('data-layer', String(i)); });
  window.addEventListener('load', function () {
    var css = '';
    if (mode === 'info') {
      var out = els.map(function (e, i) {
        var r = e.getBoundingClientRect(), p = e.parentElement ? e.parentElement.closest('[data-layer]') : null;
        return {i: i, parent: p ? Number(p.getAttribute('data-layer')) : null, cls: String(e.className || ''),
                rect: [r.left, r.top, r.width, r.height]};
      });
      var pre = document.createElement('pre'); pre.id = 'layers'; pre.textContent = JSON.stringify(out);
      document.body.appendChild(pre);
    } else if (mode === 'bg') {
      css = '[data-layer]{visibility:hidden!important}';
    } else {
      var n = mode.slice(6);
      css = 'html,body,.post,.content,main{background:transparent!important}' +
            'body *{visibility:hidden!important}' +
            '[data-layer="' + n + '"],[data-layer="' + n + '"] *{visibility:visible!important}' +
            '[data-layer="' + n + '"] [data-layer],[data-layer="' + n + '"] [data-layer] *{visibility:hidden!important}';
    }
    if (css) { var s2 = document.createElement('style'); s2.textContent = css; document.head.appendChild(s2); }
  });
})();
</script>"""


# ------------------------------------------------------------------------- maths ---

def clamp(x, lo, hi):
    return lo if x < lo else hi if x > hi else x


def ease_out_cubic(u):
    u = clamp(u, 0.0, 1.0)
    return 1 - (1 - u) ** 3


def ease_out_back(u, s=2.2):
    u = clamp(u, 0.0, 1.0)
    return 1 + (s + 1) * (u - 1) ** 3 + s * (u - 1) ** 2


def ease_out_bounce(u):
    u = clamp(u, 0.0, 1.0)
    n, d = 7.5625, 2.75
    if u < 1 / d:
        return n * u * u
    if u < 2 / d:
        u -= 1.5 / d
        return n * u * u + 0.75
    if u < 2.5 / d:
        u -= 2.25 / d
        return n * u * u + 0.9375
    u -= 2.625 / d
    return n * u * u + 0.984375


def camera_zoom(t, duration):
    """A slow push-in: 1.0 to 1.05 over the scene."""
    return 1.0 + 0.05 * clamp(t / duration, 0.0, 1.0)


def _tokens(info):
    return set(str(info.get("cls", "")).split())


def schedule(infos, duration):
    """When each part starts to arrive: the logo first, the footer straight after, the rest in reading
    order down the page, nested parts (a price tag on its sticker) after the part they sit on."""
    start = {}
    tops = []
    for info in infos:
        tokens = _tokens(info)
        if "brand-logo" in tokens:
            start[info["i"]] = 0.0
        elif tokens & FOOTER:
            start[info["i"]] = 0.15
        elif info["parent"] is None:
            tops.append(info)
    step = min(0.34, 3.4 / max(len(tops), 1))
    for k, info in enumerate(tops):
        start[info["i"]] = 0.45 + step * k
    seen = {}
    for info in infos:
        parent = info["parent"]
        if parent is None or info["i"] in start:
            continue
        k = seen.get(parent, 0)
        seen[parent] = k + 1
        base = start.get(parent, 0.45)
        start[info["i"]] = min(base + 0.55 + 0.16 * k, duration - 2.0)
    for info in infos:
        start[info["i"]] = min(start.get(info["i"], 0.45), duration - 2.0)
    return start


def part_state(info, t, start, idle, phase, duration=DURATION):
    """How one part looks at time t: alpha, scale, offset, tilt, and the float it adds when idle."""
    tokens = _tokens(info)
    logo = "brand-logo" in tokens
    length = LOGO_ENTRANCE if logo else ENTRANCE
    u = clamp((t - start) / length, 0.0, 1.0)
    state = {"alpha": clamp(u * (6 if logo else 4), 0.0, 1.0), "scale": 1.0, "dx": 0.0, "dy": 0.0, "angle": 0.0, "idle_dy": 0.0,
             "push": 1.0}
    if u <= 0:
        state["alpha"] = 0
        return state
    inv = 1 - ease_out_cubic(u)
    if logo:
        state["dy"] = -280 * (1 - ease_out_bounce(u))
    elif tokens & SPIN:
        state["scale"] = 0.45 + 0.55 * ease_out_back(u)
        state["angle"] = inv * (-16 if phase < 0.5 else 16)
        state["dy"] = 44 * inv
    elif tokens & SIDE:
        state["dx"] = (-1 if info["i"] % 2 else 1) * 150 * inv
        state["scale"] = 0.94 + 0.06 * ease_out_back(u)
    else:
        state["dy"] = 70 * inv
        state["scale"] = 0.88 + 0.12 * ease_out_back(u)
    if u >= 1.0:
        state["alpha"] = 1
        if idle:
            clock = t - start
            if tokens & FLOAT:
                state["idle_dy"] = 7 * math.sin(2 * math.pi * (0.5 * clock + phase))
                state["dy"] += state["idle_dy"]
                if "sticker" in tokens:
                    state["angle"] = 1.2 * math.sin(2 * math.pi * (0.35 * clock + phase))
            if "tagp" in tokens:                # each price tag pulses once, one after another, like a till
                begin = 4.0 + 1.8 * phase
                state["scale"] = 1 + 0.14 * math.sin(math.pi * clamp((t - begin) / 0.45, 0.0, 1.0))
            if "hero-fig" in tokens:            # the plate slowly pushes in inside its frame
                state["push"] = 1 + 0.12 * clamp(clock / (duration - start), 0.0, 1.0)
            if logo:
                state["scale"] = 1 + 0.035 * math.sin(2 * math.pi * 0.7 * clock)
            if tokens & FOOTER and t > duration - 1.7:
                state["scale"] = 1 + 0.06 * math.sin(math.pi * clamp((t - (duration - 1.7)) / 0.5, 0.0, 1.0))
    return state


def scenes(post):
    """(slide, seconds) for each scene of a post's video: one for most, three for a recipe (cover, numbers, closing)."""
    if post.kind == "recipe":
        return [(0, 3.0), (2, 3.0), (3, 2.0)]
    return [(0, DURATION)]


# ----------------------------------------------------------------------- capture ---

@dataclass
class Layer:
    info: dict
    image: Image.Image
    pos: tuple
    phase: float = 0.0


@dataclass
class Scene:
    background: Image.Image
    layers: list
    start: dict
    duration: float
    size: tuple

    def frame(self, t, idle=True, zoom=True):
        """The scene at time t (seconds from its start) as an RGB image."""
        width, height = self.size
        frame = self.background.convert("RGB")
        states = {}
        for layer in self.layers:
            i = layer.info["i"]
            state = part_state(layer.info, t, self.start[i], idle, layer.phase, self.duration)
            states[i] = state
            if state["alpha"] <= 0:
                continue
            idle_dy = 0.0
            parent = layer.info["parent"]
            if parent is not None and parent in states:
                idle_dy = states[parent]["idle_dy"]       # a price tag floats with its sticker
            img = layer.image
            w0, h0 = img.size
            if abs(state["scale"] - 1.0) > 1e-4:
                img = img.resize((max(1, int(w0 * state["scale"])), max(1, int(h0 * state["scale"]))), Image.BILINEAR)
            if state["push"] > 1.0001:
                inset_x, inset_y = w0 * (1 - 1 / state["push"]) / 2, h0 * (1 - 1 / state["push"]) / 2
                img = img.resize((w0, h0), Image.BILINEAR, box=(inset_x, inset_y, w0 - inset_x, h0 - inset_y))
            if abs(state["angle"]) > 1e-3:
                img = img.rotate(state["angle"], resample=Image.BICUBIC, expand=True)
            if state["alpha"] < 1.0:
                img = img.copy()
                img.putalpha(img.getchannel("A").point(lambda v, a=state["alpha"]: int(v * a)))
            cx = layer.pos[0] + w0 / 2 + state["dx"]
            cy = layer.pos[1] + h0 / 2 + state["dy"] + idle_dy
            frame.paste(img.convert("RGB"), (int(round(cx - img.width / 2)), int(round(cy - img.height / 2))), img.getchannel("A"))
        if zoom:
            s = camera_zoom(t, self.duration)
            if s > 1.0001:
                x0, y0 = width * (1 - 1 / s) / 2, height * (1 - 1 / s) / 2
                frame = frame.resize((width, height), Image.BILINEAR, box=(x0, y0, width - x0, height - y0))
        return frame


def _chrome_png(chrome, page, fragment, size, png, transparent):
    import render
    render.shoot(Path(page), png, (size[0], size[1] + render.CHROME_UI), chrome, fragment=fragment, transparent=transparent)
    with Image.open(png) as image:
        if image.width < size[0] or image.height < size[1]:
            raise render.RenderError("Chrome produced %dx%d, smaller than %dx%d" % (image.width, image.height, size[0], size[1]))
        return image.convert("RGBA").crop((0, 0, size[0], size[1]))


def prepare(html_text, size, chrome, scratch, duration=DURATION):
    """Split one post page into a background and its animated parts. Takes Chrome one shot per part."""
    import render
    scratch = Path(scratch)
    scratch.mkdir(parents=True, exist_ok=True)
    page = scratch / "scene.html"
    page.write_text(html_text.replace("</body>", PAGE_SCRIPT % {"sel": json.dumps(SEL)} + "</body>"), encoding="utf-8")
    uri = page.resolve().as_uri()
    try:
        done = subprocess.run([chrome, "--headless=new", "--no-sandbox", "--disable-gpu", "--allow-file-access-from-files",
                       "--window-size=%d,%d" % (size[0], size[1] + render.CHROME_UI), "--virtual-time-budget=4000",
                       "--dump-dom", uri + "#info"], capture_output=True, text=True, timeout=render.TIMEOUT)
    except subprocess.TimeoutExpired:
        raise render.RenderError("Chrome did not list the parts of the page in time")
    marker = '<pre id="layers">'
    if done.returncode != 0 or marker not in done.stdout:
        raise render.RenderError("could not list the parts of the page: %s" % (done.stderr or "").strip()[-300:])
    infos = json.loads(htmllib.unescape(done.stdout.split(marker, 1)[1].split("</pre>", 1)[0]))
    width, height = size
    usable = []
    for info in infos:
        x, y, w, h = info["rect"]
        if w < 2 or h < 2 or x + w < 0 or y + h < 0 or x > width or y > height:
            continue
        usable.append(info)
    keep = {info["i"] for info in usable}
    for info in usable:
        if info["parent"] not in keep:
            info["parent"] = None
    background = _chrome_png(chrome, page, "bg", size, scratch / "bg.png", transparent=False)
    layers = []
    for n, info in enumerate(usable):
        full = _chrome_png(chrome, page, "layer-%d" % info["i"], size, scratch / ("layer-%d.png" % info["i"]), transparent=True)
        x, y, w, h = info["rect"]
        box = (max(0, int(math.floor(x)) - PAD), max(0, int(math.floor(y)) - PAD),
               min(width, int(math.ceil(x + w)) + PAD), min(height, int(math.ceil(y + h)) + PAD))
        layers.append(Layer(info=info, image=full.crop(box), pos=(box[0], box[1]), phase=((info["i"] * 0.37) % 1.0)))
    start = schedule([layer.info for layer in layers], duration)
    return Scene(background=background, layers=layers, start=start, duration=duration, size=size)


# --------------------------------------------------------------------------- video ---

def build(post, lang, target, dishes, chrome, ffmpeg, build_html, size, scratch):
    """Write the post's video to `target` (written under a temporary name and renamed on success)."""
    import render
    target = Path(target)
    target.parent.mkdir(parents=True, exist_ok=True)
    part = target.with_name(target.name + ".part")
    cmd = [ffmpeg, "-y", "-v", "error", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "%dx%d" % size, "-framerate", str(FPS),
           "-i", "-", "-an", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-pix_fmt", "yuv420p",
           "-movflags", "+faststart", "-r", str(FPS), "-f", "mp4", str(part)]
    process = subprocess.Popen(cmd, stdin=subprocess.PIPE, stderr=subprocess.PIPE)
    try:
        for n, (slide, seconds) in enumerate(scenes(post)):
            scene = prepare(build_html(post, lang, "story", dishes, slide=slide), size, chrome, Path(scratch) / ("scene%d" % n), seconds)
            for k in range(int(round(seconds * FPS))):
                process.stdin.write(scene.frame(k / FPS).tobytes())
        process.stdin.close()
        error = process.stderr.read().decode("utf-8", "replace")
        if process.wait() != 0 or not part.exists() or part.stat().st_size == 0:
            raise render.RenderError("ffmpeg failed on %s %s: %s" % (post.id, lang, error.strip()[-300:]))
        os.replace(part, target)
    except BrokenPipeError:
        raise render.RenderError("ffmpeg stopped reading frames for %s %s: %s" % (post.id, lang, process.stderr.read().decode("utf-8", "replace").strip()[-300:]))
    finally:
        if process.poll() is None:
            process.kill()
        part.unlink(missing_ok=True)
    return target
