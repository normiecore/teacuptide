"""Puts the release log into TestFlight's What to Test: this release at the top, then the last few.

    python3 scripts/release_notes.py show [BUILD]    prints what testers of that build read (the top of the log, if none is given), and warns if it is too long
    python3 scripts/release_notes.py check           stops a build whose notes are missing, too long or those of the last build
    python3 scripts/release_notes.py send BUILD      gives Apple the notes of a build, waiting until it is there

The log is store/beta/releases.md, and what it says there about writing it is all there is to know. The TestFlight workflow
runs `check` before a build and `send` after it. The Release notes workflow runs `send` alone, for a build that is out already.
"""
import json
import os
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from check_apple_setup import fail

ROOT = Path(__file__).resolve().parent.parent
LOG = ROOT / "store/beta/releases.md"
NEXT = "Next build"
LIMIT = 4000  # Apple's, for What to Test.
PAST = 3  # How many past releases to show.
PATIENCE = 40 * 60  # Seconds to wait for Apple to list a build and finish with it.


def releases(text):
    """[(build number or NEXT, what it says)], newest first."""
    parts = re.split(r"^## (.+)$", text, flags=re.M)[1:]
    found = [(name.strip(), body.strip()) for name, body in zip(parts[::2], parts[1::2])]
    for place, (name, body) in enumerate(found):
        if not re.fullmatch(r"\d{8}\.\d{1,4}", name) and (name != NEXT or place):
            fail(f"'{name}' in {LOG.name} is not a build number.")
        if not re.search(r"^- \S", body, re.M):
            fail(f"{LOG.name} says nothing about '{name}'.")
    numbers = [order(name) for name, _ in found if name != NEXT]
    if numbers != sorted(set(numbers), reverse=True):
        fail(f"The builds in {LOG.name} are not in order, newest first.")
    return found


def order(number):
    """Build numbers count up by day, then by time without its leading zeros."""
    return tuple(int(part) for part in number.split("."))


def past(body):
    """A release once there is a newer one: what it asked people to try is over, wherever that stood in it."""
    return re.sub(r"^Please try$.*?(?=^[^\s-]|\Z)", "", body, flags=re.M | re.S).strip()


def compose(found, build="", more="", draft=False):
    """What testers of a build read. Past releases go in whole or not at all. Only a draft may be longer than Apple allows."""
    names = [name for name, _ in found]
    if build in names:
        first = names.index(build)
    elif names and (not build or names[0] == NEXT and (len(names) == 1 or order(build) > order(names[1]))):
        first = 0
    else:
        fail(f"{LOG.name} has no notes for {build or "any build"}.")
    text = f"THIS RELEASE{', ' + build if build else ''}\n\n{found[first][1]}\n\n{more.strip()}".strip()
    size = len(text.encode())
    if size > LIMIT:
        why = f"The notes for this release are {size} long and Apple takes {LIMIT}. Shorten them in {LOG.name} before the build."
        if not draft:
            fail(why)
        print("::warning::" + why)  # Many changes add a line at once. None of them should have to wait for that.
    title = "\n\nPAST RELEASES"
    for name, body in found[first + 1:first + 1 + PAST]:
        entry = f"{title}\n\n{name}\n{past(body)}"
        if len((text + entry).encode()) > LIMIT:
            break
        text += entry
        title = ""
    return text


def notes(build="", draft=False):
    from friends_beta import words
    return compose(releases(LOG.read_text()), build, words("what_to_test"), draft)


def stale(found, last):
    """Why these notes can't go out with a new build when `last` is the newest one, or nothing if they can."""
    if not found or found[0][0] != NEXT:
        return f"Write what is new under '## {NEXT}' at the top of store/beta/releases.md."
    if last and (len(found) < 2 or found[1][0] != last):
        return f"store/beta/releases.md still has to say what was in {last}. Give those notes that number, and put what is new since then above them."
    if len(found) > 1 and past(found[0][1]) == past(found[1][1]):
        return f"The notes for the next build are the same as those of {found[1][0]}."
    return ""


def check():
    def github(path):
        request = urllib.request.Request(f"https://api.github.com/repos/{os.environ['GITHUB_REPOSITORY']}/{path}", headers={
            "Accept": "application/vnd.github+json", "Authorization": "Bearer " + os.environ["GITHUB_TOKEN"]})
        with urllib.request.urlopen(request, timeout=45) as response:
            return json.load(response)

    tags = [tag["ref"].rsplit("build-", 1)[1] for tag in github("git/matching-refs/tags/build-")]
    last = max(tags, key=order, default="")
    why = stale(releases(LOG.read_text()), last)
    if why:
        fail(why)
    print(notes())
    if last:
        print(f"\nEverything since {last}. What players notice of it belongs in the notes above:")
        since = github(f"compare/build-{last}...{os.environ.get('COMMIT') or os.environ['GITHUB_SHA']}")
        if since["status"] in ["behind", "diverged"]:  # Its homes might hold what this code doesn't know.
            fail(f"This is older than {last}, which testers already have.")
        for commit in since["commits"]:
            print("  " + commit["commit"]["message"].splitlines()[0])


def send(build):
    """Apple lists a build some minutes after the upload, and testers get it when Apple is done. The notes go in as soon as
    it is listed, and are looked at again at the end."""
    from friends_beta import Apple, find_app, set_words
    text = notes(build)
    until = time.time() + PATIENCE
    state = "not listed yet"
    while True:
        try:
            apple = Apple()  # Apple's pass lasts ten minutes, so a new one each time.
            app = find_app(apple)
            query = urllib.parse.urlencode({"filter[app]": app["id"], "filter[version]": build})
            found = next((b for b in apple("builds?" + query)["data"] if b["attributes"]["version"] == build), None)
            if found:
                state = found["attributes"]["processingState"]
                path, locale = f"builds/{found['id']}/betaBuildLocalizations", app["attributes"]["primaryLocale"]

                def there():
                    return next((x["attributes"].get("whatsNew") for x in apple(path)["data"]
                                 if x["attributes"]["locale"] == locale), None)
                if there() != text:
                    set_words(apple, path, "betaBuildLocalizations", locale, {"whatsNew": text}, build=found["id"])
                if state == "VALID" and there() == text:
                    print(f"Testers can install {build}, and its notes say:\n\n{text}")
                    return
        except (SystemExit, urllib.error.URLError, TimeoutError) as error:
            state = str(error).replace("::error::", "")
        if state in ("INVALID", "FAILED"):
            fail(f"Apple says build {build} is {state}.")
        if time.time() > until:
            fail(f"The notes of {build} are not in TestFlight. The last answer was: {state}. Run the Release notes workflow later.")
        print(f"Waiting for Apple: {state}", flush=True)
        time.sleep(60)


def main(step="show", build=""):
    if build and not re.fullmatch(r"\d{8}\.\d{1,4}", build) or step == "send" and not build:
        fail("Give a build number, such as 20261231.915.")
    if step == "show":
        print(notes(build, draft=True))
    elif step == "check":
        check()
    elif step == "send":
        send(build)
    else:
        fail(f"There is no step called {step}.")


if __name__ == "__main__":
    main(*sys.argv[1:])
