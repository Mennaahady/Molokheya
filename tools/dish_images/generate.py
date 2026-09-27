#!/usr/bin/env python3
"""Generate dish photographs from the briefs, via FLUX on Hugging Face.

    python tools/dish_images/generate.py --list
    python tools/dish_images/generate.py --dish ful
    python tools/dish_images/generate.py --all

Writes 1024x1024 PNGs to social/out/dishes/generated/, which is gitignored.

WHY THIS PROVIDER
-----------------
Five routes were tried on 2026-09-27 and four cost money: Runway wanted
credits, Higgsfield a subscription, and Gemini refuses image generation on
the free tier outright with `free_tier_requests, limit: 0`. Pollinations is
free and keyless but returned a watermarked picture of baked beans.

Hugging Face routes FLUX.1-schnell through a live provider and worked on a
free account. It needs HF_TOKEN with "Make calls to Inference Providers"
enabled; a plain fine-grained token gets a 403 that says so.

Quality sits between Pollinations and ChatGPT. Good enough for the long tail;
for the handful of dishes on the home screen, a real photograph is still
better than any of this.

THE PROMPTS ARE THE WHOLE JOB
-----------------------------
Every one carries an explicit negative clause, because the failure here is
not an ugly picture, it is a plausible picture of the wrong dish. Both have
been observed, not guessed at:

  * ta'meya renders as Levantine chickpea falafel, beige inside instead of
    green, unless told twice not to.
  * ful came back topped with crispy fried onions from ChatGPT, which is
    koshari's garnish. Both images in that batch shared the topping, which
    is what gave it away.
  * ful then came back from FLUX with white cannellini beans in a soup. The
    brief now names split dried fava beans, brown-skinned and oval, and says
    thick rather than soupy.

Briefs and their reasoning live in social/DISH_IMAGE_BRIEFS.md, written with
the egyptian-dish-imagery skill and corrected against real photographs.
"""

import argparse
import os
import sys
import time

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))), "social", "out", "dishes", "generated")

MODEL = "black-forest-labs/FLUX.1-schnell"

STYLE = ("Photorealistic food photography on a worn wooden kitchen table, warm "
         "natural light, 45 degree angle. A real home kitchen, not a studio and "
         "not restaurant plating: no sauce swooshes, no microgreens, no marble, "
         "no garnish that would not actually be served. Slightly imperfect and a "
         "little messy. No text, no labels, no watermarks, no plaques.")

DISHES = {
    "ful": dict(
        name="فول مدمس / Ful medames",
        # Framed as a dip being scooped, not as something in a bowl with a
        # spoon. Two rounds of adjectives ("thick", "stew-like", "not a soup",
        # "the spoon should stand up in it") all lost to the model's prior that
        # beans in a bowl are soup, and the result came out indistinguishable
        # from the white bean soup brief. Changing the frame beats arguing
        # with it: a shallow dish, a spread surface, a well of oil, and a hand
        # tearing bread describe something no soup ever looks like.
        prompt=(
            "Egyptian ful medames served as a thick dip, not a soup: a shallow "
            "wide dish of SPLIT DRIED FAVA BEANS, brown-skinned and oval, NOT "
            "white cannellini and NOT chickpeas, coarsely mashed into a dense "
            "spreadable paste with some beans left whole. The surface is flat and "
            "spread out with the back of a spoon, dimpled into a shallow well in "
            "the middle holding a pool of olive oil, exactly the way hummus or "
            "baba ghanoug is served. Thick enough to hold its shape and hold the "
            "dimple. NO broth, NO liquid, NO visible soup, nothing to ladle. "
            "Warm reddish-brown. Scattered with chopped green parsley, diced red "
            "tomato and a thin lemon slice around the rim. "
            "NO fried onions and no crispy onion topping: that belongs on "
            "koshari, never on ful. "
            "A hand tearing a round of baladi bread to scoop it, one glass of "
            "black tea to the side."),
    ),
    "koshari": dict(
        name="كشري / Koshari",
        # Hand-written because assembly got this one wrong: built from the
        # ingredient list alone it produced a rice-and-bean mix with no
        # crispy fried onion and no visible layers, which is the dish's
        # entire signature. This is the worked example from the
        # egyptian-dish-imagery skill's own prompt-template.md.
        prompt=(
            "Egyptian koshari in a wide bowl showing DISTINCT LAYERS: white rice "
            "and dark brown-green lentils at the base, a layer of ivory elbow "
            "macaroni, pale gold whole chickpeas, all partly covered by a thick, "
            "matte brick-red tomato and garlic sauce. "
            "IMPORTANT: topped with a generous pile of deep amber, tightly-curled "
            "CRISPY FRIED ONIONS. The fried onion topping is the dish's signature "
            "and must be clearly visible and crisp, never soft or stirred in. The "
            "layers must stay visible at the side of the bowl where the sauce has "
            "not covered them, not mixed into a uniform pile. "
            "A small dish of extra fried onion and a bowl of tomato sauce beside "
            "it, slight steam rising."),
    ),
    # ---- the four that assembly got wrong ----
    # Each of these has a FORM the ingredient list does not mention. Hawawshi's
    # ingredients are indistinguishable from kofta's; the difference is that it
    # is baked inside bread. Molokheya's list says jute leaves, garlic,
    # coriander and chicken, and nothing in it says "smooth green soup". That
    # is the whole reason assembly cannot do these and a brief can.
    "molokhia": dict(
        name="ملوخية بالفراخ / Molokheya with chicken",
        # The app's namesake, and assembly produced a chicken and vegetable
        # stew with no molokheya in it at all.
        prompt=(
            "Egyptian molokheya: a bowl of SMOOTH, THICK, DEEP DARK GREEN soup "
            "made from finely chopped jute mallow leaves. It is uniformly green "
            "and slightly viscous, almost velvety, with a texture like a thick "
            "puree, NOT a chunky vegetable stew and NOT a clear broth. No visible "
            "chunks of vegetable in it at all. "
            "Fried garlic and ground coriander floating on the surface as small "
            "dark flecks. "
            "Served with a separate bowl of plain white rice and pieces of boiled "
            "chicken on their own plate beside it, never mixed into the green "
            "soup. Baladi bread nearby."),
    ),
    "hawawshi": dict(
        name="حواوشي / Hawawshi",
        prompt=(
            "Egyptian hawawshi: spiced minced beef with onion, green pepper and "
            "parsley baked INSIDE a round baladi bread loaf, so it is a STUFFED "
            "BREAD, not meat on a plate. The bread is crisp and blistered with "
            "dark charred patches from the oven, its surface glossy where the "
            "meat juices have soaked through. "
            "Cut into wedges like a pizza and stacked so the cross-section is "
            "visible, showing the thin dark layer of cooked mince pressed between "
            "two layers of bread. "
            "IMPORTANT: the meat must be inside the bread, never served loose "
            "alongside it and never on rice. A lemon wedge and a few pickles on "
            "the side."),
    ),
    "mahshi_kromb": dict(
        name="محشي كرنب / Stuffed cabbage",
        prompt=(
            "Egyptian mahshi kromb: MANY SMALL TIGHT ROLLS of pale green cabbage "
            "leaf, each about the size of a finger, wrapped firmly around a rice "
            "and minced beef filling. They are packed closely together in rows "
            "filling a wide shallow cooking pot, dozens of them, glossy from the "
            "light tomato broth they were cooked in. "
            "IMPORTANT: many small individual rolls, NOT one large cabbage leaf "
            "draped over a pile of filling, and not loose stuffing on a plate. "
            "A lemon wedge on the rim."),
    ),
    "mahshi_wara2_enab": dict(
        name="محشي ورق عنب / Stuffed vine leaves",
        prompt=(
            "Egyptian mahshi wara2 enab: MANY VERY THIN, TIGHTLY ROLLED dark "
            "green vine leaf cigars, each no thicker than a finger and rolled "
            "tight enough to hold its shape, arranged packed side by side in neat "
            "concentric rows filling a wide shallow dish. Glossy with oil and "
            "lemon. "
            "IMPORTANT: thin and tightly wound, NOT fat loose parcels and NOT "
            "swimming in sauce. Lemon slices tucked between them."),
    ),
    "taameya": dict(
        name="طعمية / Ta'meya",
        prompt=(
            "Egyptian ta'meya, the fava bean falafel: several thick domed rounds, "
            "closer to a puck than a flat disc, with a craggy uneven fried crust "
            "that is deep brown to nearly mahogany at the ridges, piled on a "
            "simple plate. Two broken open in the foreground revealing a soft, "
            "airy, VIVID BRIGHT GREEN interior flecked with chopped parsley, dill "
            "and fresh coriander. "
            "IMPORTANT: this is fava bean ta'meya, NOT chickpea falafel. The "
            "inside must be bright green, never beige or tan. No sesame seeds on "
            "the crust. "
            "Torn baladi bread, a lemon wedge and a few slices of fresh tomato "
            "alongside."),
    ),
    "bamia": dict(
        name="بامية بالزيت / Bamia bil zeit",
        prompt=(
            "Egyptian bamia bil zeit: many SMALL whole okra pods with their stem "
            "ends trimmed to a neat cone, each one like a little green torpedo, "
            "staying distinctly GREEN and glossy while sitting half-submerged in a "
            "loose, brothy orange-red tomato and garlic sauce, served in a wide "
            "shallow cooking pot. "
            "IMPORTANT: the green pods against the red sauce is the contrast the "
            "dish reads on, so the sauce must stay thin and bright rather than "
            "thick and dark, and the pods must stay whole and firm, never mushy or "
            "burst open. No meat. "
            "Chopped fresh coriander scattered over the surface."),
    ),
    "shorbet_loubia": dict(
        name="شوربة الفاصوليا / White bean soup",
        prompt=(
            "Egyptian white bean soup: a deep bowl where whole pale cream-white "
            "beans hold their shape, suspended in a warm terracotta orange-red "
            "tomato broth that is light and slightly translucent rather than "
            "thick, with soft pieces of cooked onion and tomato visible through "
            "it. Gentle steam rising, a lemon wedge on the saucer and torn baladi "
            "bread beside the bowl, the cooking pot just visible behind."),
    ),
}


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--dish", help="one of %s" % ", ".join(sorted(DISHES)))
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--model", default=MODEL)
    a = ap.parse_args()

    if a.list:
        for k, v in sorted(DISHES.items()):
            print("  %-16s %s" % (k, v["name"]))
        return

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise SystemExit("HF_TOKEN is not set in this process")
    from huggingface_hub import InferenceClient
    client = InferenceClient(api_key=token)

    names = sorted(DISHES) if a.all else [a.dish]
    os.makedirs(OUT, exist_ok=True)
    made, failed = 0, 0
    for n in names:
        if n not in DISHES:
            raise SystemExit("unknown dish %r, try --list" % n)
        path = os.path.join(OUT, "%s.png" % n)
        t0 = time.time()
        try:
            img = client.text_to_image(DISHES[n]["prompt"] + "\n\n" + STYLE,
                                       model=a.model)
        except Exception as ex:
            # The token can appear in provider error text, so scrub it.
            msg = str(ex).replace(token, "<token>")[:220]
            print("  %-16s FAILED  %s" % (n, msg))
            failed += 1
            # A quota refusal will hit every remaining dish too, so stop
            # rather than burn through the list producing the same error.
            if "quota" in msg.lower() or "credit" in msg.lower() or "402" in msg:
                print("  stopping: this looks like a quota limit, not a bad prompt")
                break
            continue
        img.save(path)
        made += 1
        print("  %-16s %dx%d  %.0f KB  %.0fs" % (n, img.width, img.height,
                                                 os.path.getsize(path) / 1024,
                                                 time.time() - t0))
    print("\n%d generated, %d failed -> %s" % (made, failed, OUT))
    if failed:
        sys.exit(1)


if __name__ == "__main__":
    main()
