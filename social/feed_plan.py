#!/usr/bin/env python3
"""The posting order for the brand set, as a calendar and as a grid mock.

The cards were built in the order the ideas arrived, which is not the order they
should go out in. This file holds the running order and turns it into two things:

    a calendar   dates and slots, ready to schedule against
    a grid mock  the feed as Instagram will actually show it

The mock matters more than it sounds. Instagram lays posts out three across,
newest first, so posts that go out days apart end up side by side forever. An
order that reads well as a list can still put three dense cards in one row and
three near-empty ones in the next. The mock is the only way to see that before
anything is posted.

    python social/feed_plan.py                 # calendar + mock
    python social/feed_plan.py --start 2026-10-03
    python social/feed_plan.py --per-week 2

Nothing here posts anything. publish.py does that, and only from an approved
queue.
"""

import argparse
import datetime as dt
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
PROMO = os.path.join(HERE, "out", "promo")

# Six beats, in order. Each one is a week's worth at three a week, and the
# grouping is what keeps a row of the grid coherent rather than a shuffle.
#
# The arc: say who we are, then what we believe, then show there is substance
# behind it, then how the work is done, then some character, then ask people in.
# Engagement posts sit at the end on purpose: asking a question of forty
# followers gets forty silences, and a post that visibly fails is worse than one
# held back three weeks.
RUNNING_ORDER = [
    ("Who we are", ["name", "dish", "egyptian"]),
    ("What it is for", ["why", "decision", "stamp"]),
    ("How Egypt already eats", ["friday", "debate", "homes"]),
    ("That there is something here", ["names", "count", "ingredients"]),
    ("What we will not do", ["human", "numbers", "budget"]),
    ("The season, and where it comes from", ["winter", "grandmother", "regional"]),
    ("How the work is done", ["algorithm", "contrast", "categories"]),
    ("Character", ["green", "slow", "waste"]),
    ("Come in", ["bilingual", "beginning", "ask"]),
    ("Hold the door", ["soon"]),
]

FLAT = [card for _, cards in RUNNING_ORDER for card in cards]

# One line on why each card sits where it does, so the order can be argued with
# rather than just accepted.
NOTES = {
    "name": "The introduction. Nothing else can go first.",
    "dish": "The most striking card in the set, second so the account looks deliberate early.",
    "egyptian": "Plants the flag before anyone asks what makes this different.",
    "why": "The problem, in the words people actually type into a search box.",
    "stamp": "A seal reads as a mark of origin. Reinforces the week before.",
    "human": "The AI promise, stated as who did write the recipes.",
    "names": "First proof of substance. Real dishes, not adjectives.",
    "budget": "The belief under the cost work, without showing a feature.",
    "count": "95 is a number a stranger can weigh. Lands better after the names.",
    "numbers": "The honesty rule, which is what makes 95 mean anything.",
    "contrast": "Sharpens the difference now that the substance is established.",
    "categories": "Concrete and calm after two opinionated posts.",
    "algorithm": "Opinion again, but earned by this point.",
    "homes": "Softens it. Admits the recipes are one version among many.",
    "green": "Identity post. Works once people care who is making this.",
    "slow": "Almost empty. Gives the grid a breath after a dense row.",
    "bilingual": "Practical, and answers a question people will have been forming.",
    "beginning": "The first invitation, once there is a reason to accept it.",
    "ask": "The engagement post. Needs an audience to be worth asking.",
    "friday": "The one meal Egypt already plans. The closest thing to what the app does.",
    "debate": "Rabbit or chicken. Every household has a side and will say so.",
    "decision": "Names the real cost: not the cooking, the deciding.",
    "winter": "Seasonal, and true of the weeks this actually goes out in.",
    "grandmother": "The most serious idea in the set. Recipes vanish when nobody writes them.",
    "ingredients": "75 under the 95. The work nobody sees.",
    "regional": "Alexandria against Upper Egypt. Variation as a virtue, not a problem.",
    "waste": "Buying to a plan. The shopping list as an idea, not a feature.",
    "soon": "Closes on the launch, after five weeks of reasons to care.",
}

# Saturday, Tuesday, Thursday, as offsets from the Saturday the week opens on.
# Three a week is what a pre-launch account can sustain without repeating itself.
#
# Offsets, not weekday numbers: sorting Python's Monday-first weekdays put
# Tuesday at the head of every week and pushed Saturday to the end, which is the
# wrong way round for Egypt.
SLOT_OFFSETS = [0, 3, 5]

# 20:00 local. This is an assumption about Egyptian evenings, not a measurement:
# the market study carries the platform split, not the hour. Replace it from
# Instagram Insights once the account has three or four weeks of its own data.
SLOT = "20:00"


def next_weekday(start, weekday):
    ahead = (weekday - start.weekday()) % 7
    return start + dt.timedelta(days=ahead)


def schedule(start, per_week):
    """Dates for every card, in running order, anchored to Saturdays."""
    offsets = SLOT_OFFSETS[:per_week]
    saturday = next_weekday(start, 5)
    dates, week = [], 0
    while len(dates) < len(FLAT):
        opening = saturday + dt.timedelta(weeks=week)
        for off in offsets:
            if len(dates) < len(FLAT):
                dates.append(opening + dt.timedelta(days=off))
        week += 1
    return dates


def write_calendar(dates, path):
    lines = [
        "# Molokheya feed calendar",
        "",
        "White and gold theme. %d posts, %s to %s."
        % (len(FLAT), dates[0].strftime("%d %b"), dates[-1].strftime("%d %b %Y")),
        "",
        "Post to Facebook as well as Instagram, and if only one, Facebook.",
        "It is 62.2M in Egypt against Instagram's 23.6M, and its 25 to 34 core is",
        "much closer to whoever actually plans a household's week.",
        "",
        "Times are %s local. That is an assumption about Egyptian evenings, not a" % SLOT,
        "measurement: replace it from Insights once there are three or four weeks",
        "of the account's own data.",
        "",
    ]
    i = 0
    for beat, cards in RUNNING_ORDER:
        lines += ["", "## %s" % beat, "",
                  "| # | Date | Post | File | Why here |",
                  "|---|---|---|---|---|"]
        for card in cards:
            n = i + 1
            lines.append("| %02d | %s %s | `%s` | `%02d-%s-ar.png` | %s |"
                         % (n, dates[i].strftime("%a %d %b"), SLOT, card, n, card,
                            NOTES[card]))
            i += 1
    lines += [
        "",
        "",
        "## Notes",
        "",
        "Arabic is the posting language. English versions exist under the same",
        "number for a second account or a story, but the feed is Arabic.",
        "",
        "Captions sit beside each image under the same name, so `01-name-ar.png`",
        "has `01-name-ar.txt` next to it.",
        "",
        "The grid mock shows the feed three across and newest first, which is how",
        "Instagram lays it out. Posts that go out days apart sit side by side",
        "permanently, so check the mock before changing the order.",
        "",
    ]
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines))
    return path


def grid_mock(theme, lang, path, tile_w=300, gap=6):
    """The feed as the platform lays it out: three across, newest first.

    Rendered in reverse because that is what a visitor sees. Reading the running
    order top to bottom would show a grid nobody will ever be looking at.

    Tiles are 4:5, not square. Instagram's profile grid moved from square to 4:5
    portrait in early 2025, so a card built at 1080x1350 shows whole and nothing
    is cropped. Mocking it square, which this did first, cut the mark off the top
    of every tile and made the order look worse than it is.

    Worth knowing anyway: the mark sits at y=60 and the footer rule at the very
    bottom, so both would be lost if any surface ever does crop to a square. The
    headline and the closer sit safely inside that box.
    """
    order = list(reversed(FLAT))
    cols = 3
    rows = (len(order) + cols - 1) // cols
    tile_h = round(tile_w * 1350 / 1080)
    sheet = Image.new("RGB", (cols * tile_w + gap * (cols - 1),
                              rows * tile_h + gap * (rows - 1)), (226, 226, 226))
    for i, card in enumerate(order):
        src = os.path.join(PROMO, theme, lang, card, "1-%s.png" % card)
        im = Image.open(src).resize((tile_w, tile_h), Image.LANCZOS)
        sheet.paste(im, ((i % cols) * (tile_w + gap), (i // cols) * (tile_h + gap)))
    sheet.save(path, "PNG", optimize=True)
    return path


def main():
    ap = argparse.ArgumentParser(description="Posting calendar and grid mock.")
    ap.add_argument("--start", help="YYYY-MM-DD, defaults to the coming Saturday")
    ap.add_argument("--per-week", type=int, default=3, choices=[1, 2, 3])
    ap.add_argument("--theme", default="white")
    ap.add_argument("--lang", default="ar")
    args = ap.parse_args()

    start = (dt.datetime.strptime(args.start, "%Y-%m-%d").date() if args.start
             else next_weekday(dt.date.today() + dt.timedelta(days=1), 5))
    dates = schedule(start, args.per_week)

    out = os.path.join(PROMO, "_calendar.md")
    print("calendar:  %s" % write_calendar(dates, out))
    mock = os.path.join(PROMO, "_feed-mock.png")
    print("grid mock: %s" % grid_mock(args.theme, args.lang, mock))
    print("\n%d posts, %s to %s, %d a week"
          % (len(FLAT), dates[0].strftime("%d %b"), dates[-1].strftime("%d %b"),
             args.per_week))


if __name__ == "__main__":
    main()
