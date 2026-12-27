"""Prints, on one line, which versions of the game people can install at this moment. Run by the Public pages workflow.

    python3 scripts/newest.py

"team" is the newest build testers in the team have, "friends" every build the group outside the team has, and "store" the
version in the App Store. Each is asked of Apple, so the game never speaks of a version that can't be had. The game reads
this in game/play/newer.gd. It is public: only numbers go in.
"""
import json
import re
import urllib.parse
import urllib.request

from check_apple_setup import BUNDLE
from friends_beta import Apple, find_app, find_group
from release_notes import order

NUMBER = re.compile(r"\d{8}\.\d{1,4}")
OUT = "IN_BETA_TESTING"  # Apple's word for a build that testers can install.


def choose(answer, group):
    """`answer` is Apple's list of builds with their buildBetaDetail, `group` the ids of the builds given to friends."""
    details = {x["id"]: x["attributes"] for x in answer.get("included", []) if x["type"] == "buildBetaDetails"}
    team, friends = [], []
    for build in answer["data"]:
        about, number = build["attributes"], build["attributes"]["version"]
        detail = details.get((build["relationships"]["buildBetaDetail"].get("data") or {}).get("id"), {})
        if about.get("expired") or about.get("processingState") != "VALID" or not NUMBER.fullmatch(number):
            continue
        if detail.get("internalBuildState") == OUT:
            team.append(number)
        if detail.get("externalBuildState") == OUT and build["id"] in group:
            friends.append(number)
    return {"team": max(team, key=order, default=""), "friends": sorted(friends, key=order)}


def in_store():
    """The version in the App Store, or "" before there is one. Anybody may ask this."""
    with urllib.request.urlopen("https://itunes.apple.com/lookup?" + urllib.parse.urlencode({"bundleId": BUNDLE, "country": "au"}), timeout=45) as response:
        found = json.load(response)["results"]
    version = found[0]["version"] if found else ""
    return version if re.fullmatch(r"\d+\.\d+\.\d+", version) else ""


def main():
    apple = Apple()
    app = find_app(apple)
    answer = apple("builds?" + urllib.parse.urlencode({"filter[app]": app["id"], "filter[expired]": "false", "sort": "-uploadedDate", "limit": 200, "include": "buildBetaDetail"}))
    group = find_group(apple, app)
    theirs = {b["id"] for b in apple(f"betaGroups/{group['id']}/builds?limit=200")["data"]} if group else set()
    print(json.dumps({**choose(answer, theirs), "store": in_store()}))


if __name__ == "__main__":
    main()
