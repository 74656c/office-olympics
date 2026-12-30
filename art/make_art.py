#!/usr/bin/env python3
"""Draws every image in the game. Run from anywhere:  python3 art/make_art.py
Needs Pillow. Edit a shape, run it again, rebuild. Or ignore this file and
paint over the PNGs in source/images; just keep the names and sizes."""
import math, os
from PIL import Image, ImageDraw, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, '..', 'source')
K, W, T = (0, 0, 0, 255), (255, 255, 255, 255), (0, 0, 0, 0)
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]


class Art:
    """A transparent canvas with chunky outlined shapes. s scales everything."""
    def __init__(self, w, h, bg=T, s=1.0, ox=0, oy=0, img=None):
        self.im = img or Image.new('RGBA', (w, h), bg)
        self.d = ImageDraw.Draw(self.im)
        self.s, self.ox, self.oy = s, ox, oy

    def at(self, ox, oy, s=1.0):
        return Art(0, 0, s=s, ox=ox, oy=oy, img=self.im)

    def p(self, pts):
        return [(round(self.ox + x * self.s), round(self.oy + y * self.s)) for x, y in pts]

    def b(self, box):
        (a, b), (c, d) = self.p([(box[0], box[1]), (box[2], box[3])])
        return [a, b, c, d]

    def lw(self, w):
        return max(1, round(w * self.s))

    def shade(self, level, fn):
        """Dither whatever fn draws. level 0..16 = how many of 16 pixels are black."""
        m = Image.new('L', self.im.size, 0)
        fn(ImageDraw.Draw(m))
        mp, ip = m.load(), self.im.load()
        x0, y0, x1, y1 = m.getbbox() or (0, 0, 0, 0)
        for y in range(y0, y1):
            for x in range(x0, x1):
                if mp[x, y]:
                    ip[x, y] = K if BAYER[y % 4][x % 4] < level else W

    def rect(self, box, fill=W, o=3, r=0, shade=None):
        b, r = self.b(box), self.lw(r) if r else 0
        self.d.rounded_rectangle(b, r, fill=fill)
        if shade is not None:
            self.shade(shade, lambda d: d.rounded_rectangle(b, r, fill=255))
        if o:
            self.d.rounded_rectangle(b, r, outline=K, width=self.lw(o))

    def oval(self, box, fill=W, o=3, shade=None):
        b = self.b(box)
        self.d.ellipse(b, fill=fill)
        if shade is not None:
            self.shade(shade, lambda d: d.ellipse(b, fill=255))
        if o:
            self.d.ellipse(b, outline=K, width=self.lw(o))

    def dot(self, x, y, r, fill=K, o=0):
        self.oval((x - r, y - r, x + r, y + r), fill, o)

    def line(self, pts, w=3, fill=K):
        q, w = self.p(pts), self.lw(w)
        self.d.line(q, fill=fill, width=w, joint='curve')
        if w > 3:
            for x, y in q:
                r = w / 2 - .5
                self.d.ellipse([x - r, y - r, x + r, y + r], fill=fill)

    def poly(self, pts, fill=W, o=3, shade=None):
        q = self.p(pts)
        self.d.polygon(q, fill=fill)
        if shade is not None:
            self.shade(shade, lambda d: d.polygon(q, fill=255))
        if o:
            self.d.line(q + [q[0], q[1]], fill=K, width=self.lw(o), joint='curve')

    def arc(self, box, a, b, w=3, fill=K):
        self.d.arc(self.b(box), a, b, fill=fill, width=self.lw(w))

    def limb(self, pts, w=14, fill=W, shade=None):
        self.line(pts, w)
        self.line(pts, w - 6, fill)

    def save(self, name, folder='images'):
        path = os.path.join(SRC, folder, name + '.png')
        a = self.im.getchannel('A')
        if a.getextrema()[0] == 255:
            self.im.convert('L').convert('1', dither=0).save(path)
        else:
            self.im.save(path)


def sheet(frames, name):
    w, h = frames[0].im.size
    out = Image.new('RGBA', (w * len(frames), h), T)
    for i, f in enumerate(frames):
        out.paste(f.im, (i * w, 0))
    out.save(os.path.join(SRC, 'images', f'{name}-table-{w}-{h}.png'))


# ------------------------------------------------------------------ our hero
def hero(a, pose, legs=False, with_arms=True):
    """Front view, drawn in a 110 x 140 box (waist up) or 110 x 200 (legs)."""
    cx = 55
    if legs:
        for sx in (-1, 1):
            a.line([(cx + 13 * sx, 134), (cx + 15 * sx, 180)], 20)
            a.oval((cx + 15 * sx - 15 + 4 * sx, 176, cx + 15 * sx + 15 + 4 * sx, 192), K, 0)
    arms = {
        'idle':  [[(27, 88), (16, 112), (22, 134)], [(83, 88), (94, 112), (88, 134)]],
        'tense': [[(27, 88), (12, 104), (34, 72)], [(83, 88), (98, 104), (76, 72)]],
        'cheer': [[(27, 90), (10, 66), (12, 30)], [(83, 90), (100, 66), (98, 30)]],
        'shock': [[(27, 90), (8, 86), (20, 54)], [(83, 90), (102, 86), (90, 54)]],
        'torch': [[(27, 90), (14, 112), (32, 124)], [(83, 90), (100, 70), (100, 38)]],
    }[pose]
    behind = pose in ('idle', 'cheer', 'torch')
    def draw_arms():
        for pts in arms:
            a.limb(pts, 16)
            a.dot(*pts[-1], 8, W, 3)
    if behind and with_arms:
        draw_arms()
    # shirt, collar, tie
    a.poly([(38, 74), (72, 74), (88, 88), (84, 140), (26, 140), (22, 88)])
    a.poly([(50, 78), (60, 78), (64, 116), (55, 126), (46, 116)], K, 0)
    for y in (90, 100, 110):
        a.line([(49, y + 4), (61, y - 2)], 2, W)
    a.poly([(38, 73), (55, 88), (72, 73), (55, 76)], W, 2)
    a.rect((66, 98, 78, 112), W, 2)                       # pocket
    a.line([(70, 92), (70, 102)], 2); a.line([(74, 90), (74, 102)], 2)
    # head
    a.dot(29, 46, 6, W, 3); a.dot(81, 46, 6, W, 3)
    a.rect((30, 16, 80, 76), W, 3, r=20)
    a.poly([(29, 38), (30, 18), (44, 7), (64, 6), (80, 17), (81, 38), (74, 28), (56, 24), (38, 28)], K, 0)
    a.line([(52, 10), (46, 0)], 3); a.line([(58, 9), (62, 1)], 3)
    # glasses
    wide = pose == 'shock'
    for x in (43, 67):
        a.dot(x, 44, 10 if wide else 9, W, 3)
        a.dot(x + (0 if pose != 'idle' else -2), 44 if pose != 'cheer' else 43, 2 if wide else 3)
    a.line([(52, 44), (58, 44)], 3)
    # face
    if pose == 'idle':
        a.line([(48, 63), (62, 63)], 3)
    elif pose == 'tense':
        a.rect((44, 59, 66, 67), W, 2)
        for x in (50, 55, 60):
            a.line([(x, 59), (x, 67)], 1)
        a.poly([(87, 24), (92, 34), (86, 38), (82, 34)], W, 2)
    elif pose == 'shock':
        a.oval((47, 57, 63, 73), K, 0)
    else:
        a.d.pieslice(a.b((42, 50, 68, 72)), 0, 180, fill=K)
        a.line([(48, 63), (62, 63)], 2, W)
    if not behind and with_arms:
        draw_arms()


# --------------------------------------------------------- side view thrower
def thrower(pose):
    a = Art(70, 84)
    a.line([(33, 54), (24, 76)], 9); a.line([(35, 54), (46, 76)], 9)
    a.line([(22, 78), (31, 78)], 6); a.line([(44, 78), (54, 78)], 6)
    arm = {'windup': [(32, 38), (18, 42), (9, 31)], 'throw': [(35, 38), (50, 34), (62, 30)],
           'watch': [(35, 38), (45, 46), (50, 24)]}[pose]
    if pose == 'windup':
        a.limb([(37, 38), (50, 32), (60, 26)], 9)
    a.poly([(28, 32), (42, 32), (44, 56), (26, 56)], W, 2)
    a.poly([(39, 34), (43, 36), (46, 50), (41, 50)], K, 0)
    a.rect((24, 6, 47, 32), W, 2, r=9)
    a.poly([(23, 20), (24, 8), (34, 2), (46, 6), (47, 13), (33, 13), (30, 22)], K, 0)
    a.dot(42, 19, 5, W, 2); a.dot(43, 19, 1.5)
    a.line([(37, 19), (30, 18)], 2)
    a.line([(41, 27), (46, 27)], 2)
    a.limb(arm, 9); a.dot(*arm[-1], 4, W, 2)
    return a


def halo(a):
    """White edge around a sprite, to pop it off a busy wall."""
    out = Image.new('RGBA', a.im.size, T)
    out.paste(W, (0, 0), a.im.getchannel('A').filter(ImageFilter.MaxFilter(5)))
    out.alpha_composite(a.im)
    a.im = out
    return a


# --------------------------------------------------------------- paper plane
def plane(deg):
    a = Art(48, 48)
    t = math.radians(-deg)
    def r(pts):
        return [(24 + x * math.cos(t) - y * math.sin(t), 24 + x * math.sin(t) + y * math.cos(t)) for x, y in pts]
    a.poly(r([(20, -2), (-18, -11), (-13, -1)]), W, 2)            # far wing
    a.poly(r([(20, -2), (-13, -1), (-11, 9), (-4, 5)]), W, 2, 8)  # keel
    a.poly(r([(20, -2), (-20, 0), (-13, -5)]), W, 2)              # near wing
    return halo(a)


# --------------------------------------------------------------- backgrounds
def breakroom():
    a = Art(400, 240, W)
    for y in range(8, 196, 24):                           # tiles
        for x in range(-24 + (y // 24 % 2) * 24, 400, 48):
            a.rect((x, y, x + 48, y + 24), W, 1)
    a.shade(1, lambda d: d.rectangle((0, 0, 400, 30), fill=255))
    # notice
    a.rect((284, 10, 384, 62), W, 3)
    a.dot(334, 15, 3)
    # microwave
    a.rect((10, 38, 264, 196), W, 4, r=10)
    a.shade(4, lambda d: d.rectangle((18, 182, 256, 190), fill=255))
    a.rect((22, 52, 166, 178), K, 0, r=8)
    a.rect((32, 62, 156, 168), W, 0, r=6, shade=11)
    a.rect((172, 52, 178, 178), W, 3, r=3)                # handle
    a.rect((186, 52, 254, 88), K, 0, r=4)                 # display, drawn by code
    for r in range(4):
        for c in range(3):
            x, y = 188 + c * 23, 96 + r * 17
            a.rect((x, y, x + 18, y + 12), W, 2, r=3)
    a.rect((188, 165, 252, 180), K, 0, r=4)
    # counter
    a.rect((-4, 196, 404, 208), W, 3)
    a.rect((-4, 208, 404, 244), W, 0, shade=5)
    a.line([(0, 208), (400, 208)], 2)
    for x in (100, 200, 300):
        a.line([(x, 210), (x, 240)], 2)
    a.save('breakroom')


def burrito(i, n=8):
    a = Art(110, 54)
    t = math.pi * i / n
    c, s = math.cos(t), math.sin(t)
    a.oval((3, 24, 107, 52), W, 3); a.oval((18, 29, 92, 47), W, 1)
    x, y = 26 * c, 6 * s
    A, B = (55 - x, 28 - y), (55 + x, 28 + y)
    a.line([A, B], 30); a.line([A, B], 24, W)
    for f in (-.55, 0, .55):                              # grill marks
        px, py = 55 + x * f, 28 + y * f
        a.line([(px - 4 * c - 1, py - 8), (px + 4 * c + 1, py + 7)], 3)
    return a


def office():
    a = Art(400, 240, W)                                  # far wall, tiles sideways
    a.shade(3, lambda d: d.rectangle((0, 0, 400, 17), fill=255))
    a.line([(0, 18), (400, 18)], 2)
    for x in (40, 240):
        a.rect((x, 12, x + 110, 22), W, 2, r=2)
    for x in (24, 224):                                   # windows with a skyline
        a.rect((x, 44, x + 150, 126), W, 2)
        for k, h in enumerate((30, 48, 22, 56, 38, 26)):
            bx = x + 6 + k * 23
            a.shade(2, lambda d: d.rectangle((bx, 124 - h, bx + 22, 124), fill=255))
        a.line([(x + 75, 44), (x + 75, 126)], 2)
        a.line([(x - 5, 128), (x + 155, 128)], 3)
    a.save('office-far')
    b = Art(480, 96)                                      # cubicles, tiles sideways
    for i, x in enumerate((0, 120, 240, 360)):
        b.rect((x, 26, x + 122, 100), W, 2, shade=2)
        b.rect((x, 22, x + 122, 28), W, 2)
        if i == 0:      # monitor over the wall
            b.rect((x + 34, 0, x + 80, 24), W, 2, r=3); b.rect((x + 39, 4, x + 75, 19), K, 0)
        elif i == 1:    # sleepy coworker
            b.d.pieslice(b.b((x + 40, 2, x + 76, 42)), 180, 360, fill=K)
        elif i == 2:    # plant
            for q in (-16, -8, 0, 8, 16):
                b.line([(x + 60, 24), (x + 60 + q, 4 + abs(q) / 2)], 4)
            b.rect((x + 50, 14, x + 70, 24), W, 2)
        else:           # sticky notes
            for q in (24, 50, 76):
                b.rect((x + q, 44, x + q + 16, 60), W, 2)
                b.line([(x + q + 4, 50), (x + q + 12, 50)], 1)
        b.line([(x, 24), (x, 96)], 3)
    b.save('cubicles')
    v = Art(44, 14)
    v.rect((0, 2, 43, 13), W, 2, r=2)
    for x in range(6, 40, 6):
        v.line([(x, 5), (x, 10)], 2)
    v.save('vent')


def rays(a, cx, cy, level, n=20):
    for i in range(0, n, 2):
        t0, t1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        a.shade(level, lambda d: d.polygon([(cx, cy), (cx + 600 * math.cos(t0), cy + 600 * math.sin(t0)),
                                            (cx + 600 * math.cos(t1), cy + 600 * math.sin(t1))], fill=255))


# ---------------------------------------------------------------------- text
from PIL import ImageFont
def font(name, size):
    return ImageFont.truetype(os.path.join(HERE, 'fonts', name + '.ttf'), size)

def text(a, cx, y, s, name, size, fill=K, stroke=0, sf=W):
    a.d.fontmode = '1'
    f = font(name, size)
    w = a.d.textlength(s, font=f)
    a.d.text((round(cx - w / 2), y), s, font=f, fill=fill, stroke_width=stroke, stroke_fill=sf)

def bitmap_font(out, name, size):
    f = font(name, size)
    chars = [chr(c) for c in range(33, 127)]
    probe = ImageDraw.Draw(Image.new('1', (1, 1))); probe.fontmode = '1'
    asc, desc = f.getmetrics()
    top = min(probe.textbbox((0, 0), c, font=f)[1] for c in 'AQbdlkt0(|')
    bot = max(probe.textbbox((0, 0), c, font=f)[3] for c in 'gjpqy(|')
    cw, ch = max(math.ceil(probe.textlength(c, font=f)) for c in chars) + 1, bot - top
    im = Image.new('RGBA', (cw * 16, ch * 6), T)
    lines = ['tracking=0', f'space {round(f.getlength(" "))}']
    for i, c in enumerate(chars, 1):                      # cell 0 stays blank: it's the space
        cell = Image.new('RGBA', (cw, ch), T)             # own cell, so nothing bleeds
        cd = ImageDraw.Draw(cell); cd.fontmode = '1'
        cd.text((0, -top), c, font=f, fill=K)
        im.paste(cell, (i % 16 * cw, i // 16 * ch))
        lines.append(f'{c} {round(f.getlength(c))}')
    im.save(os.path.join(SRC, 'fonts', f'{out}-table-{cw}-{ch}.png'))
    open(os.path.join(SRC, 'fonts', out + '.fnt'), 'w').write('\n'.join(lines) + '\n')


# -------------------------------------------------------- title and launcher
def torch(a, x, y):
    a.poly([(x - 9, y - 14), (x + 9, y - 14), (x + 5, y + 14), (x - 5, y + 14)], K, 0)
    a.poly([(x, y - 48), (x + 14, y - 26), (x + 8, y - 14), (x - 8, y - 14), (x - 14, y - 28), (x - 6, y - 30)], W, 3)
    a.poly([(x, y - 30), (x + 5, y - 21), (x, y - 16), (x - 5, y - 21)], K, 0)

def title_art(a, tx, ty, size, hx, hy, hs):
    h = a.at(hx, hy, hs)
    torch(h, 100, 26)
    hero(h, 'torch', legs=True)
    text(a, tx, ty, '9 TO 5', 'lilita-one', size, K, 5)
    text(a, tx, ty + round(size * .86), 'GAMES', 'lilita-one', size, K, 5)

def title():
    a = Art(400, 240, W)
    rays(a, 312, 100, 3)
    a.poly([(236, 206), (388, 206), (400, 244), (224, 244)], W, 4)
    text(a, 312, 206, '1', 'lilita-one', 34)
    title_art(a, 118, 2, 72, 250, 28, .94)
    a.save('title')
    c = Art(350, 155, W)
    rays(c, 280, 70, 3)
    title_art(c, 116, 8, 66, 226, 16, .9)
    c.d.rectangle((0, 0, 349, 154), outline=K, width=3)
    c.save('card', 'launcher')
    i = Art(32, 32, W)
    i.dot(16, 16, 15, W, 3); i.line([(16, 16), (16, 7)], 3); i.line([(16, 16), (22, 19)], 3)
    i.save('icon', 'launcher')


def clock():
    a = Art(172, 172)
    a.dot(86, 86, 84, K); a.dot(86, 86, 76, W)
    for i in range(60):
        t = math.radians(i * 6)
        r = 66 if i % 5 == 0 else 70
        a.line([(86 + r * math.sin(t), 86 - r * math.cos(t)), (86 + 73 * math.sin(t), 86 - 73 * math.cos(t))], 3 if i % 5 == 0 else 1)
    for n in range(1, 13):
        t = math.radians(n * 30)
        text(a, 86 + 54 * math.sin(t), 86 - 54 * math.cos(t) - 14, str(n), 'jersey-25', 25)
    a.save('clock')


def medal(n):
    a = Art(80, 110)
    if n < 3:
        a.poly([(16, 0), (34, 0), (48, 40), (34, 48)], W, 3, 10); a.poly([(64, 0), (46, 0), (32, 40), (46, 48)], W, 3, 4)
        a.dot(40, 72, 34, W, 4); a.oval((14, 46, 66, 98), W, 2, (0, 4, 9)[n])
        star = [(40 + r * math.sin(i * math.pi / 5), 73 - r * math.cos(i * math.pi / 5))
                for i, r in enumerate([20, 9] * 5)]
        a.poly(star, W, 3)
    else:           # participation: a sad desk mug
        a.arc((50, 50, 78, 86), 0, 360, 5)
        a.rect((8, 36, 62, 100), W, 4, r=6)
        a.dot(26, 62, 3); a.dot(44, 62, 3); a.arc((24, 74, 46, 92), 200, 340, 3)
    return a


# ----------------------------------------------------------- elevator dash
def shrunk(im, w, h):
    """Crisp black and white from a drawing made several times too big."""
    alpha = im.getchannel('A').resize((w, h), Image.BOX).point(lambda v: 255 if v > 127 else 0)
    flat = Image.new('RGBA', im.size, W); flat.alpha_composite(im)
    ink = flat.convert('L').resize((w, h), Image.BOX).point(lambda v: 255 if v > 150 else 0)
    out = Art(w, h)
    out.im = Image.merge('RGBA', (ink, ink, ink, alpha))
    return out


def runner(pose, z=4, top=0, hat=False, coat=False, umbrella=False):
    """Side view with a briefcase. Drawn big, optionally turned, then shrunk.
    top: extra room above the head."""
    a = Art(90 * z, (90 + top) * z, s=z, ox=10 * z, oy=(6 + top) * z)
    legs = {
        'run1': [[(33, 54), (22, 63), (10, 60)], [(35, 54), (46, 60), (50, 76)]],
        'run2': [[(33, 54), (28, 66), (15, 72)], [(35, 54), (43, 64), (38, 78)]],
        'run3': [[(33, 54), (38, 66), (34, 79)], [(35, 54), (33, 66), (21, 70)]],
        'run4': [[(33, 54), (44, 60), (47, 77)], [(35, 54), (25, 64), (12, 63)]],
        'jump': [[(33, 54), (20, 58), (9, 66)], [(35, 54), (48, 54), (60, 60)]],
        'stand': [[(33, 54), (30, 66), (28, 78)], [(35, 54), (38, 66), (40, 78)]],
    }
    arms = {
        'run1': ([(32, 38), (22, 46), (14, 40)], [(36, 38), (46, 46), (56, 38)]),
        'run2': ([(32, 38), (25, 48), (20, 48)], [(36, 38), (42, 48), (50, 46)]),
        'run3': ([(32, 38), (30, 49), (36, 52)], [(36, 38), (34, 49), (30, 52)]),
        'run4': ([(32, 38), (40, 48), (50, 44)], [(36, 38), (26, 46), (18, 42)]),
        'jump': ([(32, 36), (20, 30), (12, 22)], [(36, 36), (50, 30), (60, 22)]),
        'stand': ([(32, 38), (26, 48), (26, 56)], [(36, 38), (42, 46), (46, 54)]),
    }
    base = {'dive': 'jump', 'trip': 'jump'}.get(pose, pose)
    far, near = arms[base]
    for leg in legs[base]:
        a.line(leg, 8)
        x, y = leg[-1]
        a.line([(x, y + 1), (x + 8, y + 1)], 6)
    hx, hy = far[-1]                                      # briefcase in the far hand
    a.limb(far, 8, K if coat else W)
    a.rect((hx - 11, hy + 2, hx + 11, hy + 17), W, 2, r=2, shade=10); a.arc((hx - 4, hy - 3, hx + 4, hy + 6), 180, 360, 2)
    a.poly([(28, 32), (42, 32), (44, 56), (26, 56)], W, 2)
    if base == 'stand':
        a.poly([(39, 34), (43, 36), (46, 50), (41, 50)], K, 0)
    else:                                                 # tie streams over the shoulder
        a.line([(38, 34), (24, 33), (10, 28)], 5)
    if coat:
        back = 6 if base == 'stand' else 14               # the tails fly out behind
        a.poly([(26, 31), (43, 31), (48, 66), (26 - back, 66)], K, 2); a.line([(40, 36), (42, 64)], 2, W)
        for y in (42, 51, 60):
            a.dot(36, y, 1.6, W)
    a.rect((24, 6, 47, 32), W, 2, r=9)
    a.poly([(23, 20), (24, 8), (34, 2), (46, 6), (47, 13), (33, 13), (30, 22)], K, 0)
    a.dot(42, 19, 5, W, 2); a.dot(43, 19, 1.5)
    a.line([(37, 19), (30, 18)], 2)
    a.oval((40, 25, 46, 30), K, 0) if base == 'jump' else a.line([(41, 27), (46, 27)], 2)
    if hat:
        a.poly([(24, 7), (25, -8), (31, -10), (35, -7), (39, -10), (45, -8), (47, 7)], W, 2.5)
        a.rect((24, 1, 47, 6), K, 0); a.oval((13, 4, 58, 12), W, 2.5)
    if umbrella:
        x, y = near[-1]
        a.line([(x - 3, y - 12), (x + 9, y + 30)], 2.5); a.poly([(x - 2, y + 2), (x + 5, y), (x + 8, y + 25)], K, 2)
        a.arc((x - 13, y - 17, x - 2, y - 7), 180, 360, 3)
    if coat:
        a.line(near, 11, W)
    a.limb(near, 8, K if coat else W); a.dot(*near[-1], 4, W, 2)
    im = a.im
    if pose in ('dive', 'trip'):
        im = im.rotate(-62 if pose == 'dive' else -98, Image.NEAREST, center=(45 * z, 48 * z))
    return halo(shrunk(im, 90, 90 + top))


def person(b, kind):
    """A coworker from the waist up. 0 is friendly, 1 is the boss."""
    b.poly([(-20, 120), (-17, 66), (17, 66), (20, 120)], W, 2, 13 if kind else 0)
    b.poly([(-7, 65), (7, 65), (0, 80)], W, 2)
    if not kind:
        b.dot(0, 28, 8, K)
    b.rect((-14, 32, 14, 66), W, 2, r=9)
    if kind:
        b.poly([(-15, 44), (-14, 32), (0, 26), (14, 31), (15, 44), (9, 38), (-9, 38)], K, 0)
        b.rect((-11, 44, -2, 50), K, 0); b.rect((2, 44, 11, 50), K, 0); b.line([(-11, 45), (11, 45)], 2)
        b.line([(-4, 59), (5, 57)], 2)
    else:
        b.poly([(-15, 48), (-12, 33), (0, 29), (12, 33), (15, 48), (4, 39)], K, 0)
        b.dot(-6, 50, 2); b.dot(6, 50, 2); b.arc((-5, 52, 5, 60), 20, 160, 2)


def lobby():
    a = Art(480, 206, W)                                  # tiles sideways
    a.shade(2, lambda d: d.rectangle((0, 0, 480, 20), fill=255)); a.line([(0, 20), (480, 20)], 2)
    for x in (0, 240):
        a.rect((x + 4, 20, x + 34, 208), W, 2, shade=3)   # pillar
        a.rect((x, 20, x + 38, 32), W, 2); a.rect((x, 190, x + 38, 210), W, 2)
    a.rect((62, 60, 218, 128), W, 2)                      # company sign
    a.rect((60, 154, 220, 210), W, 2, shade=2); a.rect((54, 148, 226, 156), W, 2)
    a.rect((166, 124, 204, 148), W, 2, r=3); a.rect((171, 128, 199, 142), K, 0)
    for q in (-20, -10, 0, 10, 20):                       # plant
        a.line([(312, 176), (312 + q, 128 + abs(q))], 5)
    a.poly([(296, 174), (328, 174), (323, 210), (301, 210)], W, 2, 9)
    a.rect((354, 64, 452, 150), W, 3)                     # motivational poster
    a.poly([(366, 122), (392, 84), (406, 102), (418, 88), (440, 122)], W, 2, 6)
    a.save('lobby')
    f = Art(152, 176)                                     # elevator front; the middle is see-through
    f.rect((0, 0, 152, 180), W, 3)
    f.d.rectangle((26, 58, 125, 176), fill=T)
    f.d.rectangle((22, 54, 129, 180), outline=K, width=4)
    f.rect((40, 12, 112, 44), K, 0, r=5)
    f.poly([(52, 34), (60, 20), (68, 34)], W, 0); text(f, 90, 14, '9', 'lilita-one', 26, W)
    f.rect((135, 100, 147, 126), W, 2, r=3); f.dot(141, 108, 3); f.dot(141, 118, 3)
    f.d.rectangle((26, 58, 125, 176), fill=T)
    f.save('lift-front')
    b = Art(100, 118, W)                                  # inside, with company
    b.shade(5, lambda d: d.rectangle((0, 0, 100, 118), fill=255))
    b.rect((0, 72, 100, 77), W, 2)
    person(b.at(22, 0), 0); person(b.at(78, 0), 1)
    b.save('lift-inside')
    w = Art(36, 40)                                       # wet floor sign
    w.poly([(12, 2), (24, 2), (34, 38), (2, 38)], W, 3)
    w.poly([(18, 10), (25, 26), (11, 26)], K, 0); w.line([(18, 15), (18, 20)], 2, W); w.dot(18, 23, 1, W)
    w.save('wet-floor')


# --------------------------------------------------------------- hat trick
def hat_thing(which):
    """Your things, facing up. Origin in the middle."""
    def draw(a):
        if which == 0:                                    # hat: crown up
            a.poly([(-11, 4), (-10, -9), (-4, -11), (0, -8), (4, -11), (10, -9), (11, 4)], W, 2.5, 7)
            a.rect((-11, -1, 11, 4), K, 0); a.oval((-19, 2, 19, 9), W, 2.5, 7)
        elif which == 1:                                  # coat: collar at the bottom, hem at the top
            a.poly([(-7, 21), (7, 21), (13, 15), (15, -22), (-15, -22), (-13, 15)], K, 2.5)
            a.poly([(-12, 15), (-21, 9), (-19, -8), (-13, -8)], K, 2.5); a.poly([(12, 15), (21, 9), (19, -8), (13, -8)], K, 2.5)
            a.line([(-12, 12), (-13, -8)], 1.5, W); a.line([(12, 12), (13, -8)], 1.5, W)
            a.line([(0, 14), (0, -22)], 2, W); a.poly([(-7, 21), (7, 21), (0, 8)], W, 2)
            for y in (2, -6, -14):
                a.dot(5, y, 1.6, W)
        else:                                             # umbrella: rolled up, tip at the top
            a.line([(0, -29), (0, 22)], 2.5)
            a.poly([(0, -25), (5, 6), (2, 11), (-2, 11), (-5, 6)], K, 0); a.line([(1, -14), (2, 4)], 1.5, W)
            a.arc((-9, 15, 1, 28), 0, 180, 3)
    return draw


def hat_trick():
    sheet([spun(hat_thing(k), d) for k in (0, 1, 2) for d in range(0, 360, 15)], 'hat-things')
    u = Art(64, 64)                                       # popped open
    u.d.pieslice((4, 6, 60, 54), 180, 360, fill=W, outline=K, width=3)
    for x in (4, 23, 41):
        u.d.pieslice((x, 24, x + 19, 36), 180, 360, fill=T, outline=K, width=2)
    u.line([(32, 2), (32, 56)], 3); u.arc((22, 50, 33, 62), 0, 180, 3)
    halo(u); u.save('umbrella-open')
    r = Art(100, 168)                                     # the rack, with its foot at 64 along
    r.rect((60, 14, 68, 160), W, 2, r=2, shade=9); r.dot(64, 10, 7, W, 3)
    r.rect((40, 158, 88, 167), K, 0, r=3)
    for y in (22, 64):
        r.line([(62, y), (49, y), (45, y - 7)], 4); r.line([(66, y), (79, y), (83, y - 7)], 4)
    r.poly([(2, 138), (38, 138), (34, 167), (6, 167)], W, 3, 4)          # umbrella stand
    r.line([(4, 148), (36, 148)], 2)
    r.save('coat-rack')
    b = Art(70, 84)                                       # the thrower, minus the arm the crank swings
    b.line([(33, 54), (22, 76)], 9); b.line([(35, 54), (48, 76)], 9)
    b.line([(20, 79), (29, 79)], 6); b.line([(46, 79), (56, 79)], 6)
    b.poly([(28, 32), (42, 32), (44, 56), (26, 56)], W, 2)
    b.poly([(39, 34), (43, 36), (46, 50), (41, 50)], K, 0)
    b.rect((24, 6, 47, 32), W, 2, r=9)
    b.poly([(23, 20), (24, 8), (34, 2), (46, 6), (47, 13), (33, 13), (30, 22)], K, 0)
    b.dot(42, 19, 5, W, 2); b.dot(43, 19, 1.5); b.line([(37, 19), (30, 18)], 2); b.line([(41, 27), (46, 27)], 2)
    halo(b); b.save('hurler')
    fr = []
    for covered in (0, 1):
        c = Art(64, 114)
        for q in (-1, 1):
            c.line([(32 + 7 * q, 84), (32 + 7 * q, 106)], 9); c.line([(32 + 7 * q, 109), (32 + 12 * q, 109)], 7)
        if covered:                                       # your coat, with somebody in it
            c.poly([(20, 12), (44, 12), (53, 32), (57, 90), (7, 90), (11, 32)], K, 3)
            c.line([(32, 20), (32, 88)], 2, W)
            for y in (40, 54, 68):
                c.dot(38, y, 2, W)
        else:
            c.rect((15, 48, 49, 90), W, 2, r=7)
            person(c.at(32, -17, .88), 0)
            c.d.rectangle((12, 91, 52, 113), fill=T)
            for q in (-1, 1):
                c.line([(32 + 7 * q, 88), (32 + 7 * q, 106)], 9); c.line([(32 + 7 * q, 109), (32 + 12 * q, 109)], 7)
        fr.append(halo(c))
    sheet(fr, 'hat-coworker')
    a = Art(400, 240, W)                                  # the hallway
    a.rect((-4, 36, 34, 218), W, 3, shade=3); a.dot(24, 134, 4, W, 2)    # the door you came in by
    a.rect((112, 62, 204, 126), W, 3); a.line([(158, 62), (158, 126)], 2) # window, with morning outside
    a.dot(182, 84, 9, W, 2)
    a.poly([(114, 124), (114, 100), (128, 100), (128, 88), (142, 88), (142, 108), (156, 108), (156, 124)], K, 0)
    a.poly([(160, 124), (160, 106), (174, 106), (174, 112), (190, 112), (190, 100), (202, 100), (202, 124)], K, 0)
    a.line([(0, 180), (400, 180)], 2)
    a.rect((0, 180, 34, 218), W, 0, shade=3); a.line([(34, 170), (34, 218)], 3)
    a.rect((0, 216, 400, 240), W, 0, shade=5); a.rect((0, 215, 400, 218), K, 0)
    a.save('hat-hall')
    a = Art(132, 132)                                     # pictogram: hat in flight, hook waiting
    a.dot(66, 66, 65, K)
    a.poly([(30, 62), (34, 38), (46, 34), (54, 40), (62, 34), (74, 38), (78, 62)], W, 0)
    a.rect((32, 52, 76, 58), K, 0); a.oval((16, 58, 92, 74), W, 0)
    a.line([(98, 30), (98, 112)], 7, W); a.line([(98, 62), (112, 62), (116, 52)], 5, W); a.line([(82, 114), (114, 114)], 6, W)
    for y, x in ((86, 22), (98, 32)):
        a.line([(x, y), (x + 34, y)], 4, W)
    a.save('badge-hat')


# ------------------------------------------------------- coffee carry, pour
def glass_mug():
    """Inside is see-through: x 24 to 134, y 8 to 118. The game fills it in."""
    a = Art(290, 170)
    a.poly([(176, 172), (168, 120), (186, 92), (212, 96), (294, 136), (294, 172)], W, 3, 3)   # sleeve
    a.arc((116, 24, 182, 98), 0, 360, 18); a.arc((119, 27, 179, 95), 0, 360, 12, W)       # handle
    a.d.rectangle((24, 0, 134, 118), fill=T)
    a.line([(21, 4), (21, 124), (137, 124), (137, 4)], 7)
    a.d.rectangle((24, 0, 133, 118), fill=T)
    a.rect((18, 118, 140, 132), W, 3, r=4)
    for i, y in enumerate((38, 55, 72, 88)):                                             # fingers
        a.rect((150, y - 8, 192 - abs(i - 1) * 3, y + 9), W, 3, r=8)
    a.rect((168, 26, 184, 58), W, 3, r=8)                                                # thumb
    a.save('glass-mug')


def coworkers():
    fr = []
    for kind in (0, 1):
        a = Art(100, 190)
        person(a.at(50, -36, 1.9), kind)
        fr.append(halo(a))
    sheet(fr, 'coworker')


def pot(deg, z=3):
    """Coffee pot, tipped deg clockwise about its middle. Spout tip is at (46, -40)."""
    a = Art(170 * z, 170 * z, s=z, ox=85 * z, oy=85 * z)
    a.line([(-26, -34), (-58, -34), (-58, 16), (-36, 22)], 13); a.line([(-26, -34), (-58, -34), (-58, 16), (-36, 22)], 5, W)
    a.poly([(20, -40), (46, -43), (46, -38), (28, -20)], K, 3)                           # spout
    a.poly([(-26, -40), (28, -40), (24, -26), (42, 4), (40, 34), (30, 42), (-32, 42), (-42, 34), (-44, 4), (-26, -26)], K, 4)
    a.rect((-30, -52, 24, -42), K, 0, r=3); a.rect((-10, -60, 4, -50), K, 0, r=3)        # lid
    a.rect((-43, 4, 41, 20), W, 0)
    a.line([(-28, -16), (-34, -4)], 4, W); a.line([(-34, 26), (-32, 34)], 4, W)
    a.line([(-26, -41), (26, -41)], 2, W)
    return halo(shrunk(a.im.rotate(-deg, Image.NEAREST), 170, 170))


def coffee_bar():
    a = Art(400, 240, W)
    for y in range(8, 200, 24):
        for x in range(-24 + (y // 24 % 2) * 24, 400, 48):
            a.rect((x, y, x + 48, y + 24), W, 1)
    a.rect((14, 62, 104, 200), W, 3, r=5, shade=5)        # coffee machine
    a.rect((14, 62, 104, 96), W, 3, r=5)
    a.dot(32, 79, 7, K); a.rect((48, 73, 92, 85), K, 0, r=2)
    a.rect((26, 106, 92, 178), W, 3, r=3); a.rect((48, 106, 70, 116), K, 0)
    a.rect((20, 186, 98, 194), K, 0, r=3)
    a.rect((352, 128, 388, 200), W, 3); a.rect((348, 122, 392, 134), W, 3, r=3)   # paper cups
    for y in (108, 114):
        a.rect((354, y, 386, y + 8), W, 2)
    a.rect((-4, 200, 404, 211), W, 3)
    a.rect((-4, 211, 404, 244), W, 0, shade=5); a.line([(0, 211), (400, 211)], 2)
    a.save('coffee-bar')


def startles():
    """Things that make you jump: phone, door, sneeze, printer, fax, elevator."""
    a = Art(76, 76)
    a.rect((10, 36, 66, 72), W, 3, r=6, shade=3)
    a.rect((24, 42, 52, 66), W, 2, r=3)
    for y in (48, 54, 60):
        for x in (31, 38, 45):
            a.dot(x, y, 2)
    a.line([(14, 30), (14, 24), (62, 24), (62, 30)], 11); a.line([(16, 22), (60, 22)], 5, W)
    b = Art(76, 76)
    b.rect((8, 0, 68, 80), W, 3)
    b.poly([(14, 6), (50, 12), (50, 76), (14, 76)], W, 3, 4); b.rect((21, 18, 43, 38), W, 2)
    b.dot(44, 48, 4, W, 2)
    c = Art(76, 76)
    c.poly([(8, 80), (14, 56), (62, 56), (68, 80)], W, 3, 6)
    c.rect((20, 14, 56, 60), W, 3, r=12)
    c.poly([(18, 34), (20, 14), (34, 5), (52, 9), (58, 32), (48, 22), (28, 24)], K, 0)
    c.line([(26, 33), (33, 36)], 3); c.line([(43, 36), (50, 33)], 3)                    # eyes screwed shut
    c.oval((31, 43, 47, 56), K, 0)
    d = Art(76, 76)
    d.rect((18, 6, 58, 32), W, 3); d.line([(25, 14), (51, 14)], 2); d.line([(25, 21), (45, 21)], 2)
    d.rect((6, 30, 70, 66), W, 3, r=5, shade=4)
    d.rect((14, 46, 62, 54), K, 0); d.dot(60, 38, 3, W, 2)
    d.poly([(20, 52), (56, 52), (60, 74), (48, 68), (40, 75), (28, 68), (16, 74)], W, 2)  # chewed page
    f = Art(76, 76)
    f.poly([(32, 38), (30, 8), (36, 3), (62, 3), (58, 10), (62, 38)], W, 3)              # page curling out
    for y in (14, 21, 28):
        f.line([(38, y), (54, y)], 2)
    f.poly([(6, 40), (68, 34), (72, 72), (4, 72)], W, 3, 2)
    f.line([(14, 40), (14, 64)], 13); f.line([(14, 44), (14, 60)], 5, W)                  # handset on the side
    f.rect((28, 44, 64, 52), K, 0, r=2)
    for y in (58, 65):
        for x in (32, 40, 48):
            f.dot(x, y, 2.4)
    f.dot(60, 61, 4, K)
    g = Art(76, 76)
    g.rect((6, 18, 70, 80), W, 3, shade=4)                                               # frame
    g.rect((14, 25, 62, 80), K, 0)
    g.rect((14, 25, 29, 80), W, 2); g.rect((47, 25, 62, 80), W, 2)                       # doors sliding open
    g.rect((22, 1, 54, 17), K, 0, r=4)
    g.poly([(31, 13), (38, 4), (45, 13)], W, 0)                                          # lit arrow
    sheet([halo(x) for x in (a, b, c, d, f, g)], 'startle')
    e = Art(140, 84)                                      # comic burst
    pts = []
    for i in range(28):
        t = 2 * math.pi * i / 28
        r = 1 if i % 2 == 0 else .74
        pts.append((70 + 67 * r * math.cos(t), 42 + 40 * r * math.sin(t)))
    e.poly(pts, W, 3)
    e.save('burst')


def badges_10am():
    a = Art(132, 132)
    a.dot(66, 66, 65, K)
    a.poly([(34, 46), (86, 46), (82, 102), (38, 102)], W, 0)
    a.arc((74, 54, 108, 88), 0, 360, 7, W); a.poly([(41, 66), (82, 56), (78, 97), (43, 97)], K, 0)
    for x, y in ((30, 34), (22, 48), (96, 34)):
        a.poly([(x, y - 9), (x + 5, y + 1), (x, y + 6), (x - 5, y + 1)], W, 0)
    a.save('badge-coffee')
    a = Art(132, 132)
    a.dot(66, 66, 65, K)
    a.poly([(22, 44), (44, 22), (74, 40), (84, 34), (82, 52), (62, 70), (40, 72)], W, 0)
    a.line([(26, 40), (14, 58), (30, 74), (40, 68)], 6, W)
    a.rect((80, 52, 85, 92), W, 0)
    a.poly([(60, 72), (106, 72), (102, 112), (64, 112)], W, 0); a.poly([(66, 76), (100, 76), (99, 84), (67, 84)], K, 0)
    a.rect((80, 72, 85, 86), W, 0)
    a.save('badge-pour')


def badges_9am():
    a = Art(132, 132)
    a.dot(66, 66, 65, K)
    a.dot(52, 38, 11, W)
    a.line([(50, 56), (44, 78)], 15, W)
    a.line([(44, 80), (62, 88), (58, 106)], 9, W); a.line([(42, 80), (32, 94), (16, 92)], 9, W)
    a.line([(52, 58), (66, 66), (78, 56)], 8, W); a.line([(46, 58), (32, 58), (24, 70)], 8, W)
    a.rect((90, 34, 98, 108), W, 0); a.rect((102, 34, 110, 108), W, 0)
    a.save('badge-elevator')


def badges():
    a = Art(132, 132)                                     # microwave pictogram
    a.dot(66, 66, 65, K)
    a.rect((22, 42, 110, 96), W, 0, r=8); a.rect((29, 49, 82, 89), K, 0, r=5)
    a.line([(42, 74), (68, 74)], 17, W); a.line([(50, 68), (47, 80)], 3); a.line([(61, 68), (58, 80)], 3)
    a.rect((88, 50, 104, 60), K, 0)
    for y in (68, 78, 88):
        a.dot(91, y, 3); a.dot(101, y, 3)
    a.save('badge-microwave')
    a = Art(132, 132)                                     # thrower pictogram
    a.dot(66, 66, 65, K)
    a.dot(48, 42, 11, W)
    a.line([(46, 62), (44, 84)], 15, W)
    a.line([(44, 86), (58, 98), (54, 114)], 9, W); a.line([(43, 86), (32, 98), (22, 106)], 9, W)
    a.line([(49, 62), (66, 58), (78, 46)], 8, W); a.line([(43, 62), (30, 70), (22, 60)], 8, W)
    a.poly([(118, 38), (82, 28), (92, 40), (90, 52), (98, 45)], W, 0); a.line([(116, 38), (92, 41)], 2)
    a.save('badge-plane')


# ------------------------------------------------------------ chair sprint
def spun(draw, deg, size=64, z=6):
    """Draws facing up at a big size, turns it clockwise, then shrinks it to crisp 1-bit."""
    a = Art(size * z, size * z, s=z, ox=size * z / 2, oy=size * z / 2)
    draw(a)
    im = a.im.rotate(-deg, Image.BICUBIC).resize((size, size), Image.BOX)
    alpha = im.getchannel('A').point(lambda v: 255 if v > 127 else 0)
    ink = im.convert('L').point(lambda v: 255 if v > 118 else 0)
    out = Art(size, size)
    out.im = Image.merge('RGBA', (ink, ink, ink, alpha))
    return halo(out)


def rider(kicking):
    """The hero on an office chair, from above, facing up. Origin in the middle."""
    def draw(a):
        for i in range(5):                                # star base and castors
            t = 2 * math.pi * i / 5 + math.pi / 2
            x, y = 19 * math.cos(t), 4 + 19 * math.sin(t)
            a.line([(0, 4), (x, y)], 2.5); a.dot(x, y, 2.5)
        for q in (-1, 1):                                 # legs: stuck out in front, or shoving off behind
            if kicking:
                a.limb([(q * 7, 4), (q * 16, 10), (q * 16, 20)], 9); a.oval((q * 16 - 4, 17, q * 16 + 4, 26), K, 0)
            else:
                a.limb([(q * 6, 0), (q * 6, -18)], 10); a.oval((q * 6 - 5, -28, q * 6 + 5, -17), K, 0)
        a.rect((-15, 13, 15, 20), K, 0, r=3)              # back rest
        a.rect((-19, -5, 19, 13), W, 2.5, r=8)            # shoulders, in a white shirt
        a.poly([(-2, -5), (2, -5), (3, -12), (0, -15), (-3, -12)], K, 0)   # tie, blown forward
        a.dot(0, 4, 8.5, W, 2.5)                          # head: hair behind, face in front
        a.d.chord(a.b((-8.5, -4.5, 8.5, 12.5)), -20, 200, fill=K)
        a.line([(-5, -1), (5, -1)], 2)                    # glasses
    return draw


def chair_things():
    """Seen from above: plant, copier, boxes, coworker, boss."""
    a = Art(64, 64, ox=32, oy=32)
    for i in range(8):
        t = 2 * math.pi * i / 8
        c, s = math.cos(t), math.sin(t)
        a.poly([(0, 0), (12 * c - 7 * s, 12 * s + 7 * c), (24 * c, 24 * s), (12 * c + 7 * s, 12 * s - 7 * c)], W, 2, 5 if i % 2 else 1)
    a.dot(0, 0, 5)
    b = Art(64, 64, ox=32, oy=32)
    b.rect((-24, -20, 24, 20), W, 3, r=4, shade=3); b.rect((-18, -14, 8, 14), W, 2)
    b.line([(-13, -7), (3, -7)], 2); b.line([(-13, 0), (3, 0)], 2); b.line([(-13, 7), (-3, 7)], 2)
    b.rect((13, -14, 19, 2), K, 0); b.dot(16, 9, 3)
    c = Art(64, 64, ox=32, oy=32)
    c.rect((-24, -8, 6, 22), W, 3); c.line([(-9, -8), (-9, 22)], 5); c.line([(-9, -7), (-9, 21)], 2, W)
    c.rect((-8, -23, 23, 6), W, 3, shade=2); c.line([(-8, -8), (23, -8)], 5); c.line([(-7, -8), (22, -8)], 2, W)

    def person_above(boss):
        p = Art(64, 64, ox=32, oy=32)
        p.oval((-13, -21, -1, -9), K, 0); p.oval((1, 9, 13, 21), K, 0)         # shoes, mid-stride
        p.oval((-13, -20, 13, 20), W, 3, 13 if boss else 0)                    # shoulders
        if boss:
            p.dot(0, 0, 11, K); p.rect((-13, -9, -8, 9), W, 1, r=2); p.rect((-15, -7, -11, 7), K, 0)
        else:
            p.dot(0, 0, 11, W, 3); p.d.pieslice(p.b((-11, -11, 11, 11)), -110, 110, fill=K); p.dot(13, 0, 6)
            p.dot(-17, 13, 5, W, 2); p.dot(-17, 13, 2)                         # coffee
        return p
    sheet([halo(x) for x in (a, b, c, person_above(0), person_above(1))], 'chair-things')


def chair_sprint():
    sheet([spun(rider(k), d) for k in (0, 1) for d in range(0, 360, 15)], 'chair')
    chair_things()
    a = Art(132, 132)                                     # pictogram: flat out on a chair
    a.dot(66, 66, 65, K)
    a.dot(50, 34, 11, W)
    a.line([(48, 54), (54, 76)], 15, W)                   # body
    a.line([(54, 78), (78, 76), (98, 66)], 9, W)          # legs out in front
    a.line([(50, 56), (70, 60)], 7, W)
    a.line([(36, 50), (40, 84)], 5, W); a.line([(38, 87), (70, 87)], 6, W)
    a.line([(54, 88), (54, 102)], 5, W); a.line([(38, 104), (70, 104)], 5, W)
    a.dot(38, 109, 5, W); a.dot(70, 109, 5, W)
    for y, x in ((44, 12), (60, 8), (76, 12)):
        a.line([(x, y), (x + 14, y)], 4, W)
    a.save('badge-chair')


# ------------------------------------------------------- pencil sharpening
def pencils():
    a = Art(400, 240, W)                                  # cubicle wall and desk
    a.rect((0, 0, 400, 36), W, 0, shade=2)
    a.rect((0, 34, 400, 37), K, 0)
    for x in (70, 330):
        a.rect((x, 37, x + 2, 198), K, 0)
    a.rect((0, 198, 400, 240), W, 0, shade=5); a.rect((0, 197, 400, 200), K, 0)
    a.save('pencil-desk')
    b = Art(170, 160)                                     # sharpener: the point shows through the window
    b.rect((44, 112, 124, 157), W, 4, shade=8)            # clamp
    b.rect((28, 148, 140, 159), K, 0, r=3)
    b.rect((0, 12, 146, 116), W, 4, r=14, shade=3)
    b.rect((12, 34, 128, 94), T, 0, r=6)                  # the window
    b.rect((12, 34, 128, 94), None, 4, r=6)
    b.d.rectangle((0, 40, 15, 88), fill=T)                # where the pencil goes in
    b.rect((0, 36, 15, 40), K, 0); b.rect((0, 88, 15, 92), K, 0)
    b.rect((16, 98, 40, 112), K, 0, r=3)                  # shavings chute
    b.rect((144, 54, 152, 74), K, 0)                      # axle
    b.save('sharpener')
    a = Art(132, 132)                                     # pictogram: a pencil and its shaving
    a.dot(66, 66, 65, K)
    a.poly([(28, 84), (76, 36), (96, 56), (48, 104)], W, 0)
    a.poly([(80, 32), (106, 26), (100, 52)], W, 0)
    a.poly([(97, 28), (106, 26), (104, 35)], K, 0)
    a.line([(38, 94), (86, 46)], 3, K)
    for i in range(3):
        a.arc((68 + i * 11, 78 + i * 3, 88 + i * 11, 100 + i * 3), 150, 40, 5, W)
    a.save('badge-pencil')


# ------------------------------------------------------------ water cooler
def jug(deg, full, size=84):
    """Turned clockwise, neck up at 0. The water inside stays level."""
    def draw(a):
        a.rect((-20, -16, 20, 30), W, 2.5, r=6)
        a.poly([(-20, -10), (-7, -24), (7, -24), (20, -10)], W, 2.5); a.rect((-18, -12, 18, -4), W, 0)
        a.rect((-7, -34, 7, -23), W, 2.5, r=2)
        a.line([(-20, 4), (20, 4)], 1.5); a.line([(-20, 16), (20, 16)], 1.5)
    out = spun(draw, deg, size)
    px = out.im.load()
    level = size // 2 - 13 if full else size // 2 + 5
    mask = Image.new('L', (size * 4, size * 4), 0)
    d, t = ImageDraw.Draw(mask), math.radians(deg)
    def turn(x, y):
        return ((size / 2 + x * math.cos(t) - y * math.sin(t)) * 4, (size / 2 + x * math.sin(t) + y * math.cos(t)) * 4)
    d.polygon([turn(*q) for q in ((-18, 28), (18, 28), (18, -9), (6, -22), (6, -32), (-6, -32), (-6, -22), (-18, -9))], fill=255)
    mask = mask.resize((size, size), Image.BOX).load()
    for y in range(level, size):
        for x in range(size):
            if mask[x, y] > 200 and px[x, y][0] and (y == level or BAYER[y % 4][x % 4] < 6):
                px[x, y] = K
    return out


def water_cooler():
    sheet([jug(d, f) for f in (0, 1) for d in range(0, 360, 10)], 'jug')
    c = Art(64, 82)
    c.rect((6, 8, 58, 80), W, 3, r=4)
    c.rect((14, 0, 50, 12), W, 3, r=3, shade=8)           # collar the neck drops into
    c.rect((14, 24, 50, 50), W, 2, shade=10)              # tap alcove
    c.rect((20, 26, 27, 35), K, 0); c.rect((37, 26, 44, 35), W, 2)
    c.rect((12, 49, 52, 54), K, 0); c.line([(14, 64), (50, 64)], 1); c.line([(14, 70), (50, 70)], 1)
    c.save('cooler')
    fr = []
    for pose in ('idle', 'tense', 'cheer', 'shock'):
        a = Art(64, 114); hero(a.at(1, 5, .56), pose, legs=True, with_arms=False); fr.append(halo(a))
    sheet(fr, 'lifter')
    def coworker(clap):
        a = Art(64, 114)
        for q in (-1, 1):
            a.line([(32 + 7 * q, 84), (32 + 7 * q, 106)], 9); a.line([(32 + 7 * q, 109), (32 + 12 * q, 109)], 7)
        b = Art(64, 114); person(b.at(32, -17, .88), 0); b.d.rectangle((0, 91, 64, 114), fill=T)
        a.im.alpha_composite(b.im); a.line([(16, 90), (48, 90)], 2)
        if clap:
            a.limb([(19, 52), (18, 66), (30, 62)], 9); a.limb([(45, 52), (46, 66), (34, 62)], 9)
            for x0, y0, x1, y1 in ((26, 50, 23, 45), (32, 48, 32, 42), (38, 50, 41, 45)):
                a.line([(x0, y0), (x1, y1)], 2)
        else:
            a.limb([(45, 52), (48, 68), (42, 78)], 9)
            a.limb([(19, 52), (12, 66), (12, 56)], 9)
            a.poly([(5, 42), (19, 42), (12, 58)], W, 2)   # paper cone
        return halo(a)
    sheet([coworker(0), coworker(1)], 'cooler-coworker')
    f = Art(114, 64); f.im = coworker(0).im.rotate(-90, expand=True); f.save('cooler-floater')
    a = Art(400, 240, W)
    a.line([(0, 176), (400, 176)], 2)
    a.rect((22, 50, 58, 92), W, 3); a.line([(28, 62), (52, 62)], 2); a.line([(28, 70), (52, 70)], 2); a.line([(28, 78), (44, 78)], 2)
    a.rect((282, 56, 312, 90), W, 2); a.dot(297, 72, 9, W, 2); a.line([(297, 72), (297, 66)], 2); a.line([(297, 72), (301, 74)], 2)
    a.poly([(6, 184), (36, 184), (32, 216), (10, 216)], W, 2, 8)          # plant
    for q in (-14, -7, 0, 7, 14):
        a.line([(21, 184), (21 + q, 140 + abs(q))], 5)
    a.rect((0, 216, 400, 240), W, 0, shade=4); a.rect((0, 215, 400, 218), K, 0)
    a.save('cooler-room')
    a = Art(132, 132)                                     # pictogram: jug overhead
    a.dot(66, 66, 65, K)
    a.rect((44, 24, 88, 52), W, 0, r=6); a.rect((58, 14, 74, 26), W, 0, r=2); a.line([(46, 38), (86, 38)], 3)
    a.dot(66, 66, 9, W); a.line([(66, 80), (66, 92)], 17, W)
    a.line([(56, 80), (44, 68), (44, 54)], 7, W); a.line([(76, 80), (88, 68), (88, 54)], 7, W)
    a.line([(60, 96), (48, 106), (48, 118)], 8, W); a.line([(72, 96), (84, 106), (84, 118)], 8, W)
    a.save('badge-cooler')


# -------------------------------------------------------- vending machine
def vending():
    a = Art(132, 132)                                     # pictogram: you against the machine
    a.dot(66, 66, 65, K)
    a.poly([(64, 100), (80, 28), (118, 38), (102, 110)], W, 0)
    a.poly([(77, 66), (83, 38), (101, 43), (95, 70)], K, 0)
    a.dot(38, 46, 10, W); a.line([(34, 62), (30, 80)], 15, W)
    a.line([(36, 62), (54, 64), (72, 60)], 7, W); a.line([(34, 68), (52, 74), (69, 72)], 7, W)
    a.line([(32, 84), (46, 94), (44, 110)], 9, W); a.line([(28, 84), (20, 98), (14, 104)], 9, W)
    a.save('badge-vending')
    def body(a):                                          # 96 x 152, origin in the middle
        a.rect((-47, -75, 47, 75), W, 3, r=4)
        a.rect((-39, -71, 39, -52), K, 0, r=3)
        t = Art(78, 20); text(t, 39, 1, 'SNACKS', 'lilita-one', 17, W)
        big = t.im.resize((round(78 * a.s), round(20 * a.s)), Image.NEAREST)
        a.im.alpha_composite(big, tuple(round(v) for v in (a.ox - 39 * a.s, a.oy - 72 * a.s)))
        a.rect((-38, -50, 20, 32), W, 3, r=2)             # window; the snacks are drawn by code
        for y in (-24, 1, 26):
            a.line([(-36, y + 2), (18, y + 2)], 1.5)
        a.rect((26, -44, 40, -30), K, 0, r=2)             # display, keypad, coin slot
        for y in (-22, -14, -6):
            for x in (29, 37):
                a.dot(x, y, 2.4)
        a.rect((30, 6, 36, 20), K, 0, r=2)
        a.rect((-36, 42, 18, 64), K, 0, r=3); a.rect((-30, 46, 12, 50), W, 0)  # hatch
    def leaning(deg):
        out = spun(body, deg, 184, 4)
        px, t = out.im.load(), math.radians(deg)
        for y in range(184):                              # shade the case, but not the window
            for x in range(184):
                u, v = x - 92, y - 92
                bx, by = u * math.cos(t) + v * math.sin(t), -u * math.sin(t) + v * math.cos(t)
                if abs(bx) < 45 and abs(by) < 73 and not (-38 < bx < 20 and -50 < by < 32) and not (-39 < bx < 39 and by < -52) \
                        and not (-36 < bx < 18 and 42 < by < 64) and px[x, y][0] and BAYER[y % 4][x % 4] < 4:
                    px[x, y] = K
        return out
    angles = list(range(0, 43)) + list(range(46, 91, 4))
    sheet([leaning(q * d) for q in (1, -1) for d in angles], 'vending')
    c = Art(24, 24); c.poly([(5, 4), (19, 4), (18, 12), (20, 21), (4, 21), (6, 12)], W, 2, 5); c.dot(12, 13, 4, W, 1)
    d = Art(24, 24); d.poly([(1, 7), (7, 11), (7, 14), (1, 18)], K, 0); d.poly([(23, 7), (17, 11), (17, 14), (23, 18)], K, 0); d.rect((5, 7, 19, 18), W, 2, r=5); d.line([(10, 8), (8, 17)], 2); d.line([(15, 8), (13, 17)], 2)
    e = Art(24, 24); e.oval((1, 5, 23, 21), W, 2, shade=4); e.arc((5, 8, 19, 18), 0, 300, 2); e.arc((9, 11, 15, 16), 180, 90, 2)
    sheet([halo(x) for x in (c, d, e)], 'snacks')
    fr = []
    for pose in (0, 1, 2):                                # our hero, sumo style
        s = Art(90, 118)
        if pose == 1:
            s.line([(38, 82), (28, 98), (28, 110)], 11); s.oval((18, 106, 36, 116), K, 0)
            s.line([(50, 82), (70, 76), (80, 62)], 11); s.oval((73, 50, 87, 66), K, 0)
        else:
            for q in (-1, 1):
                s.line([(44 + 6 * q, 84), (44 + 22 * q, 92), (44 + 20 * q, 110)], 11); s.oval((44 + 24 * q - 11, 107, 44 + 24 * q + 11, 117), K, 0)
        up = -4 if pose == 1 else 4
        hero(s.at(13, 7 + up, .56), 'cheer' if pose == 2 else 'tense', with_arms=False)
        if pose == 2:
            s.limb([(60, 60 + up), (72, 50), (82, 36)], 9); s.dot(82, 36, 5, W, 2.5)
            s.limb([(28, 60 + up), (18, 72), (26, 82)], 9)
        else:
            s.limb([(28, 60 + up), (16, 70 + up), (26, 84 + up)], 9); s.limb([(60, 60 + up), (72, 70 + up), (62, 84 + up)], 9)
        fr.append(halo(s))
    sheet(fr, 'sumo')
    r = Art(400, 240, W)                                  # the corner by the machines
    r.line([(0, 176), (400, 176)], 2)
    r.rect((22, 54, 62, 104), W, 3); r.line([(29, 64), (55, 64)], 3); r.line([(29, 73), (55, 73)], 2); r.line([(29, 81), (55, 81)], 2); r.line([(29, 89), (46, 89)], 2)
    r.rect((292, 86, 378, 146), W, 3); r.line([(335, 86), (335, 146)], 2); r.poly([(294, 144), (294, 126), (308, 126), (308, 118), (320, 118), (320, 144)], K, 0)
    r.poly([(344, 144), (344, 122), (358, 122), (358, 130), (376, 130), (376, 144)], K, 0)
    r.rect((0, 216, 400, 240), W, 0, shade=2); r.rect((0, 215, 400, 218), K, 0)
    r.oval((60, 220, 348, 262), None, 6)                  # the ring, in rope
    r.d.arc((62, 222, 346, 260), 180, 360, fill=W, width=2)
    r.save('snack-room')


# ------------------------------------------------------------- paper ball
def paper_ball():
    fr = []
    for gold in (0, 1):
        for turn in range(3):
            a = Art(20, 20, ox=10, oy=10)
            pts = [(r * math.cos(t), r * math.sin(t)) for t, r in ((2 * math.pi * i / 9 + turn, 8 if (i + turn) % 2 else 6.6) for i in range(9))]
            a.poly(pts, W, 2, 7 if gold else None)
            c, s = math.cos(turn * 2.1), math.sin(turn * 2.1)
            a.line([(-4 * c, -4 * s), (1 * s, 2 * c), (4 * c, 3 * s)], 1); a.line([(-2 * s, 4 * c), (1, -1)], 1)
            fr.append(halo(a))
    sheet(fr, 'paper-ball')
    c = Art(48, 56)                                       # wire trash can, rim at 4 down
    c.poly([(7, 4), (41, 4), (37, 51), (11, 51)], W, 3)
    for i in range(1, 6):
        c.line([(7 + 34 * i / 6, 6), (11 + 26 * i / 6, 50)], 1.5)
    for y in (16, 28, 40):
        c.line([(9, y), (39, y)], 1.5)
    c.rect((4, 1, 44, 8), K, 0, r=3)
    c.save('trash-can')
    fr = []
    for blades in (None, 0, 45):
        a = Art(48, 48, ox=24, oy=24)
        a.dot(0, 0, 20, W, 3)
        if blades is None:
            blades = 20
        for q in range(4):
            t = math.radians(blades + q * 90)
            a.poly([(0, 0), (16 * math.cos(t - .35), 16 * math.sin(t - .35)), (16 * math.cos(t + .35), 16 * math.sin(t + .35))], K, 0)
        a.dot(0, 0, 12, None, 1); a.dot(0, 0, 4, W, 2)
        fr.append(a)
    sheet(fr, 'desk-fan')
    fr = []
    for pose in (0, 1, 2):                                # the blocker: standing, crouching, up
        a = Art(64, 134)
        low = 12 if pose == 1 else 0
        for q in (-1, 1):
            if pose == 1:
                a.line([(32 + 7 * q, 112), (32 + 15 * q, 118), (32 + 9 * q, 127)], 9)
            else:
                a.line([(32 + 7 * q, 104), (32 + (7 if pose == 0 else 10) * q, 126)], 9)
            a.line([(32 + 8 * q, 129), (32 + 13 * q, 129)], 7)
        b = Art(64, 134); person(b.at(32, 3 + low, .88), 0); b.d.rectangle((0, 111 + low, 64, 134), fill=T)
        a.im.alpha_composite(b.im); a.line([(16, 110 + low), (48, 110 + low)], 2)
        for q in (-1, 1):
            if pose == 2:
                a.limb([(32 + 14 * q, 72), (32 + 24 * q, 46), (32 + 17 * q, 18)], 9); a.dot(32 + 17 * q, 16, 5, W, 2.5)
            elif pose == 1:
                a.limb([(32 + 14 * q, 72 + low), (32 + 24 * q, 86 + low), (32 + 26 * q, 100 + low)], 9)
            else:
                a.limb([(32 + 14 * q, 72), (32 + 25 * q, 78), (32 + 24 * q, 60)], 9)
        fr.append(halo(a))
    sheet(fr, 'blocker')
    r = Art(400, 240, W)                                  # the slow end of the office
    r.line([(0, 176), (394, 176)], 2)
    r.rect((150, 86, 202, 94), K, 0); r.line([(160, 94), (160, 106)], 3); r.line([(192, 94), (192, 106)], 3)   # shelf for the fan
    r.rect((20, 58, 72, 104), W, 3); r.poly([(26, 98), (40, 78), (50, 88), (58, 72), (67, 98)], W, 2, 6)
    r.rect((290, 60, 336, 108), W, 3); r.dot(313, 82, 14, W, 2); r.line([(313, 82), (313, 73)], 2); r.line([(313, 82), (320, 85)], 2)
    r.rect((0, 216, 400, 240), W, 0, shade=1); r.rect((0, 215, 400, 218), K, 0)
    r.rect((393, 0, 400, 217), K, 0)                      # the wall you can bank off
    r.save('ball-room')
    a = Art(132, 132)                                     # pictogram: the shot
    a.dot(66, 66, 65, K)
    a.dot(38, 52, 11, W); a.line([(35, 70), (32, 90)], 15, W)
    a.line([(38, 70), (52, 58), (54, 42)], 8, W)
    a.line([(34, 92), (44, 102), (42, 116)], 9, W); a.line([(30, 92), (24, 106), (22, 114)], 9, W)
    a.dot(76, 28, 8, W); a.dot(60, 32, 2.5, W); a.dot(92, 36, 2.5, W); a.dot(100, 48, 2.5, W)
    a.poly([(86, 72), (118, 72), (113, 106), (91, 106)], W, 0); a.line([(97, 78), (99, 102)], 2); a.line([(107, 78), (105, 102)], 2)
    a.save('badge-ball')


# ------------------------------------------------------------- stamp duty
def stamp_duty():
    fr = []
    for pose in ('idle', 'tense', 'cheer', 'shock'):
        a = Art(110, 140); hero(a, pose, with_arms=False); fr.append(halo(a))
    sheet(fr, 'stamper-hero')
    a = Art(48, 40)                                       # stamp, with your hand on it
    a.rect((18, 2, 30, 24), K, 0, r=5); a.poly([(16, 22), (32, 22), (41, 30), (7, 30)], W, 3); a.rect((4, 29, 44, 38), K, 0, r=2)
    a.oval((13, 3, 36, 19), W, 3); a.line([(19, 8), (19, 14)], 1.5); a.line([(25, 7), (25, 15)], 1.5)
    halo(a); a.save('rubber-stamp')
    fr = []
    for kind in range(5):
        a = Art(48, 64)
        a.poly([(1, 1), (38, 1), (46, 9), (46, 62), (1, 62)], W, 2); a.line([(38, 1), (38, 9), (46, 9)], 2)
        if kind < 4:
            a.dot(23, 21, 13, K)
            if kind < 2:
                text(a, 23, 8, 'AB'[kind], 'lilita-one', 23, W)
            else:
                q = -1 if kind == 2 else 1
                a.poly([(23 + 9 * q, 21), (23 - 1 * q, 12), (23 - 1 * q, 18), (23 - 8 * q, 18), (23 - 8 * q, 24), (23 - 1 * q, 24), (23 - 1 * q, 30)], W, 0)
            for y in (42, 48, 54):
                a.line([(8, y), (39 if y < 54 else 28, y)], 1)
        else:
            a.rect((4, 12, 43, 58), K, 0, r=3)
            for y, word in ((13, 'DO'), (26, 'NOT'), (42, 'STAMP')):
                text(a, 23.5, y, word, 'jersey-20' if word != 'STAMP' else 'jersey-15', 20 if word != 'STAMP' else 15, W)
        fr.append(a)
    sheet(fr, 'form')
    fr = []
    for asleep in (0, 1):
        def face(b, x, y, white=False):
            c = W if white else K
            for q in (-1, 1):
                if asleep:
                    b.line([(x + 6 * q - 2, y), (x + 6 * q + 2, y)], 2, c)
                else:
                    b.dot(x + 6 * q, y, 2, c)
            if not asleep:
                b.arc((x - 4, y, x + 4, y + 7), 20, 160, 2, c)
        b = Art(44, 44)                                   # stamp
        b.rect((17, 6, 27, 26), W, 2, r=5); b.rect((6, 24, 38, 42), K, 0, r=3); face(b, 22, 31, True); fr.append(b)
        c = Art(44, 44)                                   # typewriter
        c.rect((12, 6, 32, 20), W, 2); c.line([(16, 11), (28, 11)], 1); c.rect((3, 17, 41, 23), K, 0, r=2)
        c.poly([(6, 22), (38, 22), (42, 42), (2, 42)], W, 2, 2); c.rect((12, 25, 32, 40), W, 0, r=3); face(c, 22, 31); fr.append(c)
        d = Art(44, 44)                                   # copier
        d.rect((4, 8, 40, 16), K, 0, r=2); d.rect((6, 14, 38, 42), W, 2, r=2); d.line([(6, 36), (38, 36)], 2); face(d, 22, 24); fr.append(d)
        e = Art(44, 44)                                   # phone
        e.poly([(10, 18), (34, 18), (41, 42), (3, 42)], W, 2); e.line([(6, 14), (38, 14)], 7); e.dot(7, 16, 5); e.dot(37, 16, 5); face(e, 22, 29); fr.append(e)
        if asleep:
            for q in fr[4:]:
                q.im = Image.composite(q.im, Image.new('RGBA', q.im.size, W), q.im.getchannel('A'))
                z = Art(44, 44); z.im.alpha_composite(q.im); text(z, 38, -4, 'z', 'jersey-20', 20); q.im = z.im
                px = q.im.load()                          # the empty corners stay see-through on a white wall
    sheet(fr, 'office-band')
    a = Art(400, 240, W)                                  # desk from above, wall behind
    a.rect((204, 110, 398, 116), K, 0); a.line([(220, 116), (220, 124)], 3); a.line([(382, 116), (382, 124)], 3)
    a.rect((10, 48, 46, 92), W, 2); a.line([(16, 58), (40, 58)], 2); a.line([(16, 67), (40, 67)], 2); a.line([(16, 76), (32, 76)], 2)
    a.rect((0, 146, 400, 240), W, 0, shade=5); a.rect((0, 144, 400, 148), K, 0)
    a.rect((0, 152, 400, 228), W, 0); a.line([(0, 152), (400, 152)], 2); a.line([(0, 228), (400, 228)], 2)
    a.save('stamp-desk')
    a = Art(132, 132)                                     # pictogram: stamp coming down
    a.dot(66, 66, 65, K)
    a.rect((56, 22, 76, 56), W, 0, r=9); a.poly([(52, 54), (80, 54), (96, 68), (36, 68)], W, 0); a.rect((32, 70, 100, 80), W, 0, r=3)
    a.rect((26, 96, 106, 106), W, 0); a.line([(20, 82), (12, 90)], 4, W); a.line([(112, 82), (120, 90)], 4, W); a.line([(16, 68), (6, 70)], 4, W); a.line([(116, 68), (126, 70)], 4, W)
    a.save('badge-stamp')


# ----------------------------------------------------- shred of evidence
def shredder():
    a = Art(400, 240, W)                                  # copy room: shelf of files, desk
    a.rect((306, 96, 398, 102), K, 0)
    for i, h in enumerate((40, 46, 36, 44, 40)):
        a.rect((310 + i * 17, 96 - h, 325 + i * 17, 96), W, 2, shade=3 if i % 2 else None); a.rect((313 + i * 17, 104 - h, 322 + i * 17, 114 - h), W, 1)
    a.rect((0, 196, 400, 240), W, 0, shade=5); a.rect((0, 194, 400, 198), K, 0)
    a.save('shredder-room')
    a = Art(144, 96)                                      # the machine, on its see-through bin
    a.rect((14, 46, 130, 92), W, 3, r=3)
    a.rect((2, 4, 142, 52), W, 3, r=6); a.rect((2, 4, 142, 14), K, 0, r=3)
    for x in range(22, 124, 8):
        a.poly([(x, 14), (x + 8, 14), (x + 4, 21)], K, 0)
    a.rect((34, 28, 110, 45), K, 0, r=3); text(a, 72, 27, 'CHOMP-O', 'jersey-20', 18, W)
    a.dot(20, 37, 4); a.dot(125, 37, 4)
    a.save('shredder')
    a = Art(132, 132)                                     # pictogram: page going in, ribbons coming out
    a.dot(66, 66, 65, K)
    a.rect((42, 14, 90, 62), W, 0)
    for y in (24, 34, 44):
        a.line([(50, y), (82, y)], 3)
    a.rect((26, 62, 106, 84), W, 0, r=4); a.line([(34, 66), (98, 66)], 3)
    for i in range(6):
        a.line([(43 + i * 9, 88), (43 + i * 9, 112 - i % 2 * 8)], 4, W)
    a.save('badge-shredder')
    fr = []                                               # things worth saving, and their lookalikes
    b = Art(64, 58); b.rect((3, 12, 61, 46), W, 3, r=3); b.dot(32, 29, 12, K); text(b, 32, 17, '$', 'lilita-one', 21, W); b.dot(11, 20, 2); b.dot(53, 38, 2); fr.append(b)
    b = Art(64, 58); b.rect((3, 14, 61, 44), K, 0, r=3); b.dot(3, 29, 7, W); b.dot(61, 29, 7, W)
    b.poly([(32 + (12 if i % 2 == 0 else 5) * math.sin(i * math.pi / 5), 29 - (12 if i % 2 == 0 else 5) * math.cos(i * math.pi / 5)) for i in range(10)], W, 0); fr.append(b)
    b = Art(64, 58); b.rect((8, 4, 56, 54), W, 3); b.rect((13, 9, 51, 43), W, 2, shade=5); b.dot(32, 27, 12, W, 3); b.dot(28, 26, 2); b.dot(36, 26, 2); b.arc((27, 25, 37, 34), 20, 160, 2); fr.append(b)
    b = Art(64, 58); b.dot(22, 22, 12, K); b.dot(42, 22, 12, K); b.poly([(11, 27), (53, 27), (32, 51)], K, 0); fr.append(b)
    sheet(fr, 'keepsake')


# ------------------------------------------------------------ hot soup
def soup():
    fr = []
    for pose in ('idle', 'tense', 'cheer', 'shock', 'idle'):
        a = Art(110, 140); hero(a, pose, with_arms=False)
        if len(fr) == 4:                                  # cheeks full of air
            a.rect((46, 57, 64, 69), W, 0)
            a.dot(39, 63, 8, W, 3); a.dot(71, 63, 8, W, 3); a.rect((41, 58, 69, 68), W, 0); a.dot(55, 64, 4, K)
        fr.append(halo(a))
    sheet(fr, 'soup-hero')
    fr = []
    for mood in range(4):                                 # smiling, unimpressed, napkin, fed up
        a = Art(100, 190); b = a.at(50, -36, 1.9); person(b, 0)
        if mood:
            b.rect((-8, 54, 8, 62), W, 0); b.line([(-4, 59), (4, 59)], 2)
            b.line([(-10, 45), (-3, 45)], 2); b.line([(3, 45), (10, 45)], 2)
        if mood == 2:
            b.poly([(-13, 55), (13, 55), (17, 76), (9, 73), (3, 78), (-5, 73), (-15, 77)], W, 2)
            b.limb([(20, 92), (23, 80), (14, 66)], 9)
        if mood == 3:
            b.line([(-10, 43), (-3, 46)], 2); b.line([(3, 46), (10, 43)], 2)
        fr.append(halo(a))
    sheet(fr, 'soup-coworker')
    u = Art(76, 116)                                      # umbrella, used as a shield
    u.d.pieslice((4, 4, 100, 112), 90, 270, fill=W, outline=K, width=3)
    for y in (4, 40, 76):
        u.d.pieslice((42, y, 62, y + 36), 90, 270, fill=T, outline=K, width=2)
    u.line([(4, 58), (74, 58)], 3)
    halo(u); u.save('soup-umbrella')
    p = Art(140, 60)                                      # spoon: soup sits at (48, 4)
    p.line([(84, 10), (132, 50)], 11); p.line([(84, 10), (132, 50)], 5, W)
    p.d.pieslice((4, -16, 92, 26), 0, 180, fill=W, outline=K, width=3)
    p.arc((14, -10, 60, 20), 100, 160, 2)
    halo(p); p.save('soup-spoon')
    o = Art(128, 52)                                      # bowl
    o.d.pieslice((6, -32, 122, 46), 0, 180, fill=W, outline=K, width=3)
    o.rect((2, 2, 126, 13), W, 3, r=4); o.rect((42, 42, 86, 50), W, 3)
    o.rect((26, 22, 102, 27), K, 0)
    halo(o); o.save('soup-bowl')
    r = Art(400, 240, W)                                  # lunch room
    r.line([(0, 150), (400, 150)], 2)
    for x in range(0, 400, 25):
        r.line([(x, 150), (x, 192)], 1)
    r.dot(148, 66, 14, W, 3); r.line([(148, 66), (148, 57)], 2); r.line([(148, 66), (148, 60)], 3)   # noon
    r.rect((0, 192, 400, 240), W, 0, shade=2); r.rect((0, 192, 400, 196), K, 0)
    r.save('soup-room')
    a = Art(132, 132)                                     # pictogram: a steaming bowl
    a.dot(66, 66, 65, K)
    for x in (46, 66, 86):
        a.line([(x, 28), (x + 6, 36), (x - 2, 46), (x + 4, 56)], 5, W)
    a.poly([(24, 66), (108, 66), (100, 88), (84, 102), (48, 102), (32, 88)], W, 0)
    a.rect((48, 102, 84, 108), W, 0)
    a.save('badge-soup')


# ------------------------------------------------------------ home time
def home_time():
    a = Art(132, 132)                                     # pictogram: arms up under a falling hat
    a.dot(66, 66, 65, K)
    a.poly([(48, 32), (50, 16), (58, 13), (66, 17), (74, 13), (82, 16), (84, 32)], W, 0); a.oval((36, 28, 96, 39), W, 0)
    a.dot(66, 64, 10, W); a.line([(66, 80), (66, 94)], 15, W)
    a.line([(58, 80), (42, 68), (36, 50)], 7, W); a.line([(74, 80), (90, 68), (96, 50)], 7, W)
    a.line([(62, 98), (50, 108), (46, 120)], 8, W); a.line([(70, 98), (82, 108), (86, 120)], 8, W)
    a.save('badge-home')
    sheet([runner(p, top=20, hat=k & 1, coat=k & 2, umbrella=k & 4) for k in range(8)
           for p in ('run1', 'run2', 'run3', 'run4', 'stand', 'jump')], 'home-runner')
    h = Art(0, 0, img=Image.open(os.path.join(SRC, 'images', 'hat-hall.png')).convert('RGBA'))   # this morning's hallway, by night
    h.rect((112, 62, 204, 126), K, 0)
    h.dot(184, 82, 9, W); h.dot(180, 79, 8, K)
    for x, y in ((122, 72), (140, 80), (152, 68), (168, 74)):
        h.dot(x, y, 1, W)
    for x, y, w in ((114, 102, 14), (130, 92, 12), (144, 108, 12), (162, 106, 14), (178, 112, 10), (190, 100, 12)):
        h.rect((x, y, x + w, 124), K, 0); h.line([(x, y), (x + w, y)], 1, W); h.line([(x + w, y), (x + w, 124)], 1, W); h.line([(x, y), (x, 124)], 1, W)
        for wy in range(y + 5, 120, 7):
            h.rect((x + 4, wy, x + 6, wy + 2), W, 0)
    h.line([(158, 62), (158, 126)], 3, W); h.d.rectangle((112, 62, 204, 126), outline=K, width=3)
    h.save('home-hall')


# -------------------------------------------------------- printer error
def printer():
    def device(a):                                        # a little Playdate, 0,0 in the middle
        a.rect((-20, -21, 20, 21), W, 3, r=4); a.rect((-15, -16, 15, 3), K, 0); a.dot(11, 12, 4, K)
        a.line([(-13, 12), (-5, 12)], 3); a.line([(-9, 8), (-9, 16)], 3)
    fr = []
    a = Art(100, 100); device(a.at(40, 54))               # crank it
    a.line([(62, 54), (74, 54), (74, 32)], 5); a.dot(74, 28, 6, W, 3)
    a.arc((52, 8, 96, 52), 200, 100, 4); a.poly([(64, 52), (76, 45), (78, 58)], K, 0); fr.append(a)
    a = Art(100, 100); device(a.at(50, 50))               # shake it
    for q in (-1, 1):
        for r in (28, 38):
            a.line([(50 + q * r, 34), (50 + q * (r + 5), 50), (50 + q * r, 66)], 4)
    fr.append(a)
    a = Art(100, 100)                                     # blow
    a.dot(28, 50, 24, W, 3); a.dot(26, 42, 3); a.dot(40, 42, 3); a.dot(46, 57, 6, K); a.arc((14, 48, 32, 66), 60, 250, 2)
    for y, x in ((40, 88), (56, 96), (72, 86)):
        a.line([(60, 56 + (y - 56) * .5), (x, y)], 4)
    fr.append(a)
    a = Art(100, 100); a.dot(50, 50, 42, K); a.dot(50, 50, 35, W); a.dot(50, 50, 31, K)   # press A
    text(a, 50, 18, 'A', 'lilita-one', 52, W); fr.append(a)
    sheet(fr, 'printer-icon')
    p = Art(140, 118)                                     # the machine
    p.poly([(34, 40), (40, 4), (100, 4), (106, 40)], W, 3)                # paper going in
    for y in (14, 22, 30):
        p.line([(50, y), (90, y)], 2)
    p.rect((6, 34, 134, 114), W, 3, r=8); p.rect((6, 34, 134, 44), K, 0, r=4)
    p.rect((36, 44, 96, 76), K, 0, r=4)                                   # its screen
    for x in (106, 118):
        p.dot(x, 54, 4, W, 2)
    p.dot(112, 67, 4)
    p.rect((20, 86, 136, 92), K, 0, r=2); p.rect((20, 98, 120, 108), W, 2, r=2); p.line([(60, 103), (80, 103)], 3)
    halo(p); p.save('printer')
    r = Art(400, 240, W)                                  # copy corner
    r.line([(0, 168), (400, 168)], 2)
    r.save('printer-room')
    a = Art(132, 132)                                     # pictogram: printer with a warning
    a.dot(66, 66, 65, K)
    a.rect((44, 26, 88, 58), W, 0); a.rect((28, 54, 104, 92), W, 0, r=5); a.rect((44, 82, 88, 112), W, 0)
    a.line([(40, 82), (92, 82)], 4); a.line([(52, 92), (80, 92)], 3); a.line([(52, 101), (72, 101)], 3)
    a.line([(66, 32), (66, 46)], 6); a.dot(66, 53, 3.5)
    a.save('badge-printer')


if __name__ == '__main__':
    printer()
    home_time()
    soup()
    shredder()
    stamp_duty()
    paper_ball()
    vending()
    water_cooler()
    pencils()
    chair_sprint()
    title(); clock(); breakroom(); office(); badges()
    lobby(); hat_trick(); badges_9am()
    glass_mug(); coworkers(); coffee_bar(); startles(); badges_10am()
    sheet([pot(d) for d in range(0, 86, 5)], 'pot')
    sheet([runner(p) for p in ('run1', 'run2', 'run3', 'run4', 'jump', 'dive', 'trip', 'stand')], 'runner')
    fr = []
    for p in ('idle', 'tense', 'cheer', 'shock'):
        a = Art(110, 140); hero(a, p); fr.append(a)
    sheet(fr, 'hero')
    sheet([thrower(p) for p in ('windup', 'throw', 'watch')], 'thrower')
    sheet([plane(d) for d in range(-90, 91, 10)], 'plane')
    sheet([burrito(i) for i in range(8)], 'burrito')
    sheet([medal(i) for i in range(4)], 'medal')
    bitmap_font('tiny', 'jersey-15', 15)
    bitmap_font('small', 'jersey-20', 20)
    bitmap_font('body', 'jersey-25', 25)
    bitmap_font('big', 'lilita-one', 44)
    bitmap_font('sign', 'lilita-one', 22)
