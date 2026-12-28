"""Turns raw sound takes into the sounds of the game: silence cut off, everything at its own
loudness, loops without a seam. Run with a python that has numpy, scipy and av:
    python tools/sounds.py <folder with the raw takes>          -> audio/sfx/*
    python tools/sounds.py <folder with the raw music> music    -> musig/<name>.ogg
The takes were made with ElevenLabs, see audio/README.md."""
import os
import sys
import wave

import av
import numpy as np
from scipy.signal import butter, sosfilt

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SR = 44100
# dB compared to a hit with the sword
LEVELS = dict(
    ui_move=-16, ui_ok=-11, ui_back=-13, ui_page=-15, battle_start=-2, turn_ready=-10,
    hit_blade=0, hit_claw=-1, hit_big=2, faint=-3, heal=-6, card_throw=-5, card_wobble=-4,
    card_caught=0, card_broke=-2, level_up=-3, el_fire=0, el_water=-1, el_ice=-2, el_earth=1,
    el_elec=-3, el_wind=-2, el_nature=-1, el_dark=0, step_grass=-20, step_stone=-20, chest=-4,
    notice=-6, crystal=-8, pixie_song=-7, lever=-4, bolt=3, bell=0, call_b=1, knock=1, howl=-6, yap=-2, oar=-12, stomp=0,
    amb_meadow=-22, amb_forest=-22, amb_cave=-24, amb_wind=-20, amb_fire=-14, amb_fall=-12)
LONGEST = dict(ui_move=.12, ui_ok=.3, ui_back=.3, ui_page=.35, step_grass=.22, step_stone=.22, turn_ready=.6)
SWORD = -15.0
# beats per minute: loops are cut to whole bars
MUSIC = dict(forest=96, deadland=72, sleeper=96, saltmere=60, shore=96)


def load(path):
    out = []
    r = av.AudioResampler(format="fltp", layout="stereo", rate=SR)
    with av.open(path) as c:
        for f in c.decode(audio=0):
            out += [x.to_ndarray() for x in r.resample(f)]
    return np.concatenate(out, axis=1).astype(np.float64)


def envelope(x, sec):
    k = int(SR * sec)
    c = np.cumsum(np.concatenate([[0.0], x * x]))
    return np.sqrt(np.maximum((c[k:] - c[:-k]) / k, 1e-12))


def loudness(x, loop):
    """Of the loudest tenth of a second, or of the whole thing. Bass counts for less"""
    y = sosfilt(butter(2, 80 if loop else 150, "highpass", fs=SR, output="sos"), x)
    v = np.sqrt((y * y).mean()) if loop else envelope(np.pad(y, SR // 10), 0.1).max()
    return 20 * np.log10(max(v, 1e-9))


def limit(x, top=0.93):
    """Rounds off the peaks instead of cutting them"""
    knee = 0.6
    a = np.abs(x)
    return np.where(a <= knee, x, np.sign(x) * (knee + (top - knee) * np.tanh((a - knee) / (top - knee))))


def seamless(x, fade):
    k = int(SR * fade)
    n = x.shape[-1] - k
    t = np.linspace(0, np.pi / 2, k)
    y = x[..., :n].copy()
    y[..., :k] = y[..., :k] * np.sin(t) + x[..., n:] * np.cos(t)
    return y


def save(path, x):
    x = np.atleast_2d(x).astype(np.float32)
    if path.endswith(".wav"):
        with wave.open(path, "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
            w.writeframes((x[0] * 32767).astype(np.int16).tobytes())
        return
    if x.shape[0] == 1:
        x = np.repeat(x, 2, axis=0)
    with av.open(path, "w", format="ogg") as f:
        s = f.add_stream("vorbis", rate=SR, options={"strict": "experimental"})
        s.bit_rate = 160000
        s.layout = "stereo"
        for i in range(0, x.shape[1], 1024):
            fr = av.AudioFrame.from_ndarray(x[:, i:i + 1024].copy(), format="fltp", layout="stereo")
            fr.sample_rate = SR
            fr.pts = i
            for p in s.encode(fr):
                f.mux(p)
        for p in s.encode(None):
            f.mux(p)


def sound(src, name):
    x = load(os.path.join(src, name + ".mp3")).mean(axis=0)
    loop = name.startswith("amb_")
    if loop:
        # single loud events get tiresome in a loop
        e = np.interp(np.arange(len(x)), np.linspace(0, len(x), len(x) - int(SR * .05) + 1), envelope(x, .05))
        x = x * np.minimum(1, (3 * np.median(e) / np.maximum(e, 1e-9))) ** 0.7
        x = seamless(x, 1.0)
    else:
        e = envelope(np.pad(x, (0, SR // 200)), 0.005)
        on = np.where(e > e.max() * 0.04)[0]
        off = np.where(e > e.max() * 0.006)[0]
        x = x[max(0, on[0] - 60):min(len(x), off[-1] + SR // 20)]
        if name in LONGEST:
            x = x[:int(SR * LONGEST[name])]
        k = min(len(x) // 3, SR // 20)
        x[-k:] *= np.linspace(1, 0, k)
        x[:40] *= np.linspace(0, 1, 40)
    for _ in range(3):      # rounding the peaks takes a bit of loudness away
        x = limit(x * 10 ** ((SWORD + LEVELS[name] - loudness(x, loop)) / 20))
    out = name.replace("call_b", "call")
    save(os.path.join(ROOT, "audio", "sfx", out + (".ogg" if loop else ".wav")), x)
    print("%-13s %.2f s  %.1f dB  peak %.2f" % (out, len(x) / SR, loudness(x, loop), np.abs(x).max()))


def music(src, name):
    x = load(os.path.join(src, name + ".mp3"))
    bar = 240.0 / MUSIC[name]
    e = envelope(np.pad(x.mean(axis=0), SR // 10), 0.4)
    on = np.where(e > e.max() * 0.15)[0]
    start, end = on[0] / SR, on[-1] / SR
    bars = int((end - start - bar) // bar)
    a = int(start * SR)
    x = seamless(x[:, a:a + int((bars + 1) * bar * SR)], bar)
    x = sosfilt(butter(2, 45, "highpass", fs=SR, output="sos"), x)
    x = limit(x * 10 ** ((-19.0 - loudness(x.mean(axis=0), True)) / 20))
    save(os.path.join(ROOT, "musig", name.capitalize() + ".ogg"), x)
    v = envelope(x.mean(axis=0), 4.0)[::SR * 4]
    print(name, "%d bars, %.1f s, every 4 s:" % (bars, x.shape[1] / SR), np.round(20 * np.log10(v), 1))


if __name__ == "__main__":
    os.makedirs(os.path.join(ROOT, "audio", "sfx"), exist_ok=True)
    for n in (MUSIC if sys.argv[2:] == ["music"] else LEVELS):
        if not os.path.exists(os.path.join(sys.argv[1], n + ".mp3")):
            print("no", n)
            continue
        (music if n in MUSIC else sound)(sys.argv[1], n)
