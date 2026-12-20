#!/usr/bin/env python3
"""Makes the app's own alert sounds. iOS plays at most 30 seconds of a notification sound."""
import math, pathlib, struct, wave
R = pathlib.Path(__file__).parent.parent; RATE = 22050
def bell(buf, at, f, level, decay):
    for partial, gain in ((1, 1), (2.0, .3), (3.01, .12)):
        for i in range(int(min(decay * 5, len(buf) / RATE - at) * RATE)):
            t = i / RATE
            buf[int(at * RATE) + i] += level * gain * min(1, t / .008) * math.exp(-t * partial ** .6 / decay) * math.sin(2 * math.pi * f * partial * t)
def save(name, buf):
    top = max(map(abs, buf)); tail = int(.05 * RATE)
    for i in range(tail): buf[-1 - i] *= i / tail
    with wave.open(str(R / "App/Resources" / name), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", int(x / top * 29000)) for x in buf))
soft = [0.0] * (4 * RATE)
for k, f in enumerate((523.25, 783.99, 987.77)): bell(soft, .32 * k, f, 1, .8)
save("starlight.wav", soft)
pulse = [0.0] * (6 * RATE)
for r in range(4):
    for k, f in enumerate((440.0, 659.26)): bell(pulse, 1.3 * r + .2 * k, f, 1, .4)
save("beacon.wav", pulse)
alarm = [0.0] * (26 * RATE)
for r in range(13):      # gets louder over the first 10 seconds
    for k, f in enumerate((698.46, 880.0, 1046.5, 880.0)): bell(alarm, 2 * r + .22 * k, f, min(1, .3 + r * .14), .35)
save("wakeup.wav", alarm)
