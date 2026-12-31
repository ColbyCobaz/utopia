# Makes every sound in this folder, out of nothing but maths.
#   python make_sounds.py            all of them
#   python make_sounds.py caw blast  just these
# Don't like one? Change its recipe and run this again, or simply put your own .wav
# with the same name here instead (then don't run this for that name).
import math, random, struct, sys, wave, os
from multiprocessing import Pool

SR = 32000
TAU = math.tau
HERE = os.path.dirname(os.path.abspath(__file__))

# --- Tools ---
def T(seconds): return int(seconds * SR)
def blank(s): return [0.0] * T(s)
def noise(s): return [random.uniform(-1, 1) for _ in range(T(s))]
def val(v, t): return v(t) if callable(v) else v

def svf(x, freq, q=0.7, mode="low"):   # a filter whose pitch can move
    low = band = 0.0; out = []; move = callable(freq); k = 1.0 / q
    g = math.tan(math.pi * min((0 if move else freq), SR * 0.45) / SR)
    for n, v in enumerate(x):
        if move and n % 16 == 0:
            g = math.tan(math.pi * min(max(freq(n / SR), 15.0), SR * 0.45) / SR)
        a = 1.0 / (1.0 + g * (g + k))
        v3 = v - low
        v1 = a * band + a * g * v3
        v2 = low + g * v1
        band = 2 * v1 - band; low = 2 * v2 - low
        out.append(v2 if mode == "low" else v1 * k if mode == "band" else v - k * v1 - v2)
    return out
def low(x, f, q=0.7): return svf(x, f, q, "low")
def band(x, f, q=2.0): return svf(x, f, q, "band")
def high(x, f, q=0.7): return svf(x, f, q, "high")

def env(x, f): return [v * f(n / SR) for n, v in enumerate(x)]
def fall(rate, rise=0.002): return lambda t: min(t / rise, 1.0) * math.exp(-t * rate)
def swell(length, peak=0.5):   # up and down again
    return lambda t: math.sin(math.pi * 0.5 * min(t / (length * peak), 1.0)) ** 2 if t < length * peak \
        else max(math.cos(math.pi * 0.5 * (t - length * peak) / (length * (1 - peak))), 0.0) ** 2
def gain(x, g): return [v * g for v in x]
def add(*many):
    out = [0.0] * max(len(x) for x in many)
    for x in many:
        for n, v in enumerate(x): out[n] += v
    return out
def late(x, s): return [0.0] * T(s) + x
def drive(x, much): return [math.tanh(v * much) for v in x]

def tone(s, freq, shape=None, fm=None):   # freq can move; shape = loudness of each overtone
    out = []; p = random.random(); shape = shape or [1.0]
    for n in range(T(s)):
        t = n / SR
        f = val(freq, t) * (1.0 + (fm(t) if fm else 0.0))
        p += f / SR
        out.append(sum(a * math.sin(TAU * p * (k + 1)) for k, a in enumerate(shape) if a and f * (k + 1) < SR * 0.45))
    return out

def ring(s, parts):   # something struck: [pitch, how fast it dies, loudness]
    out = blank(s)
    for f, d, a in parts:
        w = TAU * f / SR; k = math.exp(-d / SR); g = a
        for n in range(len(out)):
            out[n] += g * math.sin(w * n); g *= k
            if g < 1e-4: break
    return out

def grains(s, many, lo, hi, die=(500, 2500), loud=lambda t: 1.0):   # lots of tiny knocks: sand, gravel, legs
    out = blank(s); size = len(out); t = 0.0
    while True:
        t += random.expovariate(max(val(many, t), 0.5))
        if t >= s: return out
        f = math.exp(random.uniform(math.log(lo), math.log(hi)))
        w = TAU * f / SR; k = math.exp(-random.uniform(*die) / SR)
        g = random.uniform(0.15, 1.0) ** 2 * loud(t) * random.choice((-1, 1)); at = int(t * SR)
        for n in range(at, min(at + 900, size)):
            out[n] += g * math.sin(w * (n - at)); g *= k
            if -2e-3 < g < 2e-3: break

def dry(s, lo=1500, hi=8500, grit=0.45):   # dry sand: a soft rush of air with a fine grain, no clicks
    x = low(high(noise(s), lo, 0.6), hi, 0.6)
    fine = low(noise(s), 170)
    return [v * (1 - grit + grit * min(abs(f) * 9, 1.8)) for v, f in zip(x, fine)]

def bubbles(s, many, lo, hi, loud=lambda t: 1.0):
    out = blank(s); size = len(out); t = 0.0
    while True:
        t += random.expovariate(max(val(many, t), 0.3))
        if t >= s: return out
        f = random.uniform(lo, hi); last = random.uniform(0.02, 0.09) * (700 / f) ** 0.4; up = random.uniform(0.3, 1.4)
        g = random.uniform(0.2, 1.0) * loud(t); p = 0.0; at = int(t * SR); m = int(last * SR)
        for n in range(m):
            if at + n >= size: break
            x = n / m; p += f * (1 + up * x * x) / SR
            out[at + n] += g * math.sin(TAU * p) * min(x * 12, 1.0) * (1 - x) ** 2

def room(x, tail=0.6, much=0.3):   # a little echo of its own
    x = x + blank(tail); wet = [0.0] * len(x)
    for d in (0.0297, 0.0371, 0.0411, 0.0437):
        size = T(d); buf = [0.0] * size; g = 10 ** (-3 * d / tail); dull = 0.0
        for n, v in enumerate(x):
            y = buf[n % size]; dull += (y - dull) * 0.45; buf[n % size] = v + dull * g; wet[n] += y * 0.25
    return [a + much * b for a, b in zip(x, wet)]

def loop(x, over=0.5):   # the end melts into the beginning, so it never clicks
    m = T(over); body = x[:-m]; tail = x[-m:]
    for n in range(m):
        k = n / m; body[n] = body[n] * math.sin(k * math.pi / 2) + tail[n] * math.cos(k * math.pi / 2)
    return body

def growl(s, f, rough, mouth, q=2.5, breath=0.25):   # a throat: buzz, roughened, through an open mouth
    r = low(noise(s), 90); src = []; p = 0.0
    for n in range(T(s)):
        t = n / SR; p += val(f, t) * (1 + rough * r[n] * 6) / SR
        src.append(2 * (p % 1.0) - 1.0)
    src = add(gain(src, 0.6), gain(noise(s), breath))
    return add(band(src, mouth, q), gain(band(src, lambda t: val(mouth, t) * 2.3, q), 0.6), gain(low(src, 300), 0.3))

R = {}     # one-shots
L = {}     # loops
def shot(name, many=1):
    def keep(f): R[name] = (f, many); return f
    return keep
def goes_round(name):
    def keep(f): L[name] = (f, 1); return f
    return keep
u = random.uniform

# --- You ---
@shot("step_sand", 5)
def _():   # the foot goes in, then pushes off
    a = u(0.8, 1.2)
    return env(dry(0.24, u(1300, 1800), u(6500, 8500)), lambda t: math.exp(-((t - 0.045) / 0.028) ** 2) + 0.45 * a * math.exp(-((t - 0.125) / 0.04) ** 2))
@shot("step_stone", 5)
def _(): return add(env(low(noise(0.1), u(600, 900)), fall(70)), ring(0.1, [(u(170, 220), 60, 0.35), (u(700, 1000), 110, 0.12)]), gain(grains(0.1, 90, 2000, 5000), 0.18))
@shot("step_wet", 4)
def _(): return add(env(band(noise(0.16), lambda t: 500 + 2500 * t, 1.2), fall(26, 0.008)), gain(bubbles(0.16, 30, 500, 1100), 0.35))
@shot("jump", 3)
def _(): return env(band(noise(0.2), lambda t: 500 + 3500 * t, 0.9), swell(0.2, 0.3))
@shot("land", 3)
def _(): return add(env(low(noise(0.2), 420), fall(30)), ring(0.2, [(u(85, 100), 28, 0.6)]), gain(grains(0.2, 160, 900, 3500, loud=fall(18)), 0.3))
@shot("land_sand", 3)
def _():
    return add(env(dry(0.5, 1000, 7500), lambda t: min(t / 0.012, 1) * math.exp(-t * 10)), gain(env(low(noise(0.5), 260), fall(26, 0.008)), 0.5))
@shot("splash", 3)
def _(): return add(env(band(noise(0.7), lambda t: 1500 * math.exp(-t * 4) + 500, 0.8), fall(9, 0.01)), gain(bubbles(0.7, lambda t: 60 * math.exp(-t * 3), 350, 1300), 0.5))
@shot("hurt")
def _(): return room(add(env(low(noise(0.4), 700), fall(18)), gain(tone(0.4, lambda t: 330 * math.exp(-t * 4) + 70, [1, 0.5, 0.3, 0.2]), 0.0), env(tone(0.4, lambda t: 260 * math.exp(-t * 5) + 60, [1, 0.6, 0.3]), fall(9)), gain(ring(0.4, [(1710, 14, 0.3), (2590, 18, 0.2), (3730, 25, 0.15)]), 0.7)), 0.4, 0.25)
@shot("recover")
def _(): return room(ring(0.9, [(784, 6, 0.4), (1176, 7, 0.35), (1568, 9, 0.15)]), 0.6, 0.4)
@shot("tear")     # the violet portal rips open as you die
def _(): return env(add(band(noise(0.55), lambda t: 200 + 5200 * (t / 0.55) ** 2, 1.6), gain(tone(0.55, lambda t: 60 + 380 * (t / 0.55) ** 2, [1, 0.5, 0.4, 0.2]), 0.35)), lambda t: min(t * 3, 1) * min((0.55 - t) * 25, 1))
@shot("snap")
def _(): return room(add(env(low(noise(0.25), 1500), fall(40)), env(tone(0.25, lambda t: 210 * math.exp(-t * 16) + 42), fall(10))), 0.7, 0.35)
@shot("pour_back")
def _(): return add(env(band(noise(0.8), lambda t: 4500 * math.exp(-t * 4) + 500, 1.2), swell(0.8, 0.25)), gain(env(dry(0.8), lambda t: math.exp(-((t - 0.3) / 0.2) ** 2)), 0.6), gain(env(tone(0.8, lambda t: 520 - 260 * t, [1, 0.3]), swell(0.8, 0.3)), 0.3))

# --- Portals ---
@shot("throw", 2)
def _(): return add(env(band(noise(0.22), lambda t: 3800 * math.exp(-t * 9) + 500, 1.5), fall(14, 0.004)), gain(env(tone(0.22, lambda t: 900 * math.exp(-t * 8) + 200, [1, 0.25]), fall(16)), 0.4))
@shot("jelly", 3)     # it gives under you, then throws you up, still wobbling
def _():
    f = u(150, 180); s = 0.6; wob = u(13, 16)
    def pitch(t):   # sinks as it squashes, then springs up past where it started
        if t < 0.05: return f * (1.25 - 9.0 * t)
        up = 1.0 - math.exp(-(t - 0.05) * 11)
        return f * (0.8 + 1.35 * up) * (1 + 0.10 * math.exp(-t * 5) * math.sin(TAU * wob * t))
    boing = env(tone(s, pitch, [1.0, 0.45, 0.16, 0.05]), lambda t: min(t / 0.006, 1.0) * math.exp(-t * 6.5))
    squish = env(band(noise(0.14), lambda t: 420 + 5200 * t, 1.6), swell(0.14, 0.3))
    drops = bubbles(0.3, 34, 380, 1000, lambda t: math.exp(-t * 9))
    g = u(1250, 1450)
    glow = env(ring(s, [[g, 7, 0.5], [g * 1.5, 9, 0.3], [g * 2.02, 12, 0.18]]), lambda t: min(t / 0.05, 1.0))
    return room(add(gain(boing, 0.9), gain(squish, 0.5), gain(drops, 0.35), late(gain(glow, 0.09), 0.05)), 0.3, 0.12)
@shot("stick", 2)
def _(): return room(add(env(low(noise(0.15), 900), fall(45)), ring(0.5, [(392, 9, 0.45), (590, 11, 0.3), (987, 16, 0.16)])), 0.4, 0.3)
@shot("recall")
def _(): return env(add(band(noise(0.26), lambda t: 500 + 4500 * (t / 0.26) ** 2, 1.5), gain(tone(0.26, lambda t: 260 + 800 * (t / 0.26) ** 2, [1, 0.25]), 0.35)), lambda t: (t / 0.26) ** 1.5 * min((0.26 - t) * 60, 1))
@shot("caught", 2)
def _(): return add(ring(0.25, [(659, 18, 0.4), (988, 22, 0.25)]), env(low(noise(0.1), 1200), fall(70)))
@shot("switch", 3)
def _(): return add(ring(0.12, [(u(860, 900), 45, 0.4), (u(1500, 1600), 60, 0.2)]), gain(grains(0.12, 220, 2000, 6000, loud=fall(30)), 0.3))
@shot("empty")
def _(): return env(band(noise(0.16), 700, 1.5), swell(0.16, 0.3))
@shot("gulp")     # something alive goes in
def _(): return room(add(env(tone(0.35, lambda t: 420 * math.exp(-t * 7) + 90 + 200 * max(t - 0.2, 0), [1, 0.4, 0.15]), fall(8, 0.01)), gain(env(band(noise(0.35), lambda t: 2500 * math.exp(-t * 9) + 300, 1.4), fall(12)), 0.8)), 0.3, 0.3)
@shot("launch")
def _(): return room(add(env(low(noise(0.5), lambda t: 3500 * math.exp(-t * 10) + 200), fall(9)), env(tone(0.5, lambda t: 260 * math.exp(-t * 11) + 45, [1, 0.4]), fall(8)), gain(env(band(noise(0.5), lambda t: 1000 + 3000 * t, 2), swell(0.5, 0.3)), 0.4)), 0.5, 0.25)
@shot("ready")    # the whirl is tight enough to throw
def _(): return ring(0.3, [(587, 13, 0.35), (880, 15, 0.3), (1318, 20, 0.12)])

# --- Breaking and moving things ---
def boom(s, deep, bright): return add(env(low(noise(s), lambda t: bright * math.exp(-t * 7) + 90), fall(5.5)), gain(env(tone(s, lambda t: deep * 2.4 * math.exp(-t * 14) + deep), fall(6)), 1.0))
@shot("blast", 3)
def _(): return drive(room(add(boom(0.9, 44, 2600), gain(env(dry(0.9, 900, 7000), fall(4.5, 0.02)), 0.5)), 0.7, 0.3), 1.5)
@shot("blast_fire", 2)
def _(): return drive(room(add(boom(1.2, 40, 3600), gain(env(band(noise(1.2), lambda t: 900 * math.exp(-t * 1.5) + 150, 0.7), swell(1.2, 0.15)), 0.9), gain(grains(1.2, lambda t: 90 * math.exp(-t), 1500, 5000), 0.5)), 0.8, 0.3), 1.6)
@shot("rubble", 3)
def _(): return room(add(boom(0.5, 55, 1500), gain(low(grains(1.1, lambda t: 150 * math.exp(-t * 2.6), 250, 2200, (60, 300)), 3000), 0.9)), 0.6, 0.3)
@shot("mend", 2)      # rubble, backwards: it all pulls itself together and shuts
def _():
    s = 0.42
    x = add(gain(low(grains(s, lambda t: 60 + 500 * t, 250, 2000, (80, 400)), 2600), 0.8), gain(band(noise(s), lambda t: 300 + 900 * t, 1.4), 0.35))
    hum = env(tone(s, lambda t: 110 + 160 * t, [1.0, 0.5, 0.25]), lambda t: (t / s) ** 2 * 0.5)
    return room(add(env(add(x, hum), lambda t: (t / s) ** 1.6), late(gain(boom(0.25, 70, 900), 0.8), s - 0.03)), 0.35, 0.2)
@shot("grind", 2)   # stone sliding over stone
def _():
    s = 1.3; wob = low(noise(s), 14); wob = [abs(v) * 10 for v in wob]
    x = add(low(noise(s), 260, 1.6), gain(band(noise(s), 750, 1.5), 0.35), gain(low(grains(s, 260, 200, 1500, (100, 500)), 1800), 0.35))
    x = [v * (0.45 + min(w, 1.0)) for v, w in zip(x, wob)]
    return room(add(env(x, lambda t: min(t * 12, 1) * min((s - t) * 8, 1)), late(gain(boom(0.3, 50, 700), 0.9), s - 0.12)), 0.6, 0.3)
@shot("seal")     # the big one
def _():
    s = 2.6
    return room(add(env(add(low(noise(s), 180, 1.5), gain(low(grains(s, 200, 150, 1200, (80, 400)), 1500), 0.5)), swell(s, 0.3)), gain(env(tone(s, 73.4, [1, 0.7, 0.4, 0.3, 0.2]), swell(s, 0.4)), 0.25), gain(ring(s, [(293.7, 1.6, 0.3), (440, 1.9, 0.25), (587.3, 2.4, 0.15), (880, 3, 0.08)]), 0.8)), 1.4, 0.45)
@shot("shatter", 3)   # brittle stone
def _(): return room(add(env(low(noise(0.3), 1800), fall(30)), gain(ring(0.4, [(u(900, 1500), 30, 0.3), (u(1900, 2600), 40, 0.2), (u(3000, 4200), 50, 0.15)]), 0.7), gain(grains(0.6, lambda t: 260 * math.exp(-t * 7), 700, 4200, (150, 600)), 0.6)), 0.35, 0.2)
@shot("sizzle", 2)
def _(): return env(add(high(noise(0.6), 3200), gain(grains(0.6, 160, 2500, 8000), 0.6)), lambda t: min(t * 60, 1) * math.exp(-t * 6))

# --- Finds ---
def chord(notes, s, die, gap): return add(*[late(ring(s, [(f, die, 0.35), (f * 2.0, die * 1.7, 0.12), (f * 3.01, die * 2.6, 0.05)]), k * gap) for k, f in enumerate(notes)])
@shot("shard")
def _(): return room(chord([587.3, 880, 1174.7, 1760], 1.1, 4.5, 0.07), 1.0, 0.45)
@shot("gem")
def _(): return room(chord([293.7, 440, 587.3, 740, 880, 1174.7], 1.8, 2.6, 0.1), 1.6, 0.5)
@shot("found")
def _(): return room(add(chord([146.8, 220, 293.7, 440, 587.3, 659.3, 880], 2.6, 1.7, 0.16), gain(env(low(noise(2.6), 500), swell(2.6, 0.3)), 0.12)), 2.0, 0.5)
@shot("rest")     # the fire takes
def _(): return room(add(env(band(noise(0.9), lambda t: 350 + 700 * math.exp(-((t - 0.15) / 0.12) ** 2), 0.8), swell(0.9, 0.2)), gain(grains(0.9, 45, 1500, 5000), 0.4), gain(chord([220, 330, 440], 1.2, 3.5, 0.09), 0.5)), 0.9, 0.35)
@shot("lit")      # a line in the stone lights up
def _(): return room(ring(0.8, [(440, 6, 0.3), (660, 7, 0.25), (1100, 10, 0.1)]), 0.8, 0.5)

# --- Creatures ---
@shot("caw", 4)
def _():
    p = u(0.85, 1.12); s = 0.3
    return env(growl(s, lambda t: p * (560 - 500 * t + 90 * math.sin(math.pi * min(t / 0.12, 1))), 0.35, lambda t: p * (1500 - 1200 * t), 2.2, 0.3), swell(s, 0.2))
@shot("dive", 3)
def _():
    p = u(0.9, 1.1); s = 0.55
    return env(growl(s, lambda t: p * (720 + 420 * t), 0.4, lambda t: p * (1700 + 1500 * t), 2.6, 0.45), lambda t: min(t * 14, 1) * min((s - t) * 5, 1))
@shot("bonk", 3)
def _(): return add(env(low(noise(0.16), 1000), fall(45)), ring(0.16, [(u(180, 230), 35, 0.6), (u(500, 600), 55, 0.2)]))
@shot("flutter", 3)
def _(): return env(band(noise(0.5), 900, 0.8), lambda t: max(math.sin(TAU * (13 - 6 * t) * t), 0) ** 2 * (1 - t / 0.5))
@shot("buzz", 3)
def _():
    p = u(0.85, 1.15); s = 0.5
    return env(low(growl(s, lambda t: p * (118 + 26 * math.sin(t * 9)), 0.15, 900 * p, 1.5, 0.12), 3500), swell(s, 0.35))
@shot("hop", 3)
def _(): return env(tone(0.09, lambda t: u(0.98, 1.02) * (1500 + 5000 * t), [1, 0.2]), swell(0.09, 0.3))
@shot("asleep", 4)   # something big under the sand, breathing, with a tick of legs
def _():
    s = 1.7
    return add(env(low(noise(s), lambda t: 170 + 260 * math.sin(math.pi * t / s)), swell(s, 0.45)), gain(grains(s, lambda t: 5 + 26 * math.exp(-((t - 1.0) / 0.13) ** 2), 1300, 2800, (300, 700)), 0.10))
@shot("hiss", 3)
def _():
    s = 0.9
    ticks = grains(s, lambda t: 60 + 120 * t, 1600, 4200, (400, 1200))
    return env(add(band(noise(s), lambda t: 2600 + 1500 * t, 1.1), gain(ticks, 0.9)), lambda t: min(t * 7, 1) * min((s - t) * 5, 1))
@shot("erupt", 3)
def _(): return room(add(env(low(noise(0.9), lambda t: 1100 * math.exp(-t * 6) + 150), fall(6, 0.01)), gain(env(dry(0.9, 900, 7500), lambda t: min(t / 0.03, 1) * math.exp(-t * 4.5)), 0.9)), 0.4, 0.2)
@shot("squeal", 3)
def _():
    p = u(0.9, 1.15); s = 0.45
    return env(growl(s, lambda t: p * (900 * math.exp(-t * 3) + 260), 0.6, lambda t: p * (2600 * math.exp(-t * 2) + 400), 3, 0.35), lambda t: min(t * 40, 1) * math.exp(-t * 5))
@shot("whisper")    # the face goes back into the dark
def _():
    s = 1.3; say = low(noise(s), 7)
    x = add(band(noise(s), lambda t: 1500 + 700 * math.sin(t * 13), 2.5), gain(band(noise(s), 3400, 3), 0.5))
    return room(env([v * min(abs(w) * 22, 1.3) for v, w in zip(x, say)], swell(s, 0.35)), 1.2, 0.6)

# --- The Sand Mother ---
@shot("scream", 2)
def _():
    s = 1.9; f = lambda t: 150 + 330 * math.sin(math.pi * min(t / 1.5, 1)) ** 0.7
    x = add(growl(s, f, 0.5, lambda t: 900 + 1700 * math.sin(math.pi * min(t / 1.6, 1)), 2.2, 0.5), gain(growl(s, lambda t: f(t) * 1.51, 0.6, 2300, 3, 0.2), 0.6), gain(growl(s, 58, 0.5, 260, 1.5, 0.2), 0.8))
    return room(drive(env(x, lambda t: min(t * 6, 1) * min((s - t) * 2.2, 1)), 2.2), 1.3, 0.4)
@shot("roar", 3)
def _():
    p = u(0.88, 1.1); s = 0.75
    return room(drive(env(add(growl(s, lambda t: p * (210 - 120 * t), 0.5, lambda t: p * (1500 - 900 * t), 2, 0.45), gain(growl(s, 55 * p, 0.5, 240, 1.5, 0.2), 0.8)), lambda t: min(t * 18, 1) * min((s - t) * 3, 1)), 2), 0.7, 0.3)
@shot("wounded", 2)
def _():
    s = 1.1
    return room(drive(env(add(growl(s, lambda t: 620 * math.exp(-t * 1.6) + 40 * math.sin(t * 60), 0.7, lambda t: 2400 * math.exp(-t * 1.2), 2.6, 0.4), gain(grains(s, lambda t: 160 * math.exp(-t * 3), 500, 2500, (100, 400)), 0.8)), lambda t: min(t * 40, 1) * math.exp(-t * 2)), 1.8), 0.9, 0.35)
@shot("last_breath")
def _():
    s = 3.2
    return room(env(add(growl(s, lambda t: 330 * math.exp(-t * 0.6) + 30 * math.sin(t * 33) * math.exp(-t), 0.7, lambda t: 1900 * math.exp(-t * 0.7) + 150, 2, 0.5), gain(low(grains(s, lambda t: 30 + 90 * math.exp(-((t - 2.2) / 0.5) ** 2), 300, 2500, (80, 400)), 3000), 0.8)), lambda t: min(t * 12, 1) * min((s - t) * 0.7, 1)), 1.6, 0.4)
@shot("slam", 2)
def _(): return drive(room(add(boom(0.9, 36, 1300), gain(env(dry(0.9, 800, 6500), fall(5, 0.02)), 0.6)), 0.7, 0.25), 1.6)
@shot("spit", 3)
def _(): return add(env(band(noise(0.35), lambda t: 700 + 1500 * math.exp(-t * 12), 1.2), fall(12, 0.01)), env(tone(0.35, lambda t: 150 + 260 * math.exp(-t * 14), [1, 0.5, 0.2]), fall(13)), gain(bubbles(0.35, 40, 300, 700), 0.4))
@shot("creak", 3)
def _(): return add(gain(grains(0.6, lambda t: 30 + 130 * t, 250, 1400, (80, 260)), 1.0), gain(grains(0.6, 250, 2000, 6000), 0.2))

# --- Places ---
@shot("drip", 5)
def _(): f = u(700, 1500); return room(env(tone(0.09, lambda t: f * (1 + 6 * t), [1, 0.15]), swell(0.09, 0.15)), 0.9, 0.7)
@shot("settle", 4)   # far off, some of it gives way
def _(): return room(low(add(gain(grains(1.4, lambda t: 260 * math.exp(-((t - 0.4) / 0.3) ** 2), 500, 2600), 0.7), gain(late(ring(0.4, [(u(90, 130), 14, 0.5)]), u(0.2, 0.5)), 0.5)), 1700), 1.4, 0.7)

# --- Menus ---
@shot("open_map")
def _(): return add(env(band(noise(0.22), lambda t: 1300 + 5000 * t, 1.0), swell(0.22, 0.4)), gain(grains(0.22, 260, 2500, 6000), 0.3))
@shot("close_map")
def _(): return add(env(band(noise(0.18), lambda t: 2600 - 9000 * t, 1.0), swell(0.18, 0.3)), gain(grains(0.18, 220, 2000, 5000), 0.25))
@shot("move", 2)
def _(): return ring(0.06, [(u(620, 660), 80, 0.4), (1300, 110, 0.15)])
@shot("pick")
def _(): return ring(0.22, [(440, 22, 0.4), (660, 25, 0.3)])

# --- The opening and the ending ---
@shot("hush")
def _(): return room(env(add(tone(2.4, 36.7, [1, 0.6, 0.3]), gain(low(noise(2.4), 140), 0.8)), lambda t: min(t * 30, 1) * math.exp(-t * 1.7)), 1.5, 0.4)
@shot("wake")
def _(): return room(env(add(*[gain(tone(3.0, lambda t, f=f: f * (1 + 0.03 * t), [1, 0.4, 0.2]), 0.3) for f in (36.7, 55, 73.4, 77.8)], gain(low(noise(3.0), lambda t: 90 + 160 * t), 0.7)), swell(3.0, 0.7)), 1.6, 0.45)
@shot("title")
def _(): return room(add(chord([146.8, 220, 293.7, 349.2, 440, 659.3], 4.0, 1.0, 0.22), gain(env(add(tone(4.0, 73.4, [1, 0.4, 0.2]), tone(4.0, 110.2, [0.6, 0.2])), swell(4.0, 0.35)), 0.25)), 2.4, 0.5)

# --- Loops ---
def whole(f, s): return round(f * s) / s   # a pitch that fits the loop exactly
@goes_round("suck")
def _():
    s = 4.0
    a = [v * (0.9 + 0.1 * math.sin(TAU * 3 * n / SR)) for n, v in enumerate(band(noise(s + .5), lambda t: 620 + 90 * math.sin(TAU * 0.5 * t), 0.9))]
    return loop(add(a, gain(tone(s + .5, 55, [1, 0.6, 0.3]), 0.12), gain(tone(s + .5, 82.8, [1, 0.4]), 0.09)))
@goes_round("grains_in")
def _(): return loop(dry(4.5, 2200, 9500, 0.5))
@goes_round("whirl")
def _():
    s = 3.5
    return loop([v * (0.55 + 0.45 * math.sin(TAU * 8 * n / SR)) for n, v in enumerate(add(band(noise(s), 900, 1.8), gain(dry(s), 0.4), gain(tone(s, 110, [1, 0.5, 0.2]), 0.12)))])
@goes_round("sand")
def _(): return loop(add(dry(4.5, 1300, 8500, 0.35), gain(band(noise(4.5), 650, 0.6), 0.16)))
@goes_round("water")
def _(): return loop(add(gain(band(noise(4.5), 900, 0.6), 0.45), gain(bubbles(4.5, 75, 350, 1500), 0.55), gain(low(noise(4.5), 300), 0.3)))
@goes_round("mud")
def _(): return loop(low(add(gain(bubbles(4.0, 45, 160, 520), 0.8), gain(band(noise(4.0), 420, 0.8), 0.5)), 1400))
@goes_round("fire")
def _():
    s = 5.0; lick = low(noise(s), 6)
    return loop(add([v * (0.5 + min(abs(w) * 16, 1.2)) for v, w in zip(low(noise(s), 420), lick)], gain(grains(s, 16, 900, 4200, (300, 1500)), 0.7), gain(high(noise(s), 3500), 0.03)))
@goes_round("lava")
def _(): return loop(add(gain(bubbles(5.0, 9, 60, 190), 1.0), gain(low(noise(5.0), 130), 0.9)))
@goes_round("steam")
def _(): return loop(add(band(noise(3.0), 3800, 0.6), gain(band(noise(3.0), 1500, 0.8), 0.3)))
@goes_round("magic")
def _():
    s = 5.0; o = 1.0
    parts = [gain(env(tone(s + o, f), lambda t, r=whole(u(0.3, 1.4), s), p=u(0, 6): 0.55 + 0.45 * math.sin(TAU * r * t + p)), a) for f, a in ((587.3, .3), (589.1, .25), (880, .22), (1174.7, .13), (1318.5, .1), (1760, .06))]
    return loop(add(*parts, gain(band(noise(s + o), 5000, 1), 0.10)), o)
@goes_round("hum")      # a portal left on a wall
def _():
    s = 5.0; o = 1.0
    return loop(add(tone(s + o, 110, [1, 0.35, 0.12]), gain(tone(s + o, 110.6, [1, 0.3]), 0.8), gain(tone(s + o, 165.2), 0.3), gain(band(noise(s + o), 700, 1.5), 0.15)), o)
@goes_round("burrow")   # it's moving under there
def _():
    s = 4.0; wob = low(noise(s), 9)
    return loop([v * (0.4 + min(abs(w) * 14, 1.2)) for v, w in zip(add(low(noise(s), 300), gain(dry(s, 600, 4500, 0.6), 0.45), gain(grains(s, 55, 1500, 3200, (400, 900)), 0.35)), wob)])
@goes_round("legs")
def _():
    s = 3.5; out = blank(s); t = 0.0
    while t < s - 0.1:   # ripples of feet
        for k in range(random.randint(5, 9)):
            t += u(0.016, 0.03)
            if t < s - 0.05:
                for n, v in enumerate(ring(0.03, [(u(1500, 3000), 220, u(0.3, 1)), (u(400, 700), 200, 0.4)])): out[int(t * SR) + n] += v
        t += u(0.03, 0.1)
    return loop(out, 0.3)
@goes_round("wind")
def _():
    s = 9.0; g = lambda t: 0.5 + 0.28 * math.sin(TAU * t / 8 + 1) + 0.22 * math.sin(TAU * t / 4)
    return loop(add([v * g(n / SR) for n, v in enumerate(band(noise(s), lambda t: 260 + 330 * g(t), 1.1))], gain([v * g(n / SR) ** 3 for n, v in enumerate(high(noise(s), 3500))], 0.05)), 1.0)
@goes_round("deep")     # big empty rooms
def _():
    s = 9.0
    return loop(add(low(noise(s), 110), gain(band(noise(s), lambda t: 230 + 50 * math.sin(TAU * t / 8), 5), 0.35), gain(tone(s, 48.99, [1, 0.35]), 0.05), gain(tone(s, 73.6), 0.03)), 1.0)
@goes_round("roots")    # the Undergrowth: damp, and full of small things
def _():
    s = 9.0; out = add(low(noise(s), 140), gain(band(noise(s), 420, 0.8), 0.12)); t = 0.5
    while t < s - 1.5:
        f = u(2300, 3600); many = random.randint(3, 8); a = u(0.01, 0.035)
        for k in range(many): out = add(out, late(gain(env(tone(0.03, f), swell(0.03)), a), t + k * 0.055))
        t += u(0.5, 1.6)
    return loop(out, 1.0)

# --- Writing them down, all equally loud (the game decides how loud each one plays) ---
def loudness(x):
    x = high(x, 250)   # ears, and small speakers, don't hear much down there
    m = T(0.08); best = 0.0
    for a in range(0, max(len(x) - m, 1), m // 2):
        part = x[a:a + m]; best = max(best, sum(v * v for v in part) / len(part))
    return math.sqrt(best)

def save(job):
    name, k = job
    random.seed(name + str(k))
    f, many = (R.get(name) or L.get(name))
    x = f(); round_ = name in L
    mean = sum(x) / len(x); x = [v - mean for v in x]
    g = min(0.16 / max(loudness(x), 1e-6), 0.92 / max(max(abs(v) for v in x), 1e-6))
    x = gain(x, g)
    if not round_:
        end = len(x)
        while end > 200 and abs(x[end - 1]) < 0.0008: end -= 1
        x = x[:end]; m = min(T(0.02), len(x) // 4)
        for n in range(m): x[-1 - n] *= n / m
    with wave.open(os.path.join(HERE, name + ("" if many == 1 else str(k + 1)) + ".wav"), "wb") as out:
        out.setnchannels(1); out.setsampwidth(2); out.setframerate(SR)
        out.writeframes(struct.pack("<%dh" % len(x), *(int(max(min(v, 1), -1) * 32767) for v in x)))
    return name, k, len(x) / SR, max(abs(v) for v in x), loudness(x)

if __name__ == "__main__":
    want = sys.argv[1:] or list(R) + list(L)
    jobs = [(n, k) for n in want for k in range((R.get(n) or L.get(n))[1])]
    with Pool(max((os.cpu_count() or 2) - 2, 1)) as pool:
        for name, k, s, peak, loud in pool.imap(save, jobs):
            print("%-12s %d  %.2fs  peak %.2f  loud %.3f" % (name, k + 1, s, peak, loud))
