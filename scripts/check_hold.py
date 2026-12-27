"""Stops a build from reaching anybody while sending is on hold.

    python3 scripts/check_hold.py COMMIT_OR_BUILD    run by the TestFlight and Friends beta workflows

An open issue in this repository with the label "hold", opened by the owner, means: nothing goes to testers. To say go for
one version and keep the hold for everything else, write a line in that issue: "Go: " and the whole commit (40 letters and
digits), or for Friends beta the build number. Closing the issue ends the hold. Only the issue's own text counts, never a
comment, because anybody can comment here. If GitHub can't be asked, nothing is sent. By hand:

    GITHUB_REPOSITORY=normiecore/teacuptide python3 scripts/check_hold.py 0123456789012345678901234567890123456789
"""
import json
import os
import re
import sys
import urllib.error
import urllib.request

LABEL = "hold"


def verdict(issues, wanted):
    """Why this may not go out, or nothing if it may. `issues` are the open ones with the label, as GitHub lists them."""
    for issue in issues:
        if "pull_request" in issue:
            continue
        # Only the owner and helpers can set the label. Whoever opened an issue can change its words, so a go counts only in the owner's.
        words = (issue.get("body") or "") if issue.get("author_association") == "OWNER" else ""
        if wanted not in re.findall(r"^Go: ([0-9a-f]{40}|\d{8}\.\d{1,4})\s*$", words, re.M):
            return f"Sending to testers is on hold: {issue['html_url']} has no line that says 'Go: {wanted}'."
    return ""


def main(wanted):
    if not re.fullmatch(r"[0-9a-f]{40}|\d{8}\.\d{1,4}", wanted):
        raise SystemExit("::error::Give the whole commit, 40 letters and digits, or a build number.")
    headers = {"Accept": "application/vnd.github+json"}
    if os.environ.get("GITHUB_TOKEN"):
        headers["Authorization"] = "Bearer " + os.environ["GITHUB_TOKEN"]
    request = urllib.request.Request(
        f"https://api.github.com/repos/{os.environ['GITHUB_REPOSITORY']}/issues?labels={LABEL}&state=open&per_page=100", headers=headers)
    try:
        with urllib.request.urlopen(request, timeout=45) as response:
            issues = json.load(response)
    except (urllib.error.URLError, TimeoutError) as error:
        raise SystemExit(f"::error::GitHub did not say whether there is a hold, so nothing is sent: {error}")
    why = verdict(issues, wanted)
    if why:
        raise SystemExit("::error::" + why)
    print("There is a go for this one" if issues else "There is no hold")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "")
