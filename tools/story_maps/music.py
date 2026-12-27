"""The music of the painted river, and the notes of the lute. Made from scratch with numpy.
Run with a python that has numpy and av:  python tools/story_maps/music.py
Overwrites musig/Painted_River*.ogg and Scenes/Story/note_*.wav"""
import os
import wave

import av
import numpy as np

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
SR = 44100
# the same four keys as in Global/quests.gd: up, left, down, right = A, D, F, G
KEYS = [440.0, 293.66, 349.23, 392.0]
SONG = [1, 3, 0, 3, 2, 1, 2, 3, 0, 3, 2, 1]
WRONG_AT, WRONG_NOTE = 6, 0
BEAT = 1.25
LENGTH = 64.0


def pluck(f, sec=3.0, bright=0.5, seed=1):
    """Karplus-Strong string"""
    rng = np.random.default_rng(seed)
    n = int(SR * sec)
    p = int(round(SR / f))
    buf = rng.uniform(-1, 1, p)
    for _ in range(int((1 - bright) * 8)):
        buf = (buf + np.roll(buf, 1)) / 2
    buf /= np.abs(buf).max()
    out = np.zeros(n)
    for i in range(0, n, p):
        k = min(p, n - i)
        out[i:i + k] = buf[:k]
        buf = 0.996 * (0.5 * buf + 0.5 * np.roll(buf, 1))
    out[-2000:] *= np.linspace(1, 0, 2000)
    return out


def loop_noise(n, lo, hi, seed):
    """Noise between two frequencies that loops without a seam"""
    rng = np.random.default_rng(seed)
    f = np.fft.rfftfreq(n, 1 / SR)
    amp = np.exp(-((np.log(np.maximum(f, 1)) - np.log((lo * hi) ** .5)) / np.log(hi / lo)) ** 2 * 3)
    x = np.fft.irfft(amp * np.exp(2j * np.pi * rng.random(len(f))), n)
    return x / np.abs(x).max()


def river(true_song):
    n = int(SR * LENGTH)
    t = np.arange(n) / SR
    whole = lambda f: round(f * LENGTH) / LENGTH      # so that it loops
    slow = lambda k, ph=0.0: 0.5 + 0.5 * np.sin(2 * np.pi * k * t / LENGTH + ph)
    out = np.zeros((2, n))
    for ch in range(2):
        d = 0.03 * (ch * 2 - 1)
        for f, a, k in ((73.42, .30, 2), (110.0, .16, 3), (146.83, .20, 5), (220.0, .07, 4), (174.61, .06, 7), (293.66, .035, 6)):
            for det in (-0.35, 0.0, 0.4):
                out[ch] += a / 3 * np.sin(2 * np.pi * whole(f + det + d) * t + k + det) * (0.45 + 0.55 * slow(k, k + ch * .5))
        out[ch] += loop_noise(n, 300, 1400, 3 + ch) * 0.05 * (0.5 + 0.5 * slow(9, ch))
        out[ch] += loop_noise(n, 60, 160, 13 + ch) * 0.05
    song = list(SONG)
    if not true_song:
        song[WRONG_AT] = WRONG_NOTE
    dry = np.zeros(n)

    def add(sig, at, vol):
        i = int(at * SR) % n
        idx = (i + np.arange(len(sig))) % n
        np.add.at(dry, idx, sig * vol)

    for start in (6.0, 36.0):
        for i, k in enumerate(song):
            add(pluck(KEYS[k], 4.0, 0.35, i), start + i * BEAT + (i // 4) * BEAT, 0.20)
            if i % 4 == 0:
                add(pluck(146.83 if i % 8 == 0 else 110.0, 4.0, 0.2, 40 + i), start + i * BEAT + (i // 4) * BEAT, 0.16)
    rng = np.random.default_rng(9)                    # drops of water
    for _ in range(22):
        k = np.arange(int(SR * .12)) / SR
        f = rng.uniform(900, 1800)
        add(np.sin(2 * np.pi * (f * k + f * 2 * k * k)) * np.exp(-k * 45), rng.uniform(0, LENGTH), rng.uniform(.02, .05))
    for ch in range(2):
        wet = np.zeros(n)
        for i, (sec, g) in enumerate(((.11, .5), (.19, .42), (.31, .34), (.47, .26), (.71, .2), (1.03, .14), (1.49, .1))):
            wet += np.roll(dry, int((sec + .013 * ch * (i + 1)) * SR)) * g
        out[ch] += dry * 0.8 + wet * 0.7
    out *= 0.6 / np.abs(out).max()
    return out.astype(np.float32)


def ogg(path, x):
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


if __name__ == "__main__":
    ogg(os.path.join(ROOT, "musig", "Painted_River.ogg"), river(False))
    ogg(os.path.join(ROOT, "musig", "Painted_River_true.ogg"), river(True))
    for i, f in enumerate(KEYS):
        x = pluck(f, 1.6, 0.5, 7) * 0.5
        with wave.open(os.path.join(ROOT, "Scenes", "Story", "note_%d.wav" % i), "wb") as w:
            w.setnchannels(1), w.setsampwidth(2), w.setframerate(SR)
            w.writeframes((x * 32767).astype(np.int16).tobytes())
    print("ok")
