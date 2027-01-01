"""Tries native/android_link in a running Android (an emulator, or a phone with USB debugging). Run by the Locks workflow.

    python3 scripts/try_android_link.py APP.apk

The app is native/android_link/test/app: it asks what it is told to and writes to the log what comes of it.
"""
import base64
import json
import re
import subprocess
import sys
import time

APP = "com.teacuptide.trial"
failed = []
marks = 0


def adb(*words, check=True):
    return subprocess.run(["adb", *words], check=check, capture_output=True, text=True, errors="replace").stdout


def check(good, what, more=""):
    print("ok     " if good else "FAILED ", what, more if not good else "", flush=True)
    if not good:
        failed.append(what)
        print("         on the screen:", things(), flush=True)
        print("         in front:", re.findall(r"(?:mResumedActivity|topResumedActivity)\S*.*", adb("shell", "dumpsys", "activity", "activities", check=False))[:1])
        print("         has happened:", adb("logcat", "-d", "-v", "time", "-s", "LINK:I", check=False).splitlines()[-6:])
        for line in adb("logcat", "-d", "-t", "600", "*:W", check=False).splitlines():
            if re.search(r"AndroidRuntime|DocumentsU|DownloadStorage|Documents:|teacuptide|BackupManager|LocalTransport|SecurityException", line):
                print("         ", line[:220])


def things():
    """What stands on the screen: words, and where."""
    adb("shell", "uiautomator", "dump", "/data/local/tmp/ui.xml", check=False)
    out = []
    for node in re.findall(r"<node [^>]*>", adb("shell", "cat", "/data/local/tmp/ui.xml", check=False)):
        words = re.search(r' text="([^"]*)"', node).group(1) or re.search(r' content-desc="([^"]*)"', node).group(1)
        a, b, c, d = map(int, re.search(r'bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', node).groups())
        if words and 'enabled="true"' in node:
            out.append((words, (a + c) // 2, (b + d) // 2))
    return out


def mark():
    """A line in the log. What came before it no longer counts: wiping the log itself isn't always done at once."""
    global marks
    marks += 1
    adb("shell", "log", "-p", "i", "-t", "LINK", f"mark-{marks}.")


def said(e, within=15, of=None):
    """The newest thing of this kind that has happened since the last mark, or {}. `of` is the id it must have."""
    until = time.time() + within
    while True:
        lines = adb("logcat", "-d", "-v", "raw", "-s", "LINK:I").splitlines()
        lines = lines[lines.index(f"mark-{marks}.") + 1:] if f"mark-{marks}." in lines else []
        for line in reversed(lines):
            if line.startswith("{"):
                event = json.loads(line)
                if event["e"] == e and of in (None, event.get("id")):
                    return event
        if time.time() > until:
            return {}
        time.sleep(0.4)


def ask(what, with_=None, e="asked", within=15):
    mark()
    adb("shell", "am", "start", "-n", f"{APP}/.Trial", "--es", "what", what, "--es", "with", base64.b64encode(json.dumps(with_ or {}).encode()).decode())
    return said(e, within, (with_ or {}).get("id")) if e else {}


def touch(word, within=20, further=False):
    """Touches the first thing on the screen with this word on it, once it lies still. `further` looks below as well.
    On a slow phone one look can take most of the time there is, so it always looks four times."""
    until, before, looks = time.time() + within, None, 0
    while time.time() < until or looks < 4:
        looks += 1
        now = next(((x, y) for text, x, y in things() if text.lower() == word.lower()), None)
        if now and now == before:
            adb("shell", "input", "swipe", *map(str, now + now), "90")  # As long as a finger rests. A tap of no length can be missed.
            return True
        before = now
        if further and not now:
            w, h = map(int, re.findall(r"(\d+)x(\d+)", adb("shell", "wm", "size"))[-1])
            adb("shell", "input", "swipe", str(w // 2), str(h * 4 // 5), str(w // 2), str(h // 4), "400")
        time.sleep(1)
    return False


def to_downloads():
    """Older systems begin with what was opened lately, where nothing can be saved."""
    touch("Show roots", within=5)
    time.sleep(2)
    return touch("Downloads", within=5)


def again(e, *words):
    """A slow phone may not have been ready for the first touch. Each of these is touched in turn until it has happened."""
    for word in words * 2:
        if said(e, 8):
            return
        touch(word, within=4)


def back():
    time.sleep(3)
    adb("shell", "input", "keyevent", "4")


def main():
    adb("uninstall", APP, check=False)
    adb("install", "-g", sys.argv[1])
    adb("shell", "input", "keyevent", "82")
    for board in adb("shell", "ime", "list", "-s").split():
        adb("shell", "ime", "disable", board)  # A keyboard would cover what has to be touched.
    adb("shell", "am", "start", "-W", "-n", f"{APP}/.Trial")

    pair = ask("new_lock", {"id": "a"}, "crafted")
    check(pair.get("ok") is True and len(pair.get("shut", "")) == 88 and pair["id"] == "a", "a new lock", pair)
    locked = ask("lock", {"id": "b", "shut": pair["shut"], "text": "Zoë / 雨"}, "crafted")
    opened = ask("unlock", {"id": "c", "open": pair["open"], "text": locked.get("text")}, "crafted")
    check(opened.get("text") == "Zoë / 雨" and opened.get("id") == "c", "locked and opened", opened)
    check(ask("unlock", {"id": "d", "open": pair["shut"], "text": locked.get("text")}, "crafted").get("ok") is False, "and not with the wrong half")
    many = ask("many", {}, "many", 60)
    check(many.get("wrong") == 0 and many.get("tried") == 2000, "2000 more, one after another, inside an app", many)
    for what in ["start", "code", "publish", "bells_look", "invite", "nonsense"]:
        check(ask(what).get("can") is False, f"{what} isn't something this phone does by itself")

    age = ask("age", {"quiet": False}, "age", 30)
    check(age.get("says") in ("old", "store", "none", "unshared") and age.get("quiet") is False, "an age nobody has told is no yes", age)
    check(ask("age", {"quiet": True}, "age", 30).get("says") in ("skip", "none", "old"), "and asked quietly it stays so", said("age", 0))

    phone = ask("phone", {}, "phone")
    print("        ", phone)
    check(phone.get("heat") in (0, 1, 2, 3) and phone.get("used", 0) > 5 and phone.get("room", 0) > 5 and phone.get("text") == 1
          and phone.get("less_motion") is False and phone.get("saving") is False and 0 <= phone.get("battery", -1) <= 1, "the phone says how it is", phone)
    adb("shell", "settings", "put", "system", "font_scale", "1.3")
    adb("shell", "settings", "put", "global", "animator_duration_scale", "0")
    time.sleep(3)
    phone = ask("phone", {}, "phone")
    check(phone.get("text") == 1.45 and phone.get("less_motion") is True, "larger words and less movement are passed on", phone)
    adb("shell", "settings", "put", "system", "font_scale", "1.0")
    adb("shell", "settings", "put", "global", "animator_duration_scale", "1")
    time.sleep(3)
    check(ask("touch", {"hard": 0.5}).get("can") is True and "FATAL" not in adb("logcat", "-d", "-t", "200"), "a touch in the hand")

    check(ask("keep", {"key": "home_a", "text": "{\"x\": \"é\"}"}, "keeping") == {"e": "keeping", "key": "home_a", "ok": True}, "a home is kept")
    ask("keep", {"key": "other", "text": "no"}, "keeping")
    check(ask("all_kept", {"starts": "home_"}, "all_kept").get("all") == {"home_a": "{\"x\": \"é\"}"}, "and found with the others that begin so")
    ask("forget", {"key": "other"})
    check(ask("kept", {"key": "other"}, "kept").get("found") is False, "what was let go is gone")

    ask("share", {"image": "HERE/card.png", "text": ""}, "")
    check(touch("Caught it", within=40, further=True), "the share sheet shows apps")
    again("caught", "Caught it")
    check(said("caught").get("size", 0) > 10 and said("caught").get("type") == "image/png", "the other app gets the picture", said("caught", 0))
    check(said("shared").get("done") is True and said("shared")["to"] == APP, "and the game hears where it went", said("shared", 0))
    ask("share", {"text": "Come and see my home"}, "")
    back()
    check(said("shared").get("done") is False, "closing the sheet isn't sharing", said("shared", 0))
    check(ask("share", {"image": "HERE/nothing.png"}, "share_failed") != {}, "a picture that isn't there")

    ask("share", {"image": "HERE/Teacup Tide home.json"}, "")
    check(touch("Save", within=6) or to_downloads() and touch("Save"), "a home asks where to be saved")
    again("shared", "Save")
    check(said("shared").get("done") is True, "and is", said("shared", 0) or said("share_failed", 0))
    ask("open_file", {}, "")
    touch("Teacup Tide home.json", within=6) or to_downloads() and touch("Teacup Tide home.json")
    again("file", "23 B")
    if not said("file", 0) and touch("List view", within=4):  # Android 11's page of large pictures doesn't always hear a touch on the name.
        time.sleep(2)
        again("file", "Teacup Tide home.json")
    if not said("file", 0):  # The way somebody with a keyboard does it.
        for key in ["61", "61", "20", "66"]:
            adb("shell", "input", "keyevent", key)
    check(said("file").get("text") == "{\"home\": \"Zoë's crab\"}", "and opens again", said("file", 0))
    ask("open_file", {}, "")
    back()
    check(said("file").get("chosen") is False, "no file was picked", said("file", 0))

    for how in ["running", "closed"]:
        if how == "closed":
            adb("shell", "am", "force-stop", APP)
        mark()
        adb("shell", "am", "start", "-a", "android.intent.action.VIEW", "-c", "android.intent.category.BROWSABLE", "-d", "teacuptide://visit/K7QF")
        check(said("opened").get("url") == "teacuptide://visit/K7QF", f"opened by a link while {how}")

    # Android's own backup, kept on the phone itself instead of at Google.
    adb("shell", "bmgr", "enable", "true")
    names = [n for n in re.findall(r"\S*LocalTransport\S*", adb("shell", "bmgr", "list", "transports"))]
    check(bool(names), "this system can try a backup")
    if names:
        was = re.search(r"\* (\S+)", adb("shell", "bmgr", "list", "transports"))
        adb("shell", "bmgr", "transport", names[0])
        adb("shell", "settings", "put", "secure", "backup_local_transport_parameters", "is_encrypted=true")
        print("        ", adb("shell", "bmgr", "backupnow", APP).replace("\n", " | "))
        adb("uninstall", APP)
        adb("install", "-g", sys.argv[1])
        time.sleep(3)
        check(ask("all_kept", {"starts": ""}, "all_kept").get("all") == {"home_a": "{\"x\": \"é\"}"}, "the kept home comes back with the app", said("all_kept", 0))
        if was:
            adb("shell", "bmgr", "transport", was.group(1))

    print("All good" if not failed else f"{len(failed)} FAILED")
    raise SystemExit(1 if failed else 0)


if __name__ == "__main__":
    main()
