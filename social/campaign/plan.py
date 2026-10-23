"""The campaign calendar: which posts go out on which day, and which dishes they show.

Day 0 is launch day. Nothing here knows a real date until `launch` in campaign.json
is set, and every function that needs one refuses without it: a countdown with no
launch date is a countdown to nowhere, and posting "7 days to go" on a guess is the
mistake this file exists to prevent.

Dishes are not chosen per post. They are dealt out by walking one fixed circle of
the 11 dishes that have anime art, in calendar order, each post taking the next
`dish_count`. That is what makes the rotation rule true by construction: no dish
comes back until the other ten have appeared. check_rotation proves it anyway.
"""

import datetime as dt
import json
import os
from dataclasses import dataclass

import paths

CAMPAIGN_JSON = os.path.join(paths.HERE, "campaign.json")
KINDS = {"sign", "prices", "board", "ticket", "card", "collage", "dish", "recipe", "statement", "hero", "teaser"}
EXPECTED = {"countdown": 7, "launch": 7, "later": 19}


class LaunchDateMissing(Exception):
    pass


@dataclass(frozen=True)
class Post:
    id: str
    phase: str          # countdown (day -7 to -1), launch (day 0 to +6), later (day +7 on)
    offset: int         # days relative to launch
    kind: str
    dish_count: int
    dishes: tuple
    video: bool
    slides: int


@dataclass(frozen=True)
class Campaign:
    launch: "dt.date | None"
    circle: tuple
    posts: tuple


def phase_of(offset):
    return "countdown" if offset < 0 else "launch" if offset <= 6 else "later"


def load_campaign(path=CAMPAIGN_JSON):
    with open(path, encoding="utf-8") as f:
        raw = json.load(f)
    circle = tuple(raw["circle"])
    cursor = 0
    posts = []
    for item in sorted(raw["posts"], key=lambda p: p["offset"]):
        count = item.get("dish_count", 0)
        dishes = tuple(circle[(cursor + i) % len(circle)] for i in range(count))
        cursor += count
        posts.append(Post(id=item["id"], phase=phase_of(item["offset"]), offset=item["offset"],
                          kind=item["kind"], dish_count=count, dishes=dishes,
                          video=bool(item.get("video", False)), slides=item.get("slides", 1)))
    launch = dt.date.fromisoformat(raw["launch"]) if raw.get("launch") else None
    return Campaign(launch=launch, circle=circle, posts=tuple(posts))


def require_launch(campaign):
    if campaign.launch is None:
        raise LaunchDateMissing(
            "No launch date. Set \"launch\" in social/campaign/campaign.json (YYYY-MM-DD) "
            "before planning, rendering or handing anything off.")
    return campaign.launch


def post_date(campaign, post):
    return require_launch(campaign) + dt.timedelta(days=post.offset)


def days_to_go(post):
    return -post.offset if post.phase == "countdown" else 0


def check_shape(campaign):
    problems = []
    ids = [p.id for p in campaign.posts]
    if len(set(ids)) != len(ids):
        problems.append("post ids are not unique")
    for phase, want in EXPECTED.items():
        got = [p for p in campaign.posts if p.phase == phase]
        if len(got) != want:
            problems.append("%s has %d posts, expected %d" % (phase, len(got), want))
    countdown = [p.offset for p in campaign.posts if p.phase == "countdown"]
    if countdown != list(range(-7, 0)):
        problems.append("countdown offsets are %s, expected -7 to -1" % countdown)
    launch = [p.offset for p in campaign.posts if p.phase == "launch"]
    if launch != list(range(0, 7)):
        problems.append("launch week offsets are %s, expected 0 to 6" % launch)
    by_day = {}
    for p in campaign.posts:
        by_day.setdefault(p.offset, []).append(p.id)
    for day, ids in sorted(by_day.items()):
        if len(ids) > 1:
            problems.append("posts %s share day %+d: their hand-off folders would overwrite each other" % (" and ".join(ids), day))
    if len(set(campaign.circle)) != len(campaign.circle):
        problems.append("the dish circle repeats a dish")
    for p in campaign.posts:
        if p.kind not in KINDS:
            problems.append("%s: unknown kind %r" % (p.id, p.kind))
        if p.dish_count > len(campaign.circle):
            problems.append("%s: takes %d dishes from a circle of %d" % (p.id, p.dish_count, len(campaign.circle)))
        if p.kind == "recipe" and (p.slides != 4 or p.dish_count != 1):
            problems.append("%s: a recipe post is one dish over four slides" % p.id)
    return problems


def check_rotation(campaign, window=11):
    """Any `window` consecutive dish appearances, in calendar order, must be different dishes."""
    seq = [(post.id, dish) for post in campaign.posts for dish in post.dishes]
    problems = []
    for i, (first_post, dish) in enumerate(seq):
        for j in range(i + 1, min(i + window, len(seq))):
            if seq[j][1] == dish:
                problems.append("%s shown in %s and again in %s, within %d appearances"
                                % (dish, first_post, seq[j][0], window))
    return problems
