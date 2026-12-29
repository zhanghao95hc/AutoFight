"""Trim and mix the three original Sound recordings. Python 3, numpy and FFmpeg."""
import pathlib
import subprocess
import wave

import numpy as np

root = pathlib.Path(__file__).resolve().parent.parent
source = root / "qa-output" / "sound-originals"
dest = root / "assets" / "audio"
dest.mkdir(parents=True, exist_ok=True)


def read(name):
    path = source / (name + ".wav")
    if name == "places" and not path.exists():
        path = source / "places.wav.partial"
    # Only the first 15 s of each 16 s section are used.
    with wave.open(str(path), "rb") as w:
        assert (w.getframerate(), w.getnchannels(), w.getsampwidth()) == (48000, 2, 2)
        raw = w.readframes(w.getnframes())
        audio = np.frombuffer(raw[:len(raw)//4*4], "<i2").reshape(-1, 2) / 32768.
        assert len(audio) >= {"foley":28,"places":47,"embers":96}[name]*48000
        return audio


def encode(name, samples, peak=.78):
    samples = samples * (peak / max(.001, np.abs(samples).max()))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", "48000", "-ac", "2",
                    "-i", "-", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5",
                    str(dest / (name + ".ogg"))], input=samples.astype("<f4").tobytes(), check=True)


def suite(src, names, seconds):
    take = read(src)
    for i, name in enumerate(names):
        n = seconds * 48000
        track = take[i*n:(i+1)*n - (48000 if src=="places" else 0)].copy()
        edge = 12000
        fade = np.linspace(0, np.pi / 2, edge)[:, None]
        track[:edge] = track[:edge] * np.sin(fade) + track[-edge:] * np.cos(fade)
        encode(name, track[:-edge], .62)


def effect(name, *layers):
    parts = []
    for start, duration, speed, delay, gain in layers:
        clip = foley[round(start*48000):round((start+duration)*48000)]
        part = clip[np.arange(0, len(clip), speed).astype(int)]
        part *= gain / max(.001, np.abs(part).max())
        part[:96] *= np.linspace(0, 1, 96)[:, None]
        tail = min(len(part)//3, 4100)
        part[-tail:] *= np.linspace(1, 0, tail)[:, None]
        parts.append((round(delay*48000), part))
    out = np.zeros((max(t+len(p) for t,p in parts), 2))
    for t, part in parts:
        out[t:t+len(part)] += part
    encode(name, out)


foley = read("foley")
effect("deal", (0, .88, 1., 0, 1))
effect("upgrade", (26.07, .5, .83, 0, .8), (2., .7, 1.02, .20, .82))
effect("guard", (1.995, .7, .73, 0, 1), (6., .88, 1.32, .014, .91))
effect("wings", (24., .24, .64, 0, 1), (24., .24, .79, .17, .82), (24., .24, .86, .37, .64))
effect("inhale", (10.1, .69, .54, 0, 1))
effect("breath", (10.77, 2.44, 1.03, 0, 1), (6., 1.4, .85, 0, .83))
effect("strike", (21.99, .44, 1.26, 0, .91), (24.22, .26, .86, 0, .46))
effect("arrow", (24., .58, 1.49, 0, 1))
effect("tap", (13.977, .156, 1, 0, 1))
effect("heal", (16.1, 2.1, 1.34, 0, 1))
effect("bell", (19.97, 1.96, 1., 0, 1))
effect("smash", (6., 1.26, .92, 0, 1), (21.99, .48, .75, 0, .73))
effect("coin", (26.045, .71, 1, 0, 1))
effect("ice", (26.23, .46, 1.36, 0, 1), (16.4, .86, 1.3, .04, .35))
suite("embers", ["route", "prepare", "battle", "boss"], 24)
suite("places", ["river", "clock", "forge"], 16)
