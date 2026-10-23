"""The campaign tool. Nothing here posts, schedules or publishes anything.

    python social/campaign/cli.py check                    rules and shape; no Chrome, no launch date needed
    python social/campaign/cli.py --launch 2026-12-01 render [--only cd-07 ...]
    python social/campaign/cli.py --launch 2026-12-01 review
    python social/campaign/cli.py --launch 2026-12-01 approve
    python social/campaign/cli.py --launch 2026-12-01 handoff [--dest DIR] [--replace]

`--launch` overrides the date in campaign.json for one run. Without a date from either place,
every command except `check` refuses. Exit codes: 0 done, 1 problems found, 2 refused.
"""

import argparse
import datetime as dt
import os
import subprocess
import sys

import paths

import figures
import handoff
import plan
import render
import review
import rules

DEFAULT_DEST = os.path.join(paths.SOCIAL, "out", "handoff")


def parser():
    p = argparse.ArgumentParser(prog="cli.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("--launch", help="launch date YYYY-MM-DD, instead of the one in campaign.json")
    p.add_argument("--out", default=paths.OUT, help="where the render goes (default %(default)s)")
    sub = p.add_subparsers(dest="command", required=True)
    sub.add_parser("check", help="the copy, figure and rotation rules")
    r = sub.add_parser("render", help="images for every post, and the 14 videos")
    r.add_argument("--only", nargs="+", metavar="ID", help="render only these post ids")
    sub.add_parser("review", help="write review.html next to the render")
    sub.add_parser("approve", help="freeze the reviewed render")
    h = sub.add_parser("handoff", help="copy the approved render into one folder per channel and day")
    h.add_argument("--dest", default=DEFAULT_DEST)
    h.add_argument("--replace", action="store_true",
                   help="delete and rebuild a hand-off this tool made earlier, including anything you saved in it")
    return p


def load(launch):
    campaign = plan.load_campaign()
    if launch:
        try:
            date = dt.date.fromisoformat(launch)
        except ValueError:
            raise SystemExit("--launch must be a date like 2026-12-01, not %r" % launch)
        import dataclasses
        campaign = dataclasses.replace(campaign, launch=date)
    return campaign


def main(argv=None):
    args = parser().parse_args(argv)
    try:
        campaign = load(args.launch)
    except SystemExit as error:
        print(error, file=sys.stderr)
        return 2
    try:
        dishes = figures.load_dishes()
        if args.command == "check":
            problems = rules.check_all(campaign, dishes)
            for problem in problems:
                print("PROBLEM", problem)
            print("%d posts, %d problem(s)" % (len(campaign.posts), len(problems)))
            return 1 if problems else 0
        plan.require_launch(campaign)
        if args.command == "render":
            problems = rules.check_all(campaign, dishes)
            if problems:
                raise handoff.HandoffRefused("not rendering, %d rule problem(s):\n  %s" % (len(problems), "\n  ".join(problems)))
            made = render.render_all(campaign, args.out, dishes, only=args.only, videos=True)
            print("%d files under %s" % (len(made), args.out))
        elif args.command == "review":
            print("wrote", review.build(campaign, args.out, dishes))
        elif args.command == "approve":
            path = handoff.approve(campaign, args.out, dishes)
            print("approved", path, handoff.digest(args.out)[:12])
        elif args.command == "handoff":
            folders = handoff.write(campaign, args.out, args.dest, dishes, replace=args.replace)
            print("%d folders under %s" % (len(folders), args.dest))
        return 0
    except (plan.LaunchDateMissing, handoff.HandoffRefused, render.RenderError, ValueError, OSError, KeyError,
            subprocess.SubprocessError, ImportError) as error:
        failed = isinstance(error, (render.RenderError, subprocess.SubprocessError, ImportError))
        print("FAILED" if failed else "REFUSED", error, file=sys.stderr)
        return 2
    except SystemExit as error:
        print(error, file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
