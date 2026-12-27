"""Gets TestFlight ready for friends outside the team, one step at a time. Run by the Friends beta workflow.

    python3 scripts/friends_beta.py report           says what is ready and what is missing, and changes nothing
    python3 scripts/friends_beta.py prepare          makes the tester group, empty and with no link, and fills in the texts
    python3 scripts/friends_beta.py send BUILD       gives that build to the group and sends it to Apple's beta review
    python3 scripts/friends_beta.py withdraw BUILD   takes that build away from the group again. The team keeps it
    python3 scripts/friends_beta.py tell BUILD       has Apple tell the group's testers once it approves that build, or now if it has
    python3 scripts/friends_beta.py open [LIMIT]     turns the public link on for at most LIMIT people (50)
    python3 scripts/friends_beta.py close            turns the public link off

The log of a public repository can be read by anyone. So this never prints the link, a tester or a contact detail, and the
contact details for Apple's reviewer are typed into App Store Connect by hand.
"""
import json
import os
import re
import sys
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

from check_apple_setup import BUNDLE, SECRETS, fail, token

GROUP = "Friends"
# What testers see beside the game. Only our own address: nobody who plays should be sent to GitHub.
SEEN = {"feedbackEmail": "hello@teacuptide.com", "marketingUrl": "https://teacuptide.com", "privacyPolicyUrl": "https://teacuptide.com/privacy"}
CONTACT = {"contactFirstName": "first name", "contactLastName": "last name", "contactPhone": "phone number",
           "contactEmail": "email"}
ROOT = Path(__file__).resolve().parent.parent


def words(name):
    """A text from store/beta. What it says about playing together is added only while the game has that switched on."""
    text = (ROOT / "store/beta" / f"{name}.txt").read_text()
    more = ROOT / "store/beta" / f"{name}_friends.txt"
    if more.exists() and re.search(r"^friends=true$", (ROOT / "game/project.godot").read_text(), re.M):
        text += more.read_text()
    if len(text.encode()) > 4000:
        fail(f"store/beta/{name}.txt is longer than Apple's 4000.")
    return text.strip()


class Apple:
    def __init__(self):
        self.authorization = "Bearer " + token()

    def __call__(self, path, body=None, method=None):
        request = urllib.request.Request(
            "https://api.appstoreconnect.apple.com/v1/" + path, data=json.dumps(body).encode() if body else None,
            headers={"Authorization": self.authorization, "Content-Type": "application/json"}, method=method)
        try:
            with urllib.request.urlopen(request, timeout=45) as response:
                return json.loads(response.read() or b"{}")
        except urllib.error.HTTPError as error:
            try:
                why = " ".join(f"[{e.get('code')}] {e.get('title', '')} {e.get('detail', '')}" for e in json.load(error)["errors"])
            except (ValueError, KeyError, TypeError, AttributeError):
                why = "no reason given"
            fail(f"Apple refused {request.get_method()} {path.split('?')[0]} with {error.code}: {why}")

    def change(self, kind, item, attributes):
        self(f"{kind}/{item}", {"data": {"type": kind, "id": item, "attributes": attributes}}, "PATCH")

    def add(self, kind, attributes, **owner):
        data = {"type": kind, "attributes": attributes,
                "relationships": {name: {"data": {"type": name + "s", "id": item}} for name, item in owner.items()}}
        if not attributes:
            del data["attributes"]
        return self(kind, {"data": data})["data"]


def find_app(apple):
    found = apple("apps?" + urllib.parse.urlencode({"filter[bundleId]": BUNDLE}))["data"]
    return next((app for app in found if app["attributes"]["bundleId"] == BUNDLE), None) or fail("There is no app record yet.")


def find_group(apple, app):
    groups = apple(f"apps/{app['id']}/betaGroups?limit=200")["data"]
    return next((g for g in groups if g["attributes"]["name"] == GROUP and not g["attributes"]["isInternalGroup"]), None)


def set_words(apple, path, kind, locale, attributes, **owner):
    """Fills in the text Apple keeps for one language, which may or may not be there already."""
    there = next((x for x in apple(path)["data"] if x["attributes"]["locale"] == locale), None)
    if there:
        apple.change(kind, there["id"], attributes)
    else:
        apple.add(kind, {"locale": locale, **attributes}, **owner)


def missing_contact(apple, app):
    about = apple(f"apps/{app['id']}/betaAppReviewDetail")["data"]["attributes"]
    return [name for key, name in CONTACT.items() if not (about.get(key) or "").strip()]


def report(apple, app):
    print(f"Apple's form: https://appstoreconnect.apple.com/apps/{app['id']}/testflight/test-info")
    missing = missing_contact(apple, app)
    print("Contact for Apple's reviewer:", "missing " + ", ".join(missing) if missing else "filled in")
    texts = [x["attributes"] for x in apple(f"apps/{app['id']}/betaAppLocalizations")["data"]]
    print("Description:", "filled in" if any(t.get("description") for t in texts) else "missing")
    for name, ours in SEEN.items():
        print(f"{name}:", "ours" if texts and all(t.get(name) == ours for t in texts) else "NOT teacuptide.com yet. Run prepare")
    group = find_group(apple, app)
    if not group:
        print(f"Group '{GROUP}': not made yet")
    else:
        about = group["attributes"]
        builds = apple(f"betaGroups/{group['id']}/builds?limit=200")["data"]
        testers = apple(f"betaGroups/{group['id']}/betaTesters?limit=200")["data"]
        print(f"Group '{GROUP}': {len(testers)} tester(s), {len(builds)} build(s), public link "
              + ("on" if about.get("publicLinkEnabled") else "off"))
    query = {"filter[app]": app["id"], "sort": "-uploadedDate", "limit": 5, "include": "buildBetaDetail"}
    recent = apple("builds?" + urllib.parse.urlencode(query))
    details = {x["id"]: x["attributes"] for x in recent.get("included", [])}
    for build in recent["data"]:
        detail = details.get((build["relationships"]["buildBetaDetail"].get("data") or {}).get("id"), {})
        who = "team only" if build["attributes"].get("buildAudienceType") == "INTERNAL_ONLY" else "can go to friends"
        told = "Apple tells testers by itself" if detail.get("autoNotifyEnabled") else "testers have to be told by hand"
        print(f"Build {build['attributes']['version']}: {who}, {detail.get('externalBuildState', 'unknown')}, {told}")


def prepare(apple, app):
    locale = app["attributes"]["primaryLocale"]
    if not find_group(apple, app):
        apple.add("betaGroups", {"name": GROUP, "publicLinkEnabled": False}, app=app["id"])
        print(f"Made the group '{GROUP}'")
    set_words(apple, f"apps/{app['id']}/betaAppLocalizations", "betaAppLocalizations", locale,
              {"description": words("description"), **SEEN}, app=app["id"])
    print("Filled in the texts testers see")
    if missing_contact(apple, app):
        print("The notes for Apple's reviewer wait for the contact, because Apple takes nothing on that form without it")
    else:
        write_review_notes(apple, app)


def write_review_notes(apple, app):
    review = apple(f"apps/{app['id']}/betaAppReviewDetail")["data"]["id"]
    apple.change("betaAppReviewDetails", review, {"notes": words("review_notes"), "demoAccountRequired": False})
    print("Filled in the notes for Apple's reviewer")


def find_build(apple, app, number):
    found = apple("builds?" + urllib.parse.urlencode({"filter[app]": app["id"], "filter[version]": number}))["data"]
    return next((b for b in found if b["attributes"]["version"] == number), None) or fail(f"Apple has no build {number}.")


def send(apple, app, number):
    missing = missing_contact(apple, app)
    if missing:
        fail("Apple's form still needs the contact's " + ", ".join(missing) + ".")
    group = find_group(apple, app) or fail("Run prepare first.")
    build = find_build(apple, app, number)
    if build["attributes"]["processingState"] != "VALID":
        fail(f"Apple says build {number} is {build['attributes']['processingState']}.")
    if build["attributes"].get("buildAudienceType") == "INTERNAL_ONLY":
        fail(f"Build {number} is for the team only, for good. Make one with 'Friends outside the team can have it' ticked.")
    from release_notes import notes
    write_review_notes(apple, app)
    set_words(apple, f"builds/{build['id']}/betaBuildLocalizations", "betaBuildLocalizations",
              app["attributes"]["primaryLocale"], {"whatsNew": notes(number)}, build=build["id"])
    apple(f"betaGroups/{group['id']}/relationships/builds", {"data": [{"type": "builds", "id": build["id"]}]})
    apple.add("betaAppReviewSubmissions", {}, build=build["id"])
    print(f"Sent build {number} to Apple's beta review")


def withdraw(apple, app, number):
    """Apple has no official way to call a beta review off from here, so this only takes the build from the group. It never
    expires a build, because that would take it from the team too and can't be undone."""
    group = find_group(apple, app) or fail("There is no group to take it from.")
    build = find_build(apple, app, number)
    apple(f"betaGroups/{group['id']}/relationships/builds", {"data": [{"type": "builds", "id": build["id"]}]}, "DELETE")
    now = apple(f"builds/{build['id']}/buildBetaDetail")["data"]["attributes"]
    review = apple(f"builds/{build['id']}/betaAppReviewSubmission").get("data")
    print(f"Took build {number} from the group. For the team: {now.get('internalBuildState')}. For friends: {now.get('externalBuildState')}. "
          f"Apple's review: {review['attributes'].get('betaReviewState') if review else 'none'}")


def tell(apple, app, number):
    build = find_build(apple, app, number)
    detail = apple(f"builds/{build['id']}/buildBetaDetail")["data"]
    state = detail["attributes"].get("externalBuildState")
    if state in ("WAITING_FOR_BETA_REVIEW", "IN_BETA_REVIEW"):
        apple.change("buildBetaDetails", detail["id"], {"autoNotifyEnabled": True})
        print(f"Apple tells the testers of build {number} by itself once it is approved")
    elif state in ("BETA_APPROVED", "READY_FOR_BETA_TESTING", "IN_BETA_TESTING"):
        apple.add("buildBetaNotifications", {}, build=build["id"])
        print(f"Told the testers of build {number}")
    else:
        fail(f"Build {number} is {state}, so there is nobody to tell.")


def link(apple, app, on, limit=50):
    group = find_group(apple, app) or fail("Run prepare first.")
    wanted = {"publicLinkEnabled": on}
    if on:
        wanted.update(publicLinkLimitEnabled=True, publicLinkLimit=limit)
    apple.change("betaGroups", group["id"], wanted)
    print(f"The public link is on for up to {limit} people. Copy it from App Store Connect." if on else "The public link is off")


def main(step="report", value=""):
    missing = [name for name in SECRETS[:3] if not os.environ.get(name)]
    if missing:
        fail("Missing repository secrets: " + ", ".join(missing) + ".")
    if step in ("send", "withdraw", "tell") and not re.fullmatch(r"\d{8}\.\d{1,4}", value):
        fail("Give the build number, such as 20261231.915.")
    if step == "open" and value and not (value.isdecimal() and 1 <= int(value) <= 10000):
        fail("The limit is a number from 1 to 10000.")
    apple = Apple()
    app = find_app(apple)
    if step == "prepare":
        prepare(apple, app)
    elif step == "send":
        send(apple, app, value)
    elif step == "withdraw":
        withdraw(apple, app, value)
    elif step == "tell":
        tell(apple, app, value)
    elif step == "open":
        link(apple, app, True, int(value or 50))
    elif step == "close":
        link(apple, app, False)
    elif step != "report":
        fail(f"There is no step called {step}.")
    report(apple, app)


if __name__ == "__main__":
    main(*sys.argv[1:])
