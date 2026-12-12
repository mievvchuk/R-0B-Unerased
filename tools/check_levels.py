"""Перевірка рівнів: чи можна дійти від старту (P) до термінала (T) і зібрати всі гайки.

Запуск:  python tools/check_levels.py

Рухомі платформи (M, V) рахуються як балки на всьому шляху, ворота — як відчинені.
Модель руху спрощена й обережна (робот насправді стрибає трохи далі):
  - звичайний стрибок: до 2 тайлів угору, через яму до 3 тайлів;
  - подвійний стрибок (з рівня 2): до 4 тайлів угору, через яму до 4 тайлів.
"""
import os
import re
import sys
from collections import deque

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
SOLID = "#"
FLOORS = "#=x"


def load_levels():
    src = open(os.path.join(ROOT, "scripts", "level.gd"), encoding="utf-8").read()
    levels = []
    for m in re.finditer(r'"map":\s*\[(.*?)\]', src, re.S):
        levels.append(re.findall(r'"([^"]*)"', m.group(1)))
    return levels


def reach(dy, dj):
    """Наскільки далеко вбік можна стрибнути при підйомі на dy тайлів (dy < 0 — падіння)."""
    if dj:
        table = {4: 2, 3: 3, 2: 4, 1: 4, 0: 5}
        return table.get(dy, -1) if dy >= 0 else min(5 - dy, 8)
    table = {2: 3, 1: 3, 0: 4}
    return table.get(dy, -1) if dy >= 0 else min(4 - dy, 6)


def flatten(rows):
    """Механізми частини 2 → прості тайли для перевірки.
    M (їде вправо на 3) і V (їде вгору на 3) — як балки «=» на всьому шляху;
    лазери, кнопки, ворота, бос і фальшиві стіни (H) — як порожнеча (ворота відчиняються кнопкою)."""
    grid = [list(r) for r in rows]
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in "LSGBH":
                grid[y][x] = "."
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            cells = []
            if c == "M":
                cells = [(x + k, y) for k in range(5)]
            elif c == "V":
                cells = [(x + k, y - d) for k in range(2) for d in range(4)]
            for cx, cy in cells:
                if 0 <= cy < len(grid) and 0 <= cx < len(grid[0]) and grid[cy][cx] in ".MV":
                    grid[cy][cx] = "="
    return ["".join(r) for r in grid]


def check(rows, dj, name):
    rows = flatten(rows)
    h, w = len(rows), len(rows[0])
    problems = []
    for i, r in enumerate(rows):
        if len(r) != w:
            problems.append(f"рядок {i}: довжина {len(r)}, а має бути {w}")
    if problems:
        return problems

    def at(x, y):
        if 0 <= x < w and 0 <= y < h:
            return rows[y][x]
        return SOLID

    def standable(x, y):
        c = at(x, y)
        return c not in "#^~=x" and y + 1 < h and at(x, y + 1) in FLOORS and at(x, y - 1) != SOLID

    def clear(x1, y1, x2, y2):
        top = min(y1, y2) - 1
        # підйом у своїй колонці
        for y in range(top, y1 + 1):
            if at(x1, y) == SOLID:
                return False
        step = 1 if x2 > x1 else -1
        for x in range(x1 + step, x2 + step, step) if x2 != x1 else []:
            for y in (top, top + 1):
                if at(x, y) == SOLID:
                    return False
            # спуск у колонці приземлення
            if x == x2:
                for y in range(top, y2 + 1):
                    if at(x, y) == SOLID:
                        return False
        return True

    start = goal = None
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c == "P":
                start = (x, y)
            elif c == "T":
                goal = (x, y)
    if not start or not goal:
        return ["немає P або T"]

    cells = [(x, y) for y in range(h) for x in range(w) if standable(x, y)]

    jumps = []   # усі стрибки, які вдалося зробити (гайки над ямами збираються в польоті)

    def can_get(x, y, chip):
        up = 3 if chip else 2
        if any(abs(sx - x) <= 1 and 0 <= sy - y <= up for sx, sy in seen):
            return True
        return any(min(x1, x2) <= x <= max(x1, x2) and min(y1, y2) - up <= y <= max(y1, y2)
                   for x1, y1, x2, y2 in jumps)

    seen = {start}
    has_chip = dj
    q = deque([start])
    while True:
        while q:
            x, y = q.popleft()
            for nx, ny in cells:
                if (nx, ny) in seen:
                    continue
                dx, dy = abs(nx - x), y - ny
                if dx <= reach(dy, has_chip) and clear(x, y, nx, ny):
                    if dx > 1:
                        jumps.append((x, y, nx, ny))
                    seen.add((nx, ny))
                    q.append((nx, ny))
        # чип подвійного стрибка знайдено — шукаємо далі вже з ним
        chip = next(((x, y) for y, r in enumerate(rows) for x, c in enumerate(r) if c == "D"), None)
        if has_chip or not chip or not can_get(*chip, False):
            break
        has_chip = True
        q.extend(seen)

    if goal not in seen:
        far = max(seen)[0]
        problems.append(f"термінал недосяжний (найдальше дійшли до x={far})")
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in "oCDR" and not can_get(x, y, has_chip):
                problems.append(f"«{c}» у ({x},{y}) не дістати")
    return problems


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    ok = True
    for i, rows in enumerate(load_levels()):
        problems = check(rows, i > 0, i + 1)
        bolts = sum(r.count("o") for r in rows)
        status = "OK" if not problems else "ПРОБЛЕМИ"
        print(f"Рівень {i + 1:2}: {len(rows[0])}x{len(rows)}, гайок {bolts:2} — {status}")
        for p in problems:
            print("     ", p)
        ok = ok and not problems
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
