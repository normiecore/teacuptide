"""On a Mac: does Android open what an iPhone locks, and an iPhone what Android locks? Run by the Locks workflow.

    python3 scripts/check_locks.py              builds both and tries them against each other
    python3 scripts/check_locks.py --keep FILE  also writes some made by Apple, for tests where there is no Mac

It compiles native/apple_link/lock.m, the file that goes into the iPhone app, and native/android_link's Lock.java, the
one that goes into the Android app.
"""
import base64
import pathlib
import random
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
WORK = ROOT / "build" / "locks"
TEXTS = ["", "a", "K7QF2MWTXK7QF2MWTXK7QF2M", "fifteen letters", "sixteen letters!", "seventeen letters", "G'day, how's the crab? \U0001F980",
         "Zoë, 雨, مرحبا, नमस्ते", "two\nlines\tand a tab", "x" * 4096, "Long Sand é " * 3000]
ROUNDS = 40


class Side:
    """One phone's locks, as a program that answers a line with a line."""

    def __init__(self, name, *words):
        self.name = name
        self.it = subprocess.Popen(words, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True, encoding="utf-8")

    def ask(self, *words):
        self.it.stdin.write(" ".join(words) + "\n")
        self.it.stdin.flush()
        line = self.it.stdout.readline()
        if not line:
            raise SystemExit(f"{self.name} stopped")
        return line.rstrip("\n")

    def pair(self):
        return self.ask("new").split(" ")

    def lock(self, shut, text):
        return self.ask("lock", shut, base64.b64encode(text.encode()).decode())

    def unlock(self, open_, locked):
        said = self.ask("unlock", open_, locked)
        return None if said == "no" else base64.b64decode(said[1:]).decode()


def build():
    WORK.mkdir(parents=True, exist_ok=True)
    apple, android = ROOT / "native/apple_link", ROOT / "native/android_link"
    subprocess.run(["xcrun", "clang", "-fobjc-arc", "-fmodules", "-Wall", "-framework", "Foundation", "-framework", "Security",
                    "-o", WORK / "lock_say", apple / "lock.m", apple / "lock_say.m"], check=True)
    subprocess.run(["javac", "-d", WORK, android / "src/com/teacuptide/link/Lock.java", android / "test/LockSay.java"], check=True)
    return Side("iPhone", WORK / "lock_say"), Side("Android", "java", "-cp", WORK, "LockSay")


def main():
    phones = build()
    failed = 0
    for maker in phones:  # Whose pair it is, who locks with it, and who opens it.
        for locker in phones:
            for opener in phones:
                wrong = tried = 0
                for text in TEXTS * ROUNDS:
                    open_, shut = maker.pair()
                    locked = locker.lock(shut, text)
                    tried += 1
                    wrong += locked == "no" or opener.unlock(open_, locked) != text
                failed += wrong
                print(f"{'FAILED' if wrong else 'ok    '}  {maker.name}'s pair, {locker.name} locks, {opener.name} opens: {tried - wrong} of {tried}")
    chance = random.Random(3)
    for locker, opener in [phones, phones[::-1]]:
        wrong = 0
        for _ in range(300):
            open_, shut = opener.pair()
            raw = bytearray(base64.b64decode(locker.lock(shut, TEXTS[2])))
            raw[chance.randrange(len(raw))] ^= 1 << chance.randrange(8)
            wrong += opener.unlock(open_, base64.b64encode(raw).decode()) is not None
            stranger = opener.pair()[0]
            wrong += opener.unlock(stranger, locker.lock(shut, TEXTS[2])) is not None
        failed += wrong
        print(f"{'FAILED' if wrong else 'ok    '}  {opener.name} refuses what was changed on the way, and what was for somebody else")
    if "--keep" in sys.argv:
        apple = phones[0]
        lines = ["# Locked by Apple's own code on a Mac, by scripts/check_locks.py. Each line: a key made for this test and used for",
                 "# nothing else, what was locked, and what it says."]
        for text in [t for t in TEXTS if "\n" not in t and len(t) < 5000]:
            open_, shut = apple.pair()
            lines.append(f"{open_} {apple.lock(shut, text)} {text}")
        pathlib.Path(sys.argv[sys.argv.index("--keep") + 1]).write_text("\n".join(lines) + "\n", encoding="utf-8")
    raise SystemExit(f"{failed} went wrong" if failed else 0)


if __name__ == "__main__":
    main()
