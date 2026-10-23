"""Render the campaign posts to PNG with headless Chrome.

    CHROME=/path/to/chrome python social/campaign/cli.py render

One PNG per slide under <out>/<post id>/<lang>/, named feed.png or vertical.png (feed-1.png ...
for a carousel). A page is written next to its output, shot, and removed; the PNG is written
under a temporary name and renamed only once Chrome has produced a real file, so a failed run
never leaves a half post in the folder you are about to hand off from.
"""

import hashlib
import importlib.util
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import paths  # noqa: F401

import plan
import templates

CAPTURE = Path(paths.ROOT) / "tools" / "ios_screenshots" / "capture.py"
TIMEOUT = 120
CHROME_UI = 200     # new headless Chrome takes its window chrome out of the viewport; shoot taller, then crop
EXTRA_CANDIDATES = [
    "/usr/bin/google-chrome", "/usr/bin/google-chrome-stable", "/usr/bin/chromium", "/usr/bin/chromium-browser",
    "/usr/bin/microsoft-edge", "/snap/bin/chromium",
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
    "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
]


class RenderError(RuntimeError):
    pass


def candidate_paths():
    """The Chrome and Edge locations capture.py knows, then the usual Linux and macOS ones."""
    found = []
    try:
        spec = importlib.util.spec_from_file_location("ios_capture", CAPTURE)
        module = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(module)
        found.extend(module.CHROME_CANDIDATES)
    except (OSError, SystemExit, ImportError, AttributeError):
        pass
    found.extend(EXTRA_CANDIDATES)
    found.extend(sorted(Path("/opt/pw-browsers").glob("chromium-*/chrome-linux/chrome")))
    return [str(c) for c in found]


def find_chrome():
    pinned = os.environ.get("CHROME")
    if pinned:
        if Path(pinned).exists():
            return pinned
        sys.exit("CHROME=%s does not exist. Fix the path, or unset CHROME to let the tool look for Chrome or Edge itself." % pinned)
    for candidate in candidate_paths():
        if Path(candidate).exists():
            return candidate
    which = shutil.which("google-chrome") or shutil.which("chromium") or shutil.which("chrome")
    if which:
        return which
    sys.exit("No Chrome or Edge found. Install Chrome, or set the CHROME environment variable to its path"
             + (" (CHROME=%s does not exist)." % pinned if pinned else "."))


def png_names(fmt, slides):
    return [fmt + ".png"] if slides == 1 else ["%s-%d.png" % (fmt, n) for n in range(1, slides + 1)]


def shoot(html, png, size, chrome):
    """Run Chrome once on one page. Raises RenderError unless a non-empty PNG appears at `png`."""
    width, height = size
    cmd = [chrome, "--headless=new", "--hide-scrollbars", "--force-device-scale-factor=1", "--no-sandbox",
           "--disable-gpu", "--no-first-run", "--allow-file-access-from-files",
           "--window-size=%d,%d" % (width, height), "--virtual-time-budget=4000",
           "--screenshot=%s" % png, html.as_uri()]
    try:
        done = subprocess.run(cmd, capture_output=True, text=True, timeout=TIMEOUT)
    except subprocess.TimeoutExpired:
        raise RenderError("Chrome did not finish %s within %ds" % (html.name, TIMEOUT))
    if done.returncode != 0 or not png.exists() or png.stat().st_size == 0:
        raise RenderError("Chrome failed on %s (exit %s): %s" % (html.name, done.returncode, (done.stderr or "").strip()[-300:]))


def crop(png, size):
    """Cut the shot down to the post's size, from the top left. Refuses a shot that came out smaller."""
    from PIL import Image
    with Image.open(png) as image:
        if image.width < size[0] or image.height < size[1]:
            raise RenderError("Chrome produced %dx%d, smaller than the %dx%d post" % (image.width, image.height, size[0], size[1]))
        cropped = image.convert("RGB").crop((0, 0, size[0], size[1]))
    cropped.save(png, "PNG")


def render_html(html_text, out_path, size, chrome):
    """Shoot an HTML string to out_path atomically. Used by the stills and by the video beats."""
    out_path.parent.mkdir(parents=True, exist_ok=True)
    page = out_path.with_name(out_path.name + ".html")
    part = out_path.with_name(out_path.name + ".part.png")
    try:
        page.write_text(html_text, encoding="utf-8")
        shoot(page.resolve(), part, (size[0], size[1] + CHROME_UI), chrome)
        crop(part, size)
        os.replace(part, out_path)
    finally:
        for leftover in (page, part):
            if leftover.exists():
                leftover.unlink()
    return out_path


def render_post(post, lang, fmt, out_dir, dishes, chrome=None):
    """All slides of one post in one language and size, into <out_dir>/<post id>/<lang>/."""
    chrome = chrome or find_chrome()
    target = Path(out_dir) / post.id / lang
    made = []
    for index, name in enumerate(png_names(fmt, post.slides)):
        html = templates.build_html(post, lang, fmt, dishes, slide=index)
        made.append(render_html(html, target / name, templates.SIZES[fmt], chrome))
    return made


MANIFEST = "manifest.json"


def source_hash(post, dishes):
    """A fingerprint of everything a post's images are drawn from: the HTML of every language, size,
    slide and video beat. Equal now and at render time means the files on disk were drawn from today's copy."""
    h = hashlib.sha256()
    for lang in ("en", "ar"):
        for fmt in templates.SIZES:
            for slide in range(post.slides):
                h.update(templates.build_html(post, lang, fmt, dishes, slide=slide).encode("utf-8") + b"\0")
        if post.video:
            for beat in (1, 2, 3):
                h.update(templates.build_html(post, lang, "vertical", dishes, beat=beat).encode("utf-8") + b"\0")
    return h.hexdigest()


def load_manifest(out_root):
    path = Path(out_root) / MANIFEST
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}


def _save_manifest(out_root, manifest):
    path = Path(out_root) / MANIFEST
    path.parent.mkdir(parents=True, exist_ok=True)
    part = path.with_name(MANIFEST + ".part")
    part.write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    os.replace(part, path)


def forget(out_root, post_ids):
    """A post whose render starts is no longer known to be whole until it finishes."""
    manifest = load_manifest(out_root)
    if any(i in manifest for i in post_ids):
        _save_manifest(out_root, {k: v for k, v in manifest.items() if k not in set(post_ids)})


def record(out_root, post, dishes):
    manifest = load_manifest(out_root)
    manifest[post.id] = source_hash(post, dishes)
    _save_manifest(out_root, manifest)


def render_all(campaign, out_root, dishes, only=None, videos=False):
    """Every post, language and size; with `videos` also the starred posts' video. `only` is a list of
    post ids; unknown ids are an error. A post is written into manifest.json only once all of its files
    are done, so approve can tell a finished render from an interrupted one."""
    plan.require_launch(campaign)
    posts = campaign.posts
    if only:
        only = set(only)
        unknown = only - {p.id for p in posts}
        if unknown:
            raise ValueError("unknown post id: %s" % ", ".join(sorted(unknown)))
        posts = [p for p in posts if p.id in only]
    if videos and any(p.video for p in posts):
        find_ffmpeg()                   # before any shot: a run that cannot finish should not start
    chrome = find_chrome()
    made = []
    for post in posts:
        forget(out_root, [post.id])
        for lang in ("en", "ar"):
            for fmt in templates.SIZES:
                made.extend(render_post(post, lang, fmt, out_root, dishes, chrome=chrome))
        if videos and post.video:
            made.extend(build_video(post, lang, out_root, dishes, chrome=chrome) for lang in ("en", "ar"))
        record(out_root, post, dishes)
    return made


FIT_SCRIPT = """<script>
window.addEventListener('load', function () {
  var out = [], W = document.body.clientWidth, c = document.querySelector('.content'), f = document.querySelector('.foot');
  if (c && c.scrollHeight > c.clientHeight + 1) out.push('content is ' + (c.scrollHeight - c.clientHeight) + 'px taller than its space');
  document.querySelectorAll('.signboard').forEach(function (b) {
    if (b.scrollWidth > b.clientWidth + 1) out.push("a sign's text spills " + (b.scrollWidth - b.clientWidth) + 'px past its board');
  });
  if (c && f) {
    c.querySelectorAll('*').forEach(function (e) {
      var r = e.getBoundingClientRect();
      if (r.width && r.bottom > f.getBoundingClientRect().top + 1) { out.push('<' + e.tagName.toLowerCase() + ' class=' + e.className + '> runs into the footer'); }
      if (r.width && (r.right > W + 1 || r.left < -1)) { out.push('<' + e.tagName.toLowerCase() + ' class=' + e.className + '> leaves the post sideways'); }
    });
  }
  var pre = document.createElement('pre'); pre.id = 'fit'; pre.textContent = JSON.stringify(out.slice(0, 6));
  document.body.appendChild(pre);
});
</script>"""


def layout_problems(html_text, size, chrome, scratch):
    """Load a post in Chrome and report what spills: content taller than its space, anything under
    the footer or past the sides. An empty list means the post fits its canvas."""
    scratch = Path(scratch)
    scratch.mkdir(parents=True, exist_ok=True)
    page = scratch / "fit.html"
    page.write_text(html_text.replace("</body>", FIT_SCRIPT + "</body>"), encoding="utf-8")
    try:
        done = subprocess.run([chrome, "--headless=new", "--no-sandbox", "--disable-gpu", "--allow-file-access-from-files",
                               "--window-size=%d,%d" % (size[0], size[1] + CHROME_UI), "--virtual-time-budget=4000",
                               "--dump-dom", page.resolve().as_uri()],
                              capture_output=True, text=True, timeout=TIMEOUT)
    finally:
        page.unlink(missing_ok=True)
    marker = '<pre id="fit">'
    if done.returncode != 0 or marker not in done.stdout:
        raise RenderError("could not measure the layout: %s" % (done.stderr or "").strip()[-300:])
    raw = done.stdout.split(marker, 1)[1].split("</pre>", 1)[0]
    import html as htmllib
    return json.loads(htmllib.unescape(raw))


# ----------------------------------------------------------------------- video ---

BEATS = (1, 2, 3)
BEAT_SECONDS = 3.0      # three beats of 3s with two 0.5s transitions: 9 - 1 = 8s
FADE_SECONDS = 0.5
FPS = 30


def find_ffmpeg():
    found = shutil.which("ffmpeg")
    if not found:
        sys.exit("ffmpeg is required for the videos and was not found on the PATH. "
                 "Install it (https://ffmpeg.org/download.html) and run again.")
    return found


def render_beat(post, lang, beat, out_path, dishes, chrome=None):
    """One vertical frame of a starred post's video: beat 1 to 3."""
    if beat not in BEATS:
        raise ValueError("beat must be 1, 2 or 3, not %r" % (beat,))
    html = templates.build_html(post, lang, "vertical", dishes, beat=beat)
    return render_html(html, Path(out_path), templates.SIZES["vertical"], chrome or find_chrome())


def build_video(post, lang, out_root, dishes, chrome=None):
    """<out_root>/<post id>/<lang>/video.mp4: the three beats (frames) joined by slides and a fade.
    1080 x 1920, 30 fps, 8s, silent, H.264 in yuv420p with the index up front for phones."""
    if not post.video:
        raise ValueError("%s is not a starred post; only the posts marked video get one" % post.id)
    ffmpeg = find_ffmpeg()
    chrome = chrome or find_chrome()
    target = Path(out_root) / post.id / lang / "video.mp4"
    target.parent.mkdir(parents=True, exist_ok=True)
    part = target.with_name("video.mp4.part")
    slide = "slideright" if lang == "ar" else "slideleft"     # the next beat arrives from the reading side
    step = BEAT_SECONDS - FADE_SECONDS
    with tempfile.TemporaryDirectory() as frames:
        pngs = [render_beat(post, lang, beat, Path(frames) / ("beat%d.png" % beat), dishes, chrome) for beat in BEATS]
        cmd = [ffmpeg, "-y", "-v", "error"]
        for png in pngs:
            cmd += ["-loop", "1", "-framerate", str(FPS), "-t", str(BEAT_SECONDS), "-i", str(png)]
        cmd += ["-filter_complex",
                "[0][1]xfade=transition=%s:duration=%s:offset=%s[a];[a][2]xfade=transition=fade:duration=%s:offset=%s,format=yuv420p[v]"
                % (slide, FADE_SECONDS, step, FADE_SECONDS, step * 2),
                "-map", "[v]", "-an", "-r", str(FPS), "-c:v", "libx264", "-preset", "medium", "-crf", "18",
                "-pix_fmt", "yuv420p", "-movflags", "+faststart", "-f", "mp4", str(part)]
        try:
            done = subprocess.run(cmd, capture_output=True, text=True, timeout=TIMEOUT * 2)
            if done.returncode != 0 or not part.exists() or part.stat().st_size == 0:
                raise RenderError("ffmpeg failed on %s %s: %s" % (post.id, lang, (done.stderr or "").strip()[-300:]))
            os.replace(part, target)
        finally:
            part.unlink(missing_ok=True)
    return target


def build_videos(campaign, out_root, dishes, only=None):
    """The video for every starred post (both languages), or only those in `only`."""
    plan.require_launch(campaign)
    chosen = [p for p in campaign.posts if p.video and (not only or p.id in set(only))]
    return [build_video(post, lang, out_root, dishes) for post in chosen for lang in ("en", "ar")]
