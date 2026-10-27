"""Turn the shelf-price observations into proposed app prices, for a person to approve.

    python3 tools/price_check/propose_prices.py            # dry run: prints the proposal
    python3 tools/price_check/propose_prices.py --apply    # writes the seed file
    python3 tools/price_check/propose_prices.py --min-shops 2   # accept ingredients seen in only two shops

For each ingredient, each shop's products are reduced to that shop's median
price per 100 g, then the proposal is the median across shops, so a shop that
lists forty pasta shapes does not outweigh one that lists two. Only
observations from the last MAX_AGE_DAYS count, and an ingredient needs
MIN_STORES shops: with fewer it is listed as "needs more shops" and left alone.

Rows that move more than BIG_MOVE from the app's price, or whose shops
disagree by more than WIDE_SPREAD times, are flagged: look at them before
applying. --apply writes only the ingredients that passed the shop check and
are not skipped with --skip; they become price_status "calculated" with
price_source "shelf_median_<YYYY-MM>_<n>_shops". Nothing touches Firestore:
re-seed afterwards with seed/seed_firestore.js.
"""
import argparse
import json
import statistics
from collections import defaultdict
from datetime import date, timedelta

from summarize_prices import INGREDIENTS, MIN_STORES, load_observations

MAX_AGE_DAYS = 35
BIG_MOVE = 0.40
WIDE_SPREAD = 3.0


def proposals(today):
    app, observed = load_observations()
    oldest = (today - timedelta(days=MAX_AGE_DAYS)).isoformat()
    by_store = defaultdict(lambda: defaultdict(list))
    stale = defaultdict(int)
    for row, value in observed:
        if row["date_checked"] < oldest:
            stale[row["ingredient_id"]] += 1
            continue
        by_store[row["ingredient_id"]][row["store"].strip()].append(value)
    result = {}
    for ing_id, stores in by_store.items():
        per_store = {s: statistics.median(v) for s, v in stores.items()}
        result[ing_id] = {
            "new": round(statistics.median(per_store.values()), 2),
            "old": app[ing_id],
            "stores": len(per_store),
            "low": min(per_store.values()),
            "high": max(per_store.values()),
            "n": sum(len(v) for v in stores.values()),
        }
    return app, result, stale


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--apply", action="store_true")
    parser.add_argument("--min-shops", type=int, default=MIN_STORES, help="shops an ingredient needs (default %(default)s)")
    parser.add_argument("--skip", nargs="*", default=[], metavar="ID", help="ingredient ids to leave alone")
    args = parser.parse_args()
    today = date.today()

    app, result, stale = proposals(today)
    ready, waiting = [], []
    for ing_id in sorted(result):
        (ready if result[ing_id]["stores"] >= args.min_shops else waiting).append(ing_id)

    print(f"{'ingredient':<18} {'app':>7} {'new':>7} {'move':>6} {'low':>7} {'high':>7} shops  items")
    for ing_id in ready:
        r = result[ing_id]
        move = (r["new"] - r["old"]) / r["old"]
        flags = []
        if abs(move) > BIG_MOVE:
            flags.append("BIG MOVE")
        if r["high"] / r["low"] > WIDE_SPREAD:
            flags.append("WIDE SPREAD")
        if ing_id in args.skip:
            flags.append("skipped")
        print(f"{ing_id:<18} {r['old']:>7.2f} {r['new']:>7.2f} {move:>+6.0%} {r['low']:>7.2f} {r['high']:>7.2f} "
              f"{r['stores']:>5} {r['n']:>6}  {' '.join(flags)}")

    if waiting:
        print(f"\nneeds {args.min_shops}+ shops, left alone ({len(waiting)}): "
              + ", ".join(f"{i} ({result[i]['stores']})" for i in waiting))
    never = sorted(set(app) - set(result))
    print(f"no observation in the last {MAX_AGE_DAYS} days ({len(never)}): {', '.join(never) or 'none'}")
    if stale:
        print("only old observations: " + ", ".join(sorted(i for i in stale if i not in result)))

    chosen = [i for i in ready if i not in args.skip]
    print(f"\n{len(chosen)} price(s) {'written' if args.apply else 'would change (dry run)'}")
    if args.apply and chosen:
        ingredients = json.loads(INGREDIENTS.read_text(encoding="utf-8"))
        by_id = {i["id"]: i for i in ingredients}
        for ing_id in chosen:
            r, ing = result[ing_id], by_id[ing_id]
            ing["price_egp_per_100g"] = r["new"]
            ing["price_source"] = f"shelf_median_{today:%Y-%m}_{r['stores']}_shops"
            ing["price_status"] = "calculated"
            ing["price_reviewed_date"] = today.isoformat()
        INGREDIENTS.write_text(json.dumps(ingredients, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
