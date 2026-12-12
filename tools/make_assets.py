"""Генерує весь піксель-арт (PNG) і звуки (WAV) для гри.

Запуск:  python tools/make_assets.py
Можна змінювати спрайти прямо тут (рядки з літерами = пікселі) і перезапускати.
Або відкрити PNG з папки assets в Aseprite / LibreSprite і малювати вручну.
"""
import math
import sys
import os
import random
import struct
import wave
import zlib

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
os.makedirs(os.path.join(ROOT, "sfx"), exist_ok=True)

# Палітра (літера -> колір)
PAL = {
    ".": None,
    "k": "#1b1b2a",  # контур
    "g": "#8b9bb4",  # сірий метал
    "l": "#c0cbdc",  # світлий метал
    "d": "#5a6988",  # темний метал
    "b": "#3a4466",
    "e": "#2ce8f5",  # очі / екран
    "o": "#e4793a",  # іржа / помаранчевий
    "p": "#a5543a",  # темна іржа
    "y": "#feae34",  # жовтий
    "r": "#e43b44",  # червоний
    "G": "#3ec94a",  # зелений
    "L": "#73ef68",  # світло-зелений
    "D": "#1e7a3a",  # темно-зелений
    "w": "#ffffff",
}


def rgba(c, a=255):
    if c is None:
        return (0, 0, 0, 0)
    c = c.lstrip("#")
    return (int(c[0:2], 16), int(c[2:4], 16), int(c[4:6], 16), a)


class Img:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.px = [[(0, 0, 0, 0)] * w for _ in range(h)]

    def set(self, x, y, c, a=255):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[y][x] = rgba(c, a) if isinstance(c, str) else c

    def rect(self, x, y, w, h, c):
        for yy in range(y, y + h):
            for xx in range(x, x + w):
                self.set(xx, yy, c)

    def blit(self, rows, ox=0, oy=0):
        for y, row in enumerate(rows):
            for x, ch in enumerate(row):
                if PAL.get(ch):
                    self.set(ox + x, oy + y, PAL[ch])

    def save(self, name):
        raw = b"".join(b"\x00" + b"".join(bytes(p) for p in row) for row in self.px)

        def chunk(t, data):
            c = t + data
            return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)

        png = b"\x89PNG\r\n\x1a\n"
        png += chunk(b"IHDR", struct.pack(">IIBBBBB", self.w, self.h, 8, 6, 0, 0, 0))
        png += chunk(b"IDAT", zlib.compress(raw, 9))
        png += chunk(b"IEND", b"")
        with open(os.path.join(ROOT, name), "wb") as f:
            f.write(png)


# ---------------------------------------------------------------- Робот (16x18)
ROBOT_BASE = [
    "..........y.....",
    "..........k.....",
    "...kkkkkkkkkk...",
    "..kllllllllllk..",
    "..klkkkkkkkkgk..",
    "..klkkeekeekgk..",
    "..klkkeekeekgk..",
    "..klkkkkkkkkgk..",
    "..kgggggggggdk..",
    "...kkkkkkkkkk...",
    "..kkdlllllllkk..",
    ".kokdlllyllldkok",
    ".kokdllllllldkok",
    "..kkdgggggggdkk.",
    "...kdddddddddk..",
    "..kkkkkkkkkkkk..",
    "..kdkdkdkdkdkdk.",
    "...kkkkkkkkkkk..",
]
TREAD_A = "..kdkdkdkdkdkdk."
TREAD_B = "..kkdkdkdkdkdkk."
for r in ROBOT_BASE:
    assert len(r) == 16, r


def robot_frame(tread, antenna="y", blink=False):
    f = list(ROBOT_BASE)
    f[0] = ".........." + antenna + "....."
    f[16] = tread
    if blink:
        f[5] = f[6] = "..klkkkkkkkkgk.."
    return f


robot = Img(16 * 5, 18)
robot.blit(robot_frame(TREAD_A), 0)                 # 0: стоїть
robot.blit(robot_frame(TREAD_A), 16)                # 1: крок A
robot.blit(robot_frame(TREAD_B), 32)                # 2: крок B
robot.blit(robot_frame(TREAD_A, antenna="e"), 48)   # 3: у повітрі
robot.blit(robot_frame(TREAD_A, blink=True), 64)    # 4: моргає
robot.save("robot.png")

# ---------------------------------------------------------------- Іржавий жук
BUG = [
    "...kkkkkk...",
    "..kooooook..",
    ".kooyoooook.",
    ".kpooooooork",
    "kkkkkkkkkkkk",
]
bug = Img(24, 6)
bug.blit(BUG + [".k..k..k..k."], 0)
bug.blit(BUG + ["k..k..k..k.."], 12)
bug.save("bug.png")

# ---------------------------------------------------------------- Гайка
Img_bolt = Img(8, 8)
Img_bolt.blit([
    "..kkkk..",
    ".kyyyyk.",
    "kyykkyyk",
    "kyk..kyk",
    "kyk..kyk",
    "kyykkyyk",
    ".kooook.",
    "..kkkk..",
])
Img_bolt.save("bolt.png")

# ---------------------------------------------------------------- Чип подвійного стрибка
chip = Img(12, 12)
chip.blit([
    "..y.y.y.y...",
    ".kkkkkkkkk..",
    "ykGGGGGGGky.",
    ".kGLLGGGGk..",
    "ykGLkkkkGky.",
    ".kGGkeekGk..",
    "ykGGkeekGky.",
    ".kGGkkkkGk..",
    "ykGGGGGGGky.",
    ".kkkkkkkkk..",
    "..y.y.y.y...",
    "............",
])
chip.save("chip.png")

# ---------------------------------------------------------------- Серце для HUD
heart = Img(14, 6)
H1 = [".kk.kk.", "krrkrrk", "krrrrrk", ".krrrk.", "..krk..", "...k..."]
H0 = [".kk.kk.", "kbbkbbk", "kbbbbbk", ".kbbbk.", "..kbk..", "...k..."]
heart.blit(H1, 0)
heart.blit(H0, 7)
heart.save("heart.png")

# ---------------------------------------------------------------- Термінал (2 кадри)
term = Img(32, 24)
for f in range(2):
    ox = f * 16
    term.rect(ox, 0, 16, 24, PAL["k"])
    term.rect(ox + 1, 1, 14, 22, PAL["d"])
    term.rect(ox + 1, 1, 14, 1, PAL["g"])
    term.rect(ox + 2, 3, 12, 9, PAL["k"])
    term.rect(ox + 3, 4, 10, 7, "#10202a")
    term.rect(ox + 4, 5, 6, 1, PAL["e"])
    term.rect(ox + 4, 7, 4 if f == 0 else 7, 1, PAL["e"])
    if f == 0:
        term.rect(ox + 4, 9, 1, 1, PAL["e"])
    term.rect(ox + 2, 14, 12, 1, PAL["k"])
    for i in range(5):
        term.set(ox + 3 + i * 2, 16, PAL["y"] if (i + f) % 2 else PAL["l"])
        term.set(ox + 3 + i * 2, 18, PAL["l"])
    term.rect(ox + 2, 21, 12, 1, PAL["b"])
    term.set(ox + 13, 2, PAL["r"] if f else PAL["G"])
term.save("terminal.png")

# ---------------------------------------------------------------- Чекпоінт (вимкнений / увімкнений)
cp = Img(16, 24)
for f, lamp in enumerate(["r", "G"]):
    ox = f * 8
    cp.rect(ox + 3, 4, 2, 20, PAL["g"])
    cp.rect(ox + 3, 4, 1, 20, PAL["l"])
    cp.rect(ox + 1, 0, 6, 5, PAL["k"])
    cp.rect(ox + 2, 1, 4, 3, PAL[lamp])
    cp.set(ox + 2, 1, PAL["w"])
    cp.rect(ox + 1, 22, 6, 2, PAL["d"])
cp.save("checkpoint.png")

# ---------------------------------------------------------------- Тайли 16x16
random.seed(7)
tiles = Img(16 * 6, 16)
DIRT = "#3b2a33"
SCRAP = ["#5a6988", "#733e39", "#262b44", "#8b9bb4", "#4a3440"]


def dirt(ox):
    tiles.rect(ox, 0, 16, 16, DIRT)
    for _ in range(14):
        x, y = random.randrange(16), random.randrange(16)
        c = random.choice(SCRAP)
        tiles.set(ox + x, y, c)
        if random.random() < 0.5:
            tiles.set(ox + x + 1, y, c)


# (0,0) верх землі — металева плита
dirt(0)
tiles.rect(0, 0, 16, 1, PAL["g"])
tiles.rect(0, 1, 16, 3, PAL["d"])
tiles.rect(0, 4, 16, 1, "#262b44")
for x in (3, 12):
    tiles.set(x, 2, PAL["l"])
tiles.rect(7, 2, 3, 2, PAL["p"])
tiles.set(8, 1, PAL["o"])
# (1,0) земля всередині
dirt(16)
# (2,0) платформа-балка (тонка, можна застрибнути знизу)
ox = 32
tiles.rect(ox, 0, 16, 7, PAL["k"])
tiles.rect(ox, 1, 16, 2, PAL["o"])
tiles.rect(ox, 3, 16, 3, PAL["p"])
for i in range(4):
    tiles.set(ox + i * 4 + 1, 4 - (i % 2), PAL["k"])
    tiles.set(ox + i * 4 + 2, 3 + (i % 2), PAL["k"])
tiles.set(ox + 3, 1, PAL["y"])
tiles.set(ox + 12, 1, PAL["y"])
# (3,0) шипи
ox = 48
tiles.rect(ox, 14, 16, 2, PAL["d"])
for s in range(2):
    for i in range(8):
        h = (i + 1) * 2 if i < 4 else (8 - i) * 2
        h += 1
        x = ox + s * 8 + i
        tiles.rect(x, 14 - h, 1, h, PAL["l"] if i < 4 else PAL["g"])
        tiles.set(x, 14 - h, PAL["k"])
# (4,0) і (5,0) кислота, два кадри анімації
for f in range(2):
    ox = 64 + f * 16
    tiles.rect(ox, 3, 16, 13, PAL["D"])
    for i in range(16):
        top = 2 if math.sin((i + f * 4) * 0.8) > 0 else 3
        tiles.rect(ox + i, top, 1, 2, PAL["G"])
        tiles.set(ox + i, top, PAL["L"])
    for bx, by in ((3, 8), (10, 11), (6, 13)):
        tiles.set(ox + bx, by - f * 2, PAL["L"])
tiles.save("tiles.png")

# ---------------------------------------------------------------- Балка, що обвалюється (рівень 2)
crumble = Img(16, 7)
crumble.rect(0, 0, 16, 7, PAL["k"])
crumble.rect(0, 1, 16, 2, PAL["g"])
crumble.rect(0, 3, 16, 3, PAL["d"])
for x, y in ((4, 1), (5, 2), (5, 3), (6, 4), (11, 2), (10, 3), (11, 4), (12, 5)):
    crumble.set(x, y, PAL["k"])  # тріщини
crumble.set(2, 1, PAL["l"])
crumble.set(14, 1, PAL["l"])
crumble.set(8, 4, PAL["p"])
crumble.save("crumble.png")

# ---------------------------------------------------------------- Дрон-охоронець (рівень 2)
DRONE_BODY = [
    "....k..k....",
    "..kkkkkkkk..",
    ".kddddddddk.",
    ".kdkkrrkkdk.",
    ".kddddddddk.",
    "..kkkkkkkk..",
    "...k....k...",
]
drone = Img(24, 8)
drone.blit(["kkkk....kkkk"] + DRONE_BODY, 0)
drone.blit([".kk......kk."] + DRONE_BODY, 12)
drone.save("drone.png")

# ---------------------------------------------------------------- Фони 320x180
W, H = 320, 180
BAYER = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
SKY = ["#1a1c2c", "#29203f", "#3b2450", "#5d275d", "#8a3460", "#b13e53", "#d9644f"]

sky = Img(W, H)
for y in range(H):
    t = y / (H - 1) * (len(SKY) - 1)
    i = min(int(t), len(SKY) - 2)
    frac = t - i
    for x in range(W):
        c = SKY[i + 1] if frac * 16 > BAYER[y % 4][x % 4] else SKY[i]
        sky.set(x, y, c)
random.seed(3)
for _ in range(60):
    x, y = random.randrange(W), random.randrange(80)
    sky.set(x, y, "#ffffff" if random.random() < 0.3 else "#94b0c2")
cx, cy, r = 250, 34, 12
for y in range(cy - r, cy + r + 1):
    for x in range(cx - r, cx + r + 1):
        if (x - cx) ** 2 + (y - cy) ** 2 <= r * r:
            sky.set(x, y, "#f4f4f4" if (x - cx + 3) ** 2 + (y - cy + 3) ** 2 < 70 else "#c0cbdc")
for x, y in ((246, 30), (254, 38), (251, 28)):
    sky.set(x, y, "#94b0c2")
sky.save("sky.png")


def skyline(name, base, a1, a2, color, top_color, seed, extras):
    random.seed(seed)
    img = Img(W, H)
    noise = [random.randint(0, 3) * 2 for _ in range(W // 4)]
    for x in range(W):
        h = base + a1 * math.sin(2 * math.pi * x * 2 / W) + a2 * math.sin(2 * math.pi * x * 5 / W + 1)
        h = int(h) + noise[x // 4]
        img.rect(x, H - h, 1, h, color)
        img.set(x, H - h, top_color)
    extras(img, color)
    img.save(name)


def far_extras(img, c):
    # силует підйомного крана
    img.rect(70, 70, 3, 60, c)
    img.rect(40, 70, 70, 3, c)
    img.rect(48, 73, 1, 18, c)
    img.rect(45, 91, 7, 4, c)
    img.set(40, 69, "#e43b44")
    img.set(109, 69, "#e43b44")


def near_extras(img, c):
    for x0 in (30, 140, 250):
        # стара машина
        y0 = 150
        img.rect(x0, y0, 34, 9, c)
        img.rect(x0 + 7, y0 - 7, 18, 7, c)
        img.rect(x0 + 10, y0 - 5, 5, 4, "#5d275d")
        img.rect(x0 + 17, y0 - 5, 5, 4, "#5d275d")
    for x0 in (95, 200, 300):
        # шини
        for y in range(-5, 6):
            for x in range(-5, 6):
                d = x * x + y * y
                if d <= 25:
                    img.set(x0 + x, 152 + y, c if d > 6 else "#1a1c2c")


skyline("junk_far.png", 46, 10, 6, "#2b1d3a", "#3b2450", 11, far_extras)
skyline("junk_near.png", 26, 8, 4, "#3a2347", "#55305a", 12, near_extras)

# ---------------------------------------------------------------- Інтерфейс: рамки, кнопки, зірки
os.makedirs(os.path.join(ROOT, "..", "ui"), exist_ok=True)


def frame_img(size, fill, border, inner=None, light=None, shadow=None, fill_alpha=255):
    img = Img(size, size)
    n = size - 1
    for y in range(size):
        for x in range(size):
            edge = x == 0 or y == 0 or x == n or y == n
            corner = (x in (0, n)) and (y in (0, n))
            if corner:
                continue
            if edge:
                img.set(x, y, border)
            elif inner and (x == 1 or y == 1 or x == n - 1 or y == n - 1):
                img.set(x, y, inner)
            elif fill:
                img.set(x, y, fill, fill_alpha)
    if light:
        img.rect(2 if inner else 1, 1 if not inner else 2, size - (4 if inner else 2), 1, light)
    if shadow:
        img.rect(2 if inner else 1, n - (2 if inner else 1), size - (4 if inner else 2), 1, shadow)
    return img


def save_ui(img, name):
    img.save(os.path.join("..", "ui", name))


# панель повідомлень / вікон: темний фон, блакитна рамка
save_ui(frame_img(12, "#141424", "#1b1b2a", inner="#2ce8f5", fill_alpha=235), "panel.png")
# кнопки
save_ui(frame_img(10, "#3a4466", "#1b1b2a", light="#5a6988", shadow="#262b44"), "button_normal.png")
save_ui(frame_img(10, "#5a6988", "#feae34", light="#8b9bb4", shadow="#3a4466"), "button_hover.png")
save_ui(frame_img(10, "#262b44", "#feae34", light="#1b1b2a"), "button_pressed.png")
save_ui(frame_img(10, None, "#feae34"), "button_focus.png")   # рамка вибраної клавіатурою кнопки
save_ui(frame_img(10, "#1f2236", "#1b1b2a", light="#262b44"), "button_disabled.png")

STAR = [
    "....k....",
    "...kyk...",
    "kkkywykkk",
    "kyyyyyyyk",
    ".kyyyyyk.",
    "..kyyyk..",
    ".kyykyyk.",
    ".kyk.kyk.",
    ".kk...kk.",
]
star = Img(18, 9)
star.blit(STAR, 0)
star.blit([r.replace("y", "b").replace("w", "d") for r in STAR], 9)
save_ui(star, "star.png")


# ---------------------------------------------------------------- Мінісценки: фони і персонажі
# Доктор Ліра (16x24, 2 кадри: рот закритий / відкритий)
LIRA = [
    "......kkkk......",
    ".....krrrrk.....",
    "....krrrrrrk....",
    "....krSSSSSk....",
    "....krSeSeSk....",
    "....krSSSSSk....",
    "....krkSSSk.....",
    ".....kkSSkk.....",
    "....kwwwwwwk....",
    "...kwwlewwwwk...",
    "...kwwlwwwwwk...",
    "...kwklwwwwkwk..",
    "...kwklwwwwkwk..",
    "...kSklwwwwkSk..",
    "....kklwwwwkk...",
    "....kwwwwwwk....",
    "....kwwwwwwk....",
    "....kbbbbbbk....",
    "....kbbkkbbk....",
    "....kbbkkbbk....",
    "....kbbkkbbk....",
    "....kbbkkbbk....",
    "...kkkk..kkkk...",
    "................",
]
PAL["S"] = "#e8b796"
for r in LIRA:
    assert len(r) == 16, r
lira = Img(32, 24)
lira.blit(LIRA, 0)
talk = list(LIRA)
talk[6] = "....krkSkSk....."
lira.blit(talk, 16)
lira.save("lira.png")

blip = Img(3, 3)
blip.rect(0, 0, 3, 3, "#e43b44")
blip.set(1, 1, "#ffffff")
blip.save("blip.png")

hatch = Img(24, 6)
hatch.rect(0, 0, 24, 6, PAL["k"])
for i in range(0, 24, 4):
    hatch.rect(i, 0, 2, 1, PAL["y"])
hatch.rect(2, 1, 20, 5, "#05050a")
hatch.save("hatch.png")

# Директор Крон (16x24, 2 кадри: рот закритий / відкритий)
KRON = [
    "................",
    ".....kkkkkk.....",
    "....kllllllk....",
    "....klSSSSlk....",
    "....kSkSSkSk....",
    "....kSSSSSSk....",
    "....kSSkkSSk....",
    ".....kSSSSk.....",
    "....kkkwwkkk....",
    "...kbbbwrbbbk...",
    "...kbbbbrbbbk...",
    "...kbkbbrbbkbk..",
    "...kbkbbbbbkbk..",
    "...kSkbbbbbkSk..",
    "....kkbbbbbkk...",
    "....kbbbbbbk....",
    "....kddddddk....",
    "....kddkkddk....",
    "....kddkkddk....",
    "....kddkkddk....",
    "....kddkkddk....",
    "....kddkkddk....",
    "...kkkk..kkkk...",
    "................",
]
for r in KRON:
    assert len(r) == 16, r
kron = Img(32, 24)
kron.blit(KRON, 0)
talk = list(KRON)
talk[6] = "....kSkrrkSk...."
kron.blit(talk, 16)
kron.save("kron.png")


# Місто: дальні й ближні будинки (для рівнів 7-12 і мінісценок)
def city_layer(name, seed, base_h, var_h, color, roof, window, chance, lamps):
    random.seed(seed)
    img = Img(W, H)
    bx = 0
    while bx < W:
        bw = random.randint(18, 34)
        bh = base_h + random.randint(0, var_h)
        bw = min(bw, W - bx)
        img.rect(bx, H - bh, bw, bh, color)
        img.rect(bx, H - bh, bw, 1, roof)
        if random.random() < 0.3:                      # антена на даху
            img.rect(bx + bw // 2, H - bh - 6, 1, 6, color)
            img.set(bx + bw // 2, H - bh - 7, "#e43b44")
        for wy in range(H - bh + 4, H - 4, 6):
            for wx in range(bx + 3, bx + bw - 3, 5):
                if random.random() < chance:
                    img.rect(wx, wy, 2, 3, window)
        bx += bw + random.randint(0, 3)
    if lamps:
        for lx in range(20, W, 80):                    # вуличні ліхтарі
            img.rect(lx, H - 40, 1, 40, color)
            img.rect(lx, H - 40, 5, 1, color)
            img.rect(lx + 4, H - 39, 2, 1, "#feae34")
    img.save(name)


city_layer("city_far.png", 41, 60, 50, "#241c38", "#33284a", "#4a3b63", 0.5, False)
city_layer("city_near.png", 42, 25, 30, "#2f2244", "#45325e", "#feae34", 0.25, True)

# Кубок досягнень (12x12, 2 кадри: закрите / отримане)
CUP = [
    "............",
    ".kkkkkkkkkk.",
    "kAkHHHHHHkAk",
    "kAkHAAAAAkAk",
    ".kkHAAAAAkk.",
    "...kAAAAk...",
    "....kAAk....",
    "....kAAk....",
    "....kAAk....",
    "...kAAAAk...",
    "...kkkkkk...",
    "............",
]
cup = Img(24, 12)
for frame, (body, light) in enumerate((("#5a6988", "#8b9bb4"), ("#feae34", "#fff3a0"))):
    for y, row in enumerate(CUP):
        for x, ch in enumerate(row):
            c = {"k": PAL["k"], "A": body, "H": light}.get(ch)
            if c:
                cup.set(frame * 12 + x, y, c)
cup.save("trophy.png")

# Лабораторія корпорації
random.seed(21)
lab = Img(W, H)
lab.rect(0, 0, W, 140, "#1a1c2c")
for x in range(0, W, 40):
    lab.rect(x, 0, 1, 140, "#262b44")
lab.rect(0, 140, W, 40, "#262b44")
for x in range(0, W, 24):
    lab.rect(x, 140, 1, 40, "#3a4466")
lab.rect(0, 140, W, 1, "#3a4466")
for mx in (30, 120, 230):           # великі монітори з графіками
    lab.rect(mx, 28, 64, 44, PAL["k"])
    lab.rect(mx + 2, 30, 60, 40, "#10202a")
    yv = 55
    for i in range(56):
        yv = max(34, min(66, yv + random.choice((-2, -1, 0, 1, 2))))
        lab.set(mx + 4 + i, yv, PAL["e"])
    lab.rect(mx + 4, 32, 20, 1, PAL["G"])
for y in range(5):                  # логотип «Горизонт» (сонце над лінією)
    w2 = int((25 - (y - 4) ** 2 * 1.5) ** 0.5 * 2) if 25 - (y - 4) ** 2 * 1.5 > 0 else 0
    lab.rect(160 - w2, 10 + y, 2 * w2, 1, PAL["y"])
lab.rect(146, 15, 28, 1, PAL["o"])
lab.rect(168, 132, 64, 3, PAL["g"])  # стіл
lab.rect(168, 135, 64, 1, PAL["k"])
lab.rect(172, 136, 3, 4, PAL["d"])
lab.rect(225, 136, 3, 4, PAL["d"])
for x in range(180, 300):           # кабель на підлозі
    lab.set(x, 150 + int(3 * math.sin(x * 0.08)), "#1b1b2a")
lab.save("lab.png")

# Кабінет у Вежі «Горизонт»
random.seed(5)
tower = Img(W, H)
tower.rect(0, 0, W, 140, "#1a1c2c")
tower.rect(40, 14, 260, 108, "#29203f")             # нічне небо у вікні
for y in range(14, 122):
    if y > 70:
        tower.rect(40, y, 260, 1, "#3b2450" if y < 100 else "#5d275d")
for _ in range(40):
    tower.set(random.randrange(42, 298), random.randrange(16, 60), "#94b0c2")
bx = 42
while bx < 298:                                      # будинки з вогниками
    bw = random.randint(12, 26)
    bh = random.randint(25, 70)
    tower.rect(bx, 122 - bh, bw, bh, "#151726")
    for wy in range(122 - bh + 3, 120, 5):
        for wx in range(bx + 2, bx + bw - 2, 4):
            if random.random() < 0.35:
                tower.set(wx, wy, "#feae34")
    bx += bw + random.randint(1, 4)
for x in (40, 126, 212, 298):                        # рама вікна
    tower.rect(x - 1, 12, 3, 112, "#3a4466")
tower.rect(38, 12, 263, 3, "#3a4466")
tower.rect(38, 121, 263, 3, "#3a4466")
tower.rect(0, 140, W, 40, "#262b44")
tower.rect(0, 140, W, 1, "#3a4466")
tower.rect(30, 118, 80, 3, PAL["g"])                 # стіл і монітор
tower.rect(30, 121, 80, 1, PAL["k"])
tower.rect(34, 122, 3, 18, PAL["d"])
tower.rect(103, 122, 3, 18, PAL["d"])
tower.rect(52, 92, 40, 26, PAL["k"])
tower.rect(54, 94, 36, 22, "#10202a")
for gx in range(56, 90, 6):
    tower.rect(gx, 95, 1, 20, "#1e3a2a")
for gy in range(96, 116, 6):
    tower.rect(55, gy, 34, 1, "#1e3a2a")
tower.save("tower.png")


# ================================================================ Частина 2: боси, механізми, Ядро

# Великий дрон-сторож (бос рівня 6), 40x20, 2 кадри (гвинти)
BIG_DRONE = [
    "........................................",
    "........................................",
    "..........k..................k..........",
    "......kkkkkkkkkkkkkkkkkkkkkkkkkkkk......",
    ".....kddddddddddddddddddddddddddddk.....",
    "....kddllllllllllllllllllllllllllddk....",
    "...kddlkkkkkkkkkkkkkkkkkkkkkkkkkklddk...",
    "...kdlkbbbbbbbbbbkkkkbbbbbbbbbbbbkldk...",
    "...kdlkbbbbbbbbbkrrrrkbbbbbbbbbbbkldk...",
    "...kdlkbbbbbbbbkrrwrrrkbbbbbbbbbbkldk...",
    "...kdlkbbbbbbbbkrrrrrrkbbbbbbbbbbkldk...",
    "...kdlkbbbbbbbbbkrrrrkbbbbbbbbbbbkldk...",
    "...kddlkkkkkkkkkkkkkkkkkkkkkkkkkklddk...",
    "....kddddddddddddddddddddddddddddddk....",
    ".....kkkkkkkkkkkkkkkkkkkkkkkkkkkkkk.....",
    "........kdk..................kdk........",
    "........kok..................kok........",
    "........kkk..................kkk........",
    "........................................",
    "........................................",
]
for r in BIG_DRONE:
    assert len(r) == 40, r
big = Img(80, 20)
for fr, props in enumerate(("kkkkkkkkkkk..........kkkkkkkkkkk", "....kkk..................kkk....")):
    rows = list(BIG_DRONE)
    rows[1] = "...." + props + "...."
    big.blit(rows, fr * 40)
big.save("boss_drone.png")

# Мех директора Крона (боси рівнів 12 і 18), 32x32, 3 кадри: крок A, крок B, удар
MECH = [
    "................................",
    "...........kkkkkkkkkk...........",
    "..........kwwwwwwwwwwk..........",
    ".........kwwkkkkkkkkwwk.........",
    ".........kwkllllllllkwk.........",
    ".........kwklSSSSSSlkwk.........",
    ".........kwkSkSSSSkSkwk.........",
    ".........kwkSSSkkSSSkwk.........",
    "..........kkkkkkkkkkkk..........",
    ".....kkkkkkddddddddddkkkkkk.....",
    "....kggggkddddddddddddkggggk....",
    "....kglggkdrrrrrrrrrrdkgglgk....",
    "....kggggkddddddddddddkggggk....",
    "....kkkkkkdyyyyyyyyyydkkkkkk....",
    ".....kddkkddddddddddddkkddk.....",
    ".....kddk.kddddddddddk.kddk.....",
    ".....kddk.kdddddddddk..kddk.....",
    "....kkookk.kkkkkkkkkk.kkookk....",
    "....koeeok..kddddddk..koeeok....",
    "....kkkkkk..kddddddk..kkkkkk....",
    "...........kkkkkkkkkk...........",
    "..........kddk....kddk..........",
    "..........kddk....kddk..........",
    "..........kddk....kddk..........",
    "..........kddk....kddk..........",
    ".........kdddk....kdddk.........",
    ".........kdddk....kdddk.........",
    ".........kdddk....kdddk.........",
    "........kggggk....kggggk........",
    ".......kggggggk..kggggggk.......",
    ".......kkkkkkkk..kkkkkkkk.......",
    "................................",
]
for r in MECH:
    assert len(r) == 32, r
mech = Img(96, 32)
mech.blit(MECH, 0)
stepb = list(MECH)
for y in range(21, 31):
    stepb[y] = MECH[y][2:] + ".."           # ноги зміщені — крок
mech.blit(stepb, 32)
hit = [r.replace("r", "y").replace("S", "w") for r in MECH]
mech.blit(hit, 64)
mech.save("boss_mech.png")

# Бомба дрона (6x6) і лазерний постріл меха (8x3)
bomb = Img(6, 6)
bomb.blit(["..kk..", ".kddk.", "kdddrk", "kddddk", ".kddk.", "..kk.."])
bomb.save("bomb.png")
shot = Img(8, 3)
shot.blit(["..rrrr..", "rrwwwwrr", "..rrrr.."])
shot.save("shot.png")

# Бластер робота (8x5) і його заряд (6x3) — для боїв із босами
blaster = Img(8, 5)
blaster.blit(["..kkkk..", "kkddddkk", "kdlllllk", "kkdkkkkk", ".kk....."])
blaster.save("blaster.png")
pshot = Img(6, 3)
pshot.blit([".eeee.", "eewwee", ".eeee."])
pshot.save("player_shot.png")

# Рухома платформа 32x8
mplat = Img(32, 8)
mplat.rect(0, 0, 32, 6, PAL["k"])
mplat.rect(1, 1, 30, 4, PAL["g"])
mplat.rect(1, 1, 30, 1, PAL["l"])
for x in range(3, 30, 6):
    mplat.set(x, 3, PAL["d"])
mplat.rect(13, 6, 6, 2, PAL["k"])
mplat.set(15, 6, PAL["y"])
mplat.set(16, 6, PAL["y"])
mplat.save("platform.png")

# Лазерний випромінювач (16x6, 2 кадри: вимкнено / увімкнено)
emit = Img(32, 6)
for fr, c in enumerate(("#5a6988", "#e43b44")):
    ox = fr * 16
    emit.rect(ox + 1, 0, 14, 4, PAL["k"])
    emit.rect(ox + 2, 1, 12, 2, PAL["d"])
    emit.rect(ox + 6, 4, 4, 2, PAL["k"])
    emit.rect(ox + 7, 4, 2, 2, c)
emit.save("laser.png")

# Кнопка-вимикач на підлозі (16x6, 2 кадри: не натиснута / натиснута)
sw = Img(32, 6)
sw.rect(1, 3, 14, 3, PAL["k"])
sw.rect(2, 4, 12, 1, PAL["d"])
sw.rect(4, 0, 8, 3, PAL["k"])
sw.rect(5, 1, 6, 2, PAL["r"])
sw.rect(17, 3, 14, 3, PAL["k"])
sw.rect(18, 4, 12, 1, PAL["d"])
sw.rect(20, 2, 8, 1, PAL["k"])
sw.rect(21, 2, 6, 1, PAL["G"])
sw.save("switch.png")

# Деталь R-0A (12x12): стара голова-плата з блакитним вогником
part = Img(12, 12)
part.blit([
    "....kkkk....",
    "..kkddddkk..",
    ".kdgggggggk.",
    ".kgkkkkkkgk.",
    "kdgkeekeekgk"[:12],
    ".kgkeekeekg.",
    ".kgkkkkkkgk.",
    ".kdggggggdk.",
    "..kkdkkdkk..",
    "...kdk.kdk..",
    "...kkk.kkk..",
    "............",
])
part.save("part.png")

# Ворота (16x16): жовто-чорні смуги
gate = Img(16, 16)
gate.rect(0, 0, 16, 16, PAL["k"])
for y in range(1, 15):
    for x in range(1, 15):
        gate.set(x, y, PAL["y"] if ((x + y) // 4) % 2 == 0 else "#262b44")
gate.rect(0, 7, 16, 2, PAL["k"])
gate.save("gate.png")

# Іконки модулів для майстерні (12x12, 4 кадри: броня, магніт, ривок, щаслива гайка)
mods = Img(48, 12)
mods.blit([
    "............",
    "..kkk..kkk..",
    ".krrrkkrrrk.",
    ".krwrrrrrrk.",
    ".krrrrrrrrk.",
    ".kllllllllk.",
    ".kgggggggk..",
    "..kgggggk...",
    "...kgggk....",
    "....kgk.....",
    ".....k......",
    "............",
], 0)
mods.blit([
    "............",
    "..kkk..kkk..",
    ".krrk..klrk.",
    ".krrk..klrk.",
    ".krrk..klrk.",
    ".krrk..klrk.",
    ".krrkkkklrk.",
    ".krrrrrrrrk.",
    "..krrrrrrk..",
    "...kkkkkk...",
    "....e..e....",
    "...e....e...",
], 12)
mods.blit([
    "............",
    "....kkkk....",
    "...keeeek...",
    "e.keeeeeek..",
    "..keekkeek..",
    "ee.keeeek...",
    "...kkllkk...",
    "e..klllk....",
    "...kllllkk..",
    "..kkkkkkkkk.",
    "..kdkdkdkk..",
    "............",
], 24)
mods.blit([
    "............",
    "...kkkk.....",
    "..kyyyyk....",
    ".kyykkyyk...",
    ".kykkkkykkk.",
    ".kyykkykyyyk",
    "..kyyyykyyk.",
    "...kkkkyyk..",
    "......kkk...",
    ".w..........",
    "w.w.........",
    ".w..........",
], 36)
mods.save("modules.png")


# Ядро «Горизонту» (фон частини 2): глибина, серверні шафи, труби
def tech_back():
    img = Img(W, H)
    cols = ["#0c0d18", "#141627", "#1b1d33", "#232542"]
    for y in range(H):
        t = y / (H - 1) * (len(cols) - 1)
        i = min(int(t), len(cols) - 2)
        frac = t - i
        for x in range(W):
            img.set(x, y, cols[i + 1] if frac * 16 > BAYER[y % 4][x % 4] else cols[i])
    random.seed(77)
    for x in range(0, W, 40):                        # далекі колони
        img.rect(x + 10, 0, 6, H, "#10111f")
        for y in range(8, H, 24):
            img.set(x + 12, y, "#2ce8f5")
    img.save("tech_back.png")


def tech_far():
    random.seed(78)
    img = Img(W, H)
    x = 4
    while x < W - 20:                                # серверні шафи з лампочками
        w = 22
        h = random.randint(70, 120)
        img.rect(x, H - h, w, h, "#1c1e34")
        img.rect(x, H - h, w, 1, "#2c2f4f")
        for yy in range(H - h + 6, H - 6, 7):
            img.rect(x + 3, yy, w - 6, 4, "#151628")
            for k in range(3):
                if random.random() < 0.6:
                    img.rect(x + 5 + k * 5, yy + 1, 2, 2, "#feae34" if random.random() < 0.5 else "#4a3b63")
            if random.random() < 0.3:
                img.set(x + w - 5, yy + 2, "#e43b44")
        x += w + random.randint(6, 14)
    img.save("tech_far.png")


def tech_near():
    random.seed(79)
    img = Img(W, H)
    c = "#262842"
    for y0 in (40, 58):                              # труби під стелею
        img.rect(0, y0, W, 5, c)
        img.rect(0, y0, W, 1, "#353860")
        for x in range(10, W, 46):
            img.rect(x, y0 - 1, 4, 7, "#1b1c30")
    for x0 in (60, 190, 290):                        # вертикальні труби з вентилями
        img.rect(x0, 63, 5, H - 63, c)
        img.rect(x0 - 3, 110, 11, 3, "#1b1c30")
        img.set(x0 + 2, 104, "#e43b44")
    for x0 in range(0, W, 8):                        # перила мостика
        img.rect(x0, 140, 1, 20, c)
    img.rect(0, 140, W, 2, c)
    img.rect(0, 160, W, 20, c)
    img.save("tech_near.png")


tech_back()
tech_far()
tech_near()

# ---------------------------------------------------------------- Звуки
sys.stdout.reconfigure(encoding="utf-8")
RATE = 22050


def sfx(name, parts, vol=0.25):
    """parts: список (частота_від, частота_до, тривалість, форма)."""
    data = []
    for f0, f1, dur, shape in parts:
        n = int(RATE * dur)
        phase = 0.0
        for i in range(n):
            t = i / n
            f = f0 * (f1 / f0) ** t
            phase += f / RATE
            if shape == "square":
                s = 1.0 if (phase % 1) < 0.5 else -1.0
            elif shape == "tri":
                s = 4 * abs((phase % 1) - 0.5) - 1
            else:  # noise
                s = random.uniform(-1, 1)
            env = (1 - t) ** 1.5
            data.append(int(max(-1, min(1, s * env * vol)) * 32767))
    with wave.open(os.path.join(ROOT, "sfx", name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(b"".join(struct.pack("<h", v) for v in data))


sfx("jump", [(260, 620, 0.12, "square")], 0.18)
sfx("djump", [(500, 1100, 0.14, "square")], 0.18)
sfx("pickup", [(880, 880, 0.05, "square"), (1320, 1320, 0.09, "square")], 0.15)
sfx("hurt", [(300, 60, 0.25, "noise")], 0.35)
sfx("stomp", [(180, 420, 0.1, "tri"), (420, 900, 0.08, "square")], 0.25)
sfx("checkpoint", [(523, 523, 0.08, "square"), (784, 784, 0.15, "square")], 0.15)
sfx("chip", [(392, 392, 0.08, "square"), (523, 523, 0.08, "square"), (659, 659, 0.08, "square"), (1046, 1046, 0.25, "square")], 0.15)
sfx("win", [(523, 523, 0.12, "tri"), (659, 659, 0.12, "tri"), (784, 784, 0.12, "tri"), (1046, 1046, 0.4, "tri")], 0.35)
sfx("explode", [(400, 40, 0.4, "noise")], 0.35)
sfx("crumble", [(120, 60, 0.3, "noise")], 0.2)
sfx("click", [(700, 900, 0.04, "square")], 0.12)
sfx("type", [(620, 620, 0.025, "square")], 0.07)       # «голос» тексту, буква за буквою
sfx("achievement", [(659, 659, 0.07, "square"), (784, 784, 0.07, "square"), (988, 988, 0.07, "square"),
                    (1318, 1318, 0.3, "tri")], 0.16)

sfx("boss_hit", [(220, 90, 0.18, "square"), (300, 40, 0.25, "noise")], 0.3)
sfx("boss_down", [(600, 60, 0.9, "noise")], 0.4)
sfx("laser", [(1400, 500, 0.12, "square")], 0.1)
sfx("bomb", [(250, 40, 0.3, "noise")], 0.3)
sfx("switch", [(330, 330, 0.05, "square"), (660, 660, 0.1, "square")], 0.15)
sfx("gate", [(90, 60, 0.45, "noise")], 0.25)
sfx("buy", [(784, 784, 0.06, "square"), (1046, 1046, 0.06, "square"), (1568, 1568, 0.2, "square")], 0.15)
sfx("dash", [(900, 300, 0.12, "noise")], 0.22)
sfx("error", [(180, 160, 0.15, "square")], 0.15)
sfx("secret", [(392, 392, 0.09, "tri"), (523, 523, 0.09, "tri"), (740, 740, 0.09, "tri"), (988, 988, 0.3, "tri")], 0.3)

# Бластер: постріл і влучання заряду в боса
sfx("shoot", [(1700, 600, 0.08, "square")], 0.08)
sfx("boss_zap", [(700, 250, 0.05, "square"), (500, 120, 0.08, "noise")], 0.2)

print("Готово: assets/*.png і assets/sfx/*.wav")
