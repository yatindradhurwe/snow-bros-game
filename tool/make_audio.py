"""Synthesises Frostfall's sound effects and music loops (original, chip-style) into assets/audio."""
import math, random, struct, wave, sys, os
SR = 22050
OUT = sys.argv[1] if len(sys.argv) > 1 else 'assets/audio'
random.seed(7)

def osc(kind, ph):
    ph %= 1.0
    if kind == 'sq': return 1.0 if ph < 0.5 else -1.0
    if kind == 'tri': return 4 * abs(ph - 0.5) - 1
    if kind == 'saw': return 2 * ph - 1
    return math.sin(ph * 2 * math.pi)

def tone(dur, f0, f1=None, kind='sq', vol=0.5, attack=0.005, decay=None):
    n = int(dur * SR); f1 = f0 if f1 is None else f1; out = []; ph = 0
    for i in range(n):
        t = i / n; f = f0 * (f1 / f0) ** t; ph += f / SR
        env = min(1, i / (attack * SR + 1)) * ((1 - t) ** (decay or 1.5))
        out.append(osc(kind, ph) * env * vol)
    return out

def noise(dur, vol=0.5, lp=0.3, decay=2.0):
    n = int(dur * SR); out = []; y = 0
    for i in range(n):
        y += lp * (random.uniform(-1, 1) - y)
        out.append(y * vol * (1 - i / n) ** decay * 3)
    return out

def mix(*parts):
    n = max(len(p) for p in parts); o = [0.0] * n
    for p in parts:
        for i, v in enumerate(p): o[i] += v
    return o

def cat(*parts):
    o = []
    for p in parts: o += p
    return o

def save(name, s):
    with wave.open(os.path.join(OUT, name + '.wav'), 'w') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(b''.join(struct.pack('<h', int(max(-1, min(1, v)) * 30000)) for v in s))

def mf(m): return 440 * 2 ** ((m - 69) / 12)

save('jump', tone(0.16, 300, 720, 'sq', 0.25))
save('shoot', mix(noise(0.12, 0.35, 0.5), tone(0.08, 900, 500, 'tri', 0.2)))
save('hit', tone(0.07, 700, 420, 'sq', 0.25))
save('freeze', cat(tone(0.06, 1200, 1300, 'tri', 0.3), tone(0.06, 1500, 1600, 'tri', 0.3), tone(0.12, 1900, 2000, 'tri', 0.3)))
save('kick', mix(tone(0.12, 160, 60, 'sine', 0.7), noise(0.06, 0.4, 0.6)))
save('bump', tone(0.08, 140, 90, 'sq', 0.3))
save('kill', cat(*[tone(0.05, mf(m), None, 'sq', 0.25) for m in (72, 76, 79, 84)]))
save('shatter', mix(noise(0.35, 0.6, 0.7, 1.5), tone(0.2, 1800, 600, 'tri', 0.15)))
save('item', cat(tone(0.06, mf(84), None, 'sq', 0.22), tone(0.12, mf(91), None, 'sq', 0.22)))
save('power', cat(*[tone(0.06, mf(m), None, 'tri', 0.35) for m in (67, 71, 74, 79, 83, 86)]))
save('die', cat(tone(0.25, 700, 200, 'sq', 0.3), tone(0.4, 300, 60, 'sq', 0.3)))
save('stomp', mix(tone(0.35, 90, 35, 'sine', 0.9), noise(0.3, 0.5, 0.15)))
save('clear', cat(*[tone(0.1, mf(m), None, 'sq', 0.25, decay=0.6) for m in (72, 76, 79, 84, 79, 84)], tone(0.4, mf(88), None, 'sq', 0.25)))
save('start', cat(*[tone(0.09, mf(m), None, 'tri', 0.35, decay=0.5) for m in (60, 64, 67, 72)]))
save('life', cat(*[tone(0.07, mf(m), None, 'sq', 0.25) for m in (76, 79, 88, 84, 86, 91)]))
save('warn', cat(tone(0.12, 880, None, 'sq', 0.25), tone(0.12, 660, None, 'sq', 0.25), tone(0.12, 880, None, 'sq', 0.25)))
save('fire', mix(noise(0.25, 0.4, 0.2), tone(0.2, 220, 120, 'saw', 0.15)))
save('break', mix(noise(0.2, 0.5, 0.6), tone(0.15, 400, 800, 'sq', 0.15)))
save('bosshit', mix(tone(0.25, 200, 50, 'sq', 0.4), noise(0.2, 0.5, 0.4)))
save('bossdie', mix(noise(1.2, 0.6, 0.2, 1.2), tone(1.2, 300, 40, 'saw', 0.3)))
save('over', cat(*[tone(0.25, mf(m), None, 'tri', 0.35, decay=0.4) for m in (67, 63, 60, 55)]))

def song(name, chords, bpm, lead_kind='tri', bass_kind='sq', bars=8, swing=0.0, drum=True):
    spb = 60 / bpm / 2  # eighth note
    steps = bars * 8
    n = int(steps * spb * SR); buf = [0.0] * n
    rnd = random.Random(len(name))
    def add(start, samples):
        s = int(start * SR)
        for i, v in enumerate(samples):
            if s + i < n: buf[s + i] += v
    arp = [0, 1, 2, 1, 0, 2, 1, 2]
    melody = []
    for b in range(bars):
        ch = chords[b % len(chords)]
        for k in range(8):
            if k % 2 == 0 and rnd.random() < 0.7: melody.append(ch[rnd.randrange(3)] + 12 + rnd.choice((0, 0, 2, -1)))
            else: melody.append(None)
    for st in range(steps):
        b, k = st // 8, st % 8
        ch = chords[b % len(chords)]; t0 = st * spb
        add(t0, tone(spb * 0.95, mf(ch[arp[k]] + 12), None, lead_kind, 0.08, decay=0.8))
        if k % 2 == 0: add(t0, tone(spb * 1.8, mf(ch[0] - 12), None, bass_kind, 0.07, decay=0.6))
        if melody[st] is not None and b >= 2: add(t0, tone(spb * 1.9, mf(melody[st]), None, 'sq', 0.06, decay=0.7))
        if drum:
            if k in (0, 4): add(t0, tone(0.09, 140, 50, 'sine', 0.35))
            if k in (2, 6): add(t0, noise(0.07, 0.18, 0.7))
    # crossfade the tail into the head so the loop is seamless
    save('music_' + name, buf)

song('w0', [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]], 128)
song('w1', [[57, 60, 64], [53, 57, 60], [55, 59, 62], [52, 56, 59]], 112, lead_kind='sine')
song('w2', [[52, 55, 59], [48, 52, 55], [50, 54, 57], [47, 51, 54]], 140, lead_kind='saw')
song('boss', [[45, 48, 52], [46, 49, 53], [45, 48, 52], [44, 47, 51]], 156, lead_kind='saw', bass_kind='saw')
print('ok')
