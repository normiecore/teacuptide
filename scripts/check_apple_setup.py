"""Checks the GitHub secrets and Apple records an upload needs, and registers the bundle ID.

Never prints a secret. Apple only lets people create the app record on its website, so a missing one stops here with
instructions.
"""
import base64
import json
import os
import subprocess
import tempfile
import time
import urllib.error
import urllib.parse
import urllib.request
from pathlib import Path

BUNDLE = "com.normiecore.shellbound"
SECRETS = ("ASC_KEY_ID", "ASC_ISSUER_ID", "ASC_KEY_P8", "APPLE_TEAM_ID")


def fail(message):
    raise SystemExit("::error::" + message + " See docs/TESTFLIGHT.md.")


def b64(data):
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def raw_signature(der):
    """Turns OpenSSL's DER signature into the 64 bytes a web token uses."""
    def integer(offset):
        length = der[offset + 1]
        return der[offset + 2:offset + 2 + length], offset + 2 + length
    r, offset = integer(2)  # A P-256 signature is short enough for one-byte lengths.
    s, _ = integer(offset)
    return b"".join(int.from_bytes(x, "big").to_bytes(32, "big") for x in (r, s))


def token():
    now = int(time.time())
    header = {"alg": "ES256", "kid": os.environ["ASC_KEY_ID"], "typ": "JWT"}
    claims = {"iss": os.environ["ASC_ISSUER_ID"], "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}
    message = ".".join(b64(json.dumps(part).encode()) for part in (header, claims))
    with tempfile.TemporaryDirectory() as folder:
        key = Path(folder, "key.p8")
        key.touch(0o600)
        key.write_text(os.environ["ASC_KEY_P8"].strip() + "\n")
        result = subprocess.run(["openssl", "dgst", "-sha256", "-sign", str(key)],
                                input=message.encode(), capture_output=True)
    if result.returncode:
        fail("ASC_KEY_P8 could not be read as a key. Paste the whole AuthKey file, including its first and last lines.")
    return message + "." + b64(raw_signature(result.stdout))


def main():
    missing = [name for name in SECRETS if not os.environ.get(name)]
    if missing:
        fail("Missing repository secrets: " + ", ".join(missing) + ".")
    authorization = "Bearer " + token()

    def call(path, body=None, method=None, optional=False):
        request = urllib.request.Request(
            "https://api.appstoreconnect.apple.com/v1/" + path,
            data=json.dumps(body).encode() if body else None,
            headers={"Authorization": authorization, "Content-Type": "application/json"}, method=method)
        try:
            with urllib.request.urlopen(request, timeout=45) as response:
                return json.load(response)
        except urllib.error.HTTPError as error:
            if optional:
                return {"data": None, "refused": f"{error.code} {error.read().decode(errors='replace')[:600]}"}
            fail(f"Apple answered {error.code}. Check the three ASC_ secrets, that the key has the Admin role, "
                 "and that no agreement is waiting in App Store Connect.")

    # The filter also matches longer IDs that start the same way, so compare exactly.
    found = call("bundleIds?" + urllib.parse.urlencode({"filter[identifier]": BUNDLE}))["data"]
    if not any(item["attributes"]["identifier"] == BUNDLE for item in found):
        call("bundleIds", {"data": {"type": "bundleIds", "attributes": {
            "identifier": BUNDLE, "name": "Shellbound", "platform": "IOS"}}})
        print("Registered bundle ID " + BUNDLE)
    found = call("bundleIds?" + urllib.parse.urlencode({"filter[identifier]": BUNDLE}))["data"]
    turn_on_services(call, next(item["id"] for item in found if item["attributes"]["identifier"] == BUNDLE))
    if not call("apps?" + urllib.parse.urlencode({"filter[bundleId]": BUNDLE}))["data"]:
        fail(f"The bundle ID {BUNDLE} is ready, but there is no app record yet. In App Store Connect choose "
             "Apps > + > New App and pick that bundle ID, then run this again.")
    app = call("apps?" + urllib.parse.urlencode({"filter[bundleId]": BUNDLE}))["data"][0]["id"]
    turn_on_game_center(call, app)
    print("Apple setup is ready")


def turn_on_services(call, bundle):
    """Game Center, iCloud and notifications have to be allowed for the app ID before a build that uses them can be signed."""
    on = {item["attributes"]["capabilityType"] for item in call(f"bundleIds/{bundle}/bundleIdCapabilities")["data"]}
    wanted = {"GAME_CENTER": [], "ICLOUD": [{"key": "ICLOUD_VERSION", "options": [{"key": "XCODE_6", "enabled": True}]}], "PUSH_NOTIFICATIONS": []}
    for name, settings in wanted.items():
        if name not in on:
            call("bundleIdCapabilities", {"data": {"type": "bundleIdCapabilities",
                "attributes": {"capabilityType": name, "settings": settings},
                "relationships": {"bundleId": {"data": {"type": "bundleIds", "id": bundle}}}}})
            print("Turned on", name)


def turn_on_game_center(call, app):
    """Game Center answers "not recognised" until the app has a Game Center record and its version is ticked.
    A refusal here is only reported, because the build itself does not need it."""
    def say(what, answer):
        print(what + ":", "::warning::" + answer["refused"] if answer.get("refused") else "done")
        return answer.get("data")

    detail = call(f"apps/{app}/gameCenterDetail", optional=True).get("data")
    if not detail:
        detail = say("Game Center record", call("gameCenterDetails", {"data": {"type": "gameCenterDetails",
            "relationships": {"app": {"data": {"type": "apps", "id": app}}}}}, optional=True))
    versions = call(f"apps/{app}/appStoreVersions?limit=5", optional=True).get("data") or []
    for version in versions:
        state = version["attributes"].get("appVersionState") or version["attributes"].get("appStoreState")
        if state != "PREPARE_FOR_SUBMISSION":
            continue
        ticked = call(f"appStoreVersions/{version['id']}/gameCenterAppVersion", optional=True).get("data")
        if not ticked:
            ticked = say("Game Center version", call("gameCenterAppVersions", {"data": {"type": "gameCenterAppVersions",
                "relationships": {"appStoreVersion": {"data": {"type": "appStoreVersions", "id": version["id"]}}}}}, optional=True))
        if ticked and not ticked["attributes"].get("enabled"):
            say("Game Center switched on", call("gameCenterAppVersions/" + ticked["id"], {"data": {"type": "gameCenterAppVersions",
                "id": ticked["id"], "attributes": {"enabled": True}}}, method="PATCH", optional=True))
    print("Game Center:", "has a record" if detail else "no record", f"and {len(versions)} app version(s)")


if __name__ == "__main__":
    main()
