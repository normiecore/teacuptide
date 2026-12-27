#!/usr/bin/env python3
"""Records what the game would really play and measures it. Nothing here needs ears.

    listen.py --place sea --light day --seconds 60
    listen.py --place long_sand --light dusk --rain 0.7 --wind 0.4 --no-music --name wet_beach
    listen.py --seconds 8 --do "1 play tap; 2 effect clink 1.2 0.5; 3 keep fire 0.6 4"        (no --place: only these)
    listen.py --place sea --seconds 40 --do "15 place long_sand; 30 light night"
    listen.py --prove            that level, speed and joins come out exactly as they go in

Also --walking, --resting 1, --others, --seed 3, --out FOLDER. It writes NAME.wav, NAME.png and NAME.json there and prints
the loudness second by second, the peaks, and what was played when. Several can run at once.

It works in a small project of its own (build/listen) with a copy of game/audio, so new files are heard at once and nobody
else is disturbed. With xvfb-run it runs through Godot's film mode: many times faster than real time, and the same every
time. Without, it records in real time.
"""
import argparse, fcntl, json, os, shutil, subprocess, sys, time
from pathlib import Path
import numpy as np
sys.path.insert(0, str(Path(__file__).resolve().parent))
import kit

ROOT = Path(__file__).resolve().parents[3]
GAME = ROOT / "game"
WORK = ROOT / "build/listen"
PROJECT = """config_version=5
[application]
config/name="Listen"
[editor]
movie_writer/mix_rate=44100
movie_writer/video_quality=0.1
[audio]
driver/mix_rate=44100
[display]
window/size/viewport_width=16
window/size/viewport_height=16
"""


def godot():
    if os.environ.get("GODOT"):
        return os.environ["GODOT"]
    return str(sorted(Path.home().glob(".cache/shellbound-godot/*/Godot_v*_linux.x86_64"))[-1])


def prepare():
    """Bring the copy up to date. Only one at a time may do so."""
    WORK.mkdir(parents=True, exist_ok=True)
    with open(WORK / ".lock", "w") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        p = WORK / "project"
        (p / "tests").mkdir(parents=True, exist_ok=True)
        if not (p / "project.godot").exists() or (p / "project.godot").read_text() != PROJECT:
            (p / "project.godot").write_text(PROJECT)
        changed = copy(GAME / "tests/listen.gd", p / "tests/listen.gd")
        if not (p / "sayings.gd").exists():  # The one thing audio/music.gd asks of the rest of the game.
            (p / "sayings.gd").write_text("class_name Sayings\nextends RefCounted\n\n\nstatic func capital(words: String) -> String:\n\treturn words.left(1).to_upper() + words.substr(1)\n")
            changed = True
        here = set()
        for f in (GAME / "audio").rglob("*"):
            if f.is_file() and f.suffix not in (".import", ".uid", ".tmp"):
                here.add(f.relative_to(GAME))
                changed |= copy(f, p / f.relative_to(GAME))
        for f in (p / "audio").rglob("*"):
            if f.is_file() and f.suffix not in (".import", ".uid") and f.relative_to(p) not in here:
                f.unlink()
                Path(str(f) + ".import").unlink(missing_ok=True)
                changed = True
        for f in (p / "audio").rglob("*.import"):  # Caught half written the last time. Godot would not try it again by itself.
            if "valid=false" in f.read_text():
                f.unlink()
                changed = True
        if changed or not (p / ".godot").exists():
            for _ in range(2):  # It can crash as it closes the first time, with the work done.
                if subprocess.run([godot(), "--headless", "--path", p, "--import"], capture_output=True).returncode == 0:
                    break


def copy(a, b):
    if b.exists() and b.stat().st_mtime_ns == a.stat().st_mtime_ns and b.stat().st_size == a.stat().st_size:
        return False
    b.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(a, b)
    return True


def record(plan, name="listen", folder=None, ready=False):
    """Plays the plan and gives back the sound and what was played: [seconds, part, name, file, pitch, dB]."""
    if not ready:
        prepare()
    folder = Path(folder or WORK / "out")
    folder.mkdir(parents=True, exist_ok=True)
    tmp = folder / (".%s.%d" % (name, os.getpid()))
    tmp.mkdir(exist_ok=True)
    film = bool(shutil.which("xvfb-run")) and not plan.get("real_time")
    (tmp / "plan.json").write_text(json.dumps({**plan, "film": film}))
    ask = ["-s", "res://tests/listen.gd", "--", str(tmp / "plan.json"), str(tmp / "out.f32"), str(tmp / "log.json")]
    fast = ["xvfb-run", "-a", godot(), "--audio-driver", "Dummy", "--rendering-driver", "opengl3", "--path", str(WORK / "project"),
            "--disable-vsync", "--fixed-fps", "60", "--write-movie", str(tmp / "film.avi")]
    real = [godot(), "--headless", "--path", str(WORK / "project"), "--max-fps", "120"]
    if film:
        said = subprocess.run(fast + ask, capture_output=True, text=True, timeout=600)
    else:
        said = subprocess.run(real + ask, capture_output=True, text=True, timeout=plan["seconds"] * 2 + 60)
    errors = [l for l in (said.stdout + said.stderr).splitlines() if "ERROR" in l and "still in use at exit" not in l or l.strip().startswith("at: ") and "res://" in l]
    if not (tmp / "log.json").exists():
        raise SystemExit("Godot gave nothing back:\n" + (said.stdout + said.stderr)[-3000:])
    log = json.loads((tmp / "log.json").read_text())
    x = np.fromfile(tmp / "out.f32", "<f4").reshape(-1, 2).astype(float)
    shutil.rmtree(tmp)
    if log["rate"] != kit.SR:
        from scipy import signal
        g = np.gcd(int(log["rate"]), kit.SR)
        x = signal.resample_poly(x, kit.SR // g, int(log["rate"]) // g, axis=0)
    if log["lost"]:
        errors.append("lost %d frames: too busy, record it again" % log["lost"])
    return x, log["played"], errors


def loudness_over_time(x, step=1.0):
    """LUFS of each second (K weighted, no gate)."""
    from scipy import signal
    e = signal.sosfilt(kit._k(), x, axis=0) ** 2
    n = kit.secs(step)
    return [round(float(-0.691 + 10 * np.log10(e[i:i + n].mean(0).sum() + 1e-12)), 1) for i in range(0, max(1, len(e) - n + 1), n)]


def jumps(x, worst=5):
    """Moments where the wave bends far more sharply than around them, such as a cut or a dropped piece."""
    m = kit.mono(x)
    d = np.abs(np.diff(m, 2))
    ref = np.sqrt(np.convolve(d ** 2, np.ones(441) / 441, "same")) + 2e-5
    r = d / ref
    out = []
    for _ in range(worst):
        i = int(np.argmax(r))
        if r[i] < 14:
            break
        out.append((round(i / kit.SR, 3), round(float(r[i]), 1)))
        r[max(0, i - 2000):i + 2000] = 0
    return out


def report(x, played, errors, name, folder):
    folder = Path(folder)
    kit.save(str(folder / (name + ".wav")), np.clip(x, -1, 1 - 1 / 32768))
    m = kit.measure(x)
    m["second_by_second"] = loudness_over_time(x)
    m["jumps"] = jumps(x)
    (folder / (name + ".json")).write_text(json.dumps({"measured": m, "played": played, "errors": errors}, indent=1))
    kit.picture([("%s (from %.0f s)" % (name, a), x[kit.secs(a):kit.secs(a + 60)]) for a in np.arange(0, max(1, len(x) / kit.SR - 1), 60)][:6], str(folder / (name + ".png")))
    s = np.array(m["second_by_second"])
    print("%s: %.1f s, %.1f LUFS, loudest %.1f, true peak %.1f dB, centre %d Hz, phone %.1f" % (name, m["seconds"], m["lufs"], m["loudest"], m["peak"], m["centre_hz"], m["phone"]))
    print("each second: quietest %.1f, middle %.1f, loudest %.1f" % (s.min(), np.median(s), s.max()))
    print(" ".join("%.0f" % v for v in s))
    for t, part, what, file, pitch, db in played:
        if part == "words":
            print("%7.2f  words   %s: %s" % (t, what, file))
        elif part == "piece":
            print("%7.2f  music   %s" % (t, what))
        elif part != "music":
            print("%7.2f  %-7s %-16s %-28s x%.3f %+.1f dB" % (t, part, what, file, pitch, db))
    notes = [p for p in played if p[1] == "music"]
    if notes:
        print("music: %d notes, %s" % (len(notes), ", ".join("%s %d" % (v, sum(p[2] == v for p in notes)) for v in sorted({p[2] for p in notes}))))
    if m["jumps"]:
        print("sharp bends, worth a look:", m["jumps"])
    for e in errors:
        print(e)
    print("wrote", folder / (name + ".wav"), folder / (name + ".png"))


# ---------- proof ----------

def match(x, src, at):
    """Where src lies in x near `at` seconds, how loud it is against the original, and what is left after taking it out."""
    from scipy import signal
    a = kit.secs(max(0, at - 0.5))
    piece = kit.stereo(x)[a:a + len(src) + kit.secs(1.0)]
    src = kit.stereo(src)
    c = sum(signal.fftconvolve(piece[:, i], src[::-1, i]) for i in range(2))
    lag = int(np.argmax(c)) - len(src) + 1
    got = piece[max(0, lag):lag + len(src)]
    s = src[max(0, -lag):][:len(got)]
    gain = float((got * s).sum() / (s ** 2).sum())
    left = got - gain * s
    return (a + lag) / kit.SR, kit.to_db(gain), 10 * np.log10((left ** 2).sum() / ((gain * s) ** 2).sum() + 1e-12)


def prove(folder):
    prepare()
    audio = GAME / "audio"
    ok = True
    def say(good, text):
        nonlocal ok
        ok &= good
        print("ok     " if good else "WRONG  ", text)
    small = sorted((audio / "small").glob("*_1.wav"))[:3] or [audio / "files/place.wav", audio / "files/knock.wav"]
    long = [p for p in sorted((audio / "nature").glob("*.ogg")) if kit.sf.info(str(p)).duration > 30][:2] if (audio / "nature").exists() else []
    old = [audio / "files/sea.wav"] if not long and (audio / "files/sea.wav").exists() else []
    for f in small + long + old:
        path = "res://" + str(f.relative_to(GAME))
        src = kit.load(str(f))
        begin = 7.0 if f in long else 0.0
        src = src[kit.secs(begin):kit.secs(begin + 20.0)]
        x, _, errors = record({"seconds": len(src) / kit.SR + 1.5, "do": [[0.5, "file", path, "Nature" if f in long else "Small", begin]]}, "prove", folder, True)
        at, gain, left = match(x, src, 0.5)
        # A long sound fits its source over all its length only if no sample was dropped or doubled and the speed is right.
        say(abs(gain) < 0.1 and left < -25 and not errors, "%s: starts at %.4f s, level %+.2f dB, what differs is %.0f dB below it" % (f.name, at, gain, -left))
        half = len(src) // 2
        if f in long:
            a, b = match(x, src[:half], 0.5)[0], match(x, src[half:], 0.5 + half / kit.SR)[0]
            say(abs(b - a - half / kit.SR) < 0.0002, "%s: the second half comes %.4f s after the first, and should after %.4f" % (f.name, b - a, half / kit.SR))
    x, _, _ = record({"seconds": 25.0, "do": []}, "nothing", folder, True)
    say(np.abs(x).max() < 1e-4, "with nothing asked for there is silence (highest sample %.5f at %.3f s)" % (np.abs(x).max(), np.abs(x).max(1).argmax() / kit.SR))
    if long:
        prove_melts(folder, say)
    print("All as it should be." if ok else "Something is not as it should be.")
    return ok


def prove_melts(folder, say):
    """Two minutes of one place without waves, music or animals: where one part of a bed melts into another nothing may stick out."""
    x, played, errors = record({"seconds": 150.0, "place": "green_pool", "light": "day", "music_on": False, "seed": 5}, "melts", folder, True)
    begins = [p[0] for p in played if p[1] == "nature" and " from " in p[3]]
    loud = np.array(loudness_over_time(x, 0.5))
    n = lambda a, b: loud[int(a * 2):int(b * 2)]
    for t in [t for t in begins if 12 < t < 135]:
        during, around = n(t, t + 5.0).mean(), np.concatenate([n(t - 5.0, t), n(t + 5.0, t + 10.0)]).mean()
        say(abs(during - around) < 1.6, "a bed melts at %.1f s: %+.1f dB against the seconds around it" % (t, during - around))
    bends = [j for j in jumps(x) if any(abs(j[0] - t) < 0.2 or abs(j[0] - t - 5.0) < 0.2 for t in begins)]
    say(not bends and not errors, "no click where parts begin or end" if not bends else "clicks at %s" % bends)


# ---------- asking ----------

def words(text):
    out = []
    for part in filter(None, (p.strip() for p in (text or "").split(";"))):
        w = part.split()
        def val(v):
            if v in ("true", "false"):
                return v == "true"
            try:
                return float(v)
            except ValueError:
                return v
        out.append([float(w[0]), w[1]] + [val(v) for v in w[2:]])
    return sorted(out, key=lambda a: a[0])


def main():
    ask = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ask.add_argument("--place", default="")
    ask.add_argument("--light", default="day")
    ask.add_argument("--seconds", type=float, default=30.0)
    for v in ["rain", "wind", "resting"]:
        ask.add_argument("--" + v, type=float, default=0.0)
    ask.add_argument("--walking", action="store_true")
    ask.add_argument("--others", action="store_true")
    ask.add_argument("--no-music", action="store_true")
    ask.add_argument("--real-time", action="store_true")
    ask.add_argument("--do", default="")
    ask.add_argument("--seed", type=int, default=1)
    ask.add_argument("--name", default="")
    ask.add_argument("--out", default=str(WORK / "out"))
    ask.add_argument("--prove", action="store_true")
    a = ask.parse_args()
    if a.prove:
        return 0 if prove(a.out) else 1
    plan = {"place": a.place, "light": a.light, "seconds": a.seconds, "rain": a.rain, "wind": a.wind, "resting": a.resting, "walking": a.walking,
            "others": a.others, "music_on": not a.no_music, "seed": a.seed, "do": words(a.do), "real_time": a.real_time}
    name = a.name or "_".join(filter(None, [a.place or "sounds", a.light if a.place else "", str(a.seed)]))
    x, played, errors = record(plan, name, a.out)
    report(x, played, errors, name, a.out)
    return 1 if errors else 0


if __name__ == "__main__":
    sys.exit(main())
