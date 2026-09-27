#!/usr/bin/env python3
"""Generate an image for every dish, hand-written briefs taking precedence.

    python tools/dish_images/run_all.py --only koshari,om_ali,kofta_meshwiya
    python tools/dish_images/run_all.py --limit 10
    python tools/dish_images/run_all.py --all

Writes to social/out/dishes/generated/, skipping anything already there so a
run can be stopped and resumed without paying for the same image twice.

Two sources of prompt, in order:

  1. generate.py, for the four dishes briefed by hand with the
     egyptian-dish-imagery skill. Those know things assembly cannot, such as
     ta'meya needing to be told twice it is not chickpea falafel.
  2. auto_prompts.py, assembled from each dish's own ingredient list and its
     category's staging convention, for the other 91.

**Stops at the first quota refusal** rather than grinding through 90 more
requests producing the same error. The free tier's ceiling is unknown, so the
run is designed to be resumed rather than completed in one go.
"""

import argparse
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import auto_prompts            # noqa: E402
import generate as handwritten  # noqa: E402

OUT = auto_prompts.os.path.join(auto_prompts.ROOT, "social", "out", "dishes", "generated")

# The hand-written briefs are keyed by their own short names; map them to the
# seed ids so a dish is never generated twice under two names.
HAND = {"ful_medames": "ful", "taameya": "taameya", "koshari": "koshari",
        "bamia_bil_zeit": "bamia", "shorbet_loubia_bayda": "shorbet_loubia"}


def prompt_for(meal):
    key = HAND.get(meal["id"])
    if key:
        d = handwritten.DISHES[key]
        return d["prompt"] + "\n\n" + handwritten.STYLE, "hand-written"
    return auto_prompts.build(meal), "assembled"


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--only", help="comma-separated meal ids")
    ap.add_argument("--limit", type=int, help="stop after N new images")
    ap.add_argument("--all", action="store_true")
    ap.add_argument("--redo", action="store_true", help="regenerate even if the file exists")
    ap.add_argument("--model", default=handwritten.MODEL)
    a = ap.parse_args()

    token = os.environ.get("HF_TOKEN")
    if not token:
        raise SystemExit("HF_TOKEN is not set in this process")
    from huggingface_hub import InferenceClient
    client = InferenceClient(api_key=token)

    meals = auto_prompts.MEALS
    if a.only:
        want = {x.strip() for x in a.only.split(",")}
        meals = [m for m in meals if m["id"] in want]
        missing = want - {m["id"] for m in meals}
        if missing:
            raise SystemExit("unknown meal ids: %s" % ", ".join(sorted(missing)))
    elif not a.all and not a.limit:
        raise SystemExit("pass --all, --limit N, or --only <ids>")

    os.makedirs(OUT, exist_ok=True)
    made = skipped = 0
    for m in meals:
        name = HAND.get(m["id"], m["id"])
        path = os.path.join(OUT, "%s.png" % name)
        if os.path.exists(path) and not a.redo:
            skipped += 1
            continue
        if a.limit and made >= a.limit:
            break
        p, source = prompt_for(m)
        t0 = time.time()
        try:
            img = client.text_to_image(p, model=a.model)
        except Exception as ex:
            msg = str(ex).replace(token, "<token>")[:200]
            print("  %-28s FAILED  %s" % (m["id"], msg))
            low = msg.lower()
            if any(w in low for w in ("quota", "credit", "402", "exceeded", "limit")):
                print("\n  stopping: that reads as a quota ceiling, not a bad prompt.")
                print("  %d made this run. Re-run the same command to resume." % made)
                break
            continue
        img.save(path)
        made += 1
        print("  %-28s %-12s %.0fs" % (m["id"], source, time.time() - t0))

    print("\n%d generated, %d already present -> %s" % (made, skipped, OUT))


if __name__ == "__main__":
    main()
