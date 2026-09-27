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

RETRIES = 6
# Rising waits. The refusal clears in a few minutes, so there is no point
# hammering it and no point waiting half an hour either.
BACKOFF = [60, 120, 180, 300, 420]

OUT = auto_prompts.os.path.join(auto_prompts.ROOT, "social", "out", "dishes", "generated")

# The hand-written briefs are keyed by their own short names; map them to the
# seed ids so a dish is never generated twice under two names.
HAND = {"ful_medames": "ful", "taameya": "taameya", "koshari": "koshari",
        "bamia_bil_zeit": "bamia", "shorbet_loubia_bayda": "shorbet_loubia",
        "molokhia_chicken": "molokhia", "hawawshi": "hawawshi",
        "mahshi_kromb": "mahshi_kromb", "mahshi_wara2_enab": "mahshi_wara2_enab"}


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
    made = skipped = failed = 0
    for m in meals:
        name = HAND.get(m["id"], m["id"])
        path = os.path.join(OUT, "%s.png" % name)
        if os.path.exists(path) and not a.redo:
            skipped += 1
            continue
        if a.limit and made >= a.limit:
            break
        p, source = prompt_for(m)
        img, t0 = None, time.time()
        # A 402 here is a ROLLING RATE LIMIT, not a monthly ceiling. The first
        # version read it as the end of the free tier and stopped; in fact
        # about eight images go through, it refuses for a few minutes, then it
        # works again. So back off and carry on rather than abandoning 70
        # dishes, and only give up on a dish after several waits.
        for attempt in range(RETRIES):
            try:
                img = client.text_to_image(p, model=a.model)
                break
            except Exception as ex:
                msg = str(ex).replace(token, "<token>")[:160]
                low = msg.lower()
                rate = any(w in low for w in ("402", "quota", "credit", "exceeded",
                                              "rate", "429", "too many"))
                if rate and attempt < RETRIES - 1:
                    wait = BACKOFF[min(attempt, len(BACKOFF) - 1)]
                    print("  %-28s rate limited, waiting %ds" % (m["id"], wait))
                    time.sleep(wait)
                    continue
                print("  %-28s FAILED  %s" % (m["id"], msg))
                break
        if img is None:
            failed += 1
            continue
        img.save(path)
        made += 1
        print("  %-28s %-12s %.0fs" % (m["id"], source, time.time() - t0))

    print("\n%d generated, %d already present -> %s" % (made, skipped, OUT))


if __name__ == "__main__":
    main()
