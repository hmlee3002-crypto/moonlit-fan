"""Moonlit Fan — an animated folding fan drawn with numbers and punctuation."""
import argparse
import math
import os
from functools import lru_cache
from pathlib import Path
import subprocess
import sys
import time

os.environ.setdefault("PYGAME_HIDE_SUPPORT_PROMPT", "1")
import numpy as np
import pygame


WIDTH, HEIGHT = 1000, 720
COLS, ROWS = 172, 78
SECONDS = 4.2
FACES = 30
SPREAD = 1.36
HINGE = np.array([500.0, 568.0])
INNER, OUTER = 207, 430
BACKGROUND = (16, 15, 22)
BAMBOO = (215, 173, 117)
SILK = (218, 131, 153)
PRINT = Path(__file__).resolve().parent / "assets" / "moon-print.png"

# Sample each text cell four times before choosing a character.
SAMPLE_SIZE = (COLS * 2, ROWS * 2)
SCALE = np.array(SAMPLE_SIZE) / [WIDTH, HEIGHT]


def ray(u, radius, opening):
    angle = SPREAD * (2 * u - 1) * (0.025 + 0.975 * opening)
    depth = math.cos(u * FACES * math.pi) * (20 - 13 * opening) * radius / OUTER
    yaw = -0.25 + 0.09 * opening
    x = radius * math.sin(angle)
    return HINGE + [x * math.cos(yaw) + depth * math.sin(yaw),
                    -radius * math.cos(angle) * math.cos(0.21)
                    - depth * math.sin(0.21) + x * 0.035]


def sample_point(point):
    return tuple(np.rint(point * SCALE).astype(int))


def reduced_motion():
    if sys.platform == "darwin":
        setting = subprocess.run(
            ["/usr/bin/defaults", "read", "com.apple.universalaccess", "reduceMotion"],
            capture_output=True, text=True, check=False)
        return setting.stdout.strip().lower() in {"1", "yes", "true"}
    return False


class Fan:
    def __init__(self):
        # Composite the flat print over blue-grey paper before mapping it to the folds.
        pigment = pygame.image.load(str(PRINT))
        paper = pygame.Surface(pigment.get_size())
        paper.fill((76, 99, 120))
        paper.blit(pigment, (0, 0))
        self.texture = pygame.surfarray.array3d(paper)
        menlo = Path("/System/Library/Fonts/Menlo.ttc")
        if sys.platform == "darwin" and menlo.exists():
            self.font_path = str(menlo)
        else:
            self.font_path = pygame.font.match_font("consolas,dejavusansmono,liberationmono,couriernew")
        self.font_size = 10
        self.font = pygame.font.Font(self.font_path, self.font_size)
        angles = np.linspace(-SPREAD, SPREAD, FACES + 1)
        self.flat_edges = OUTER * np.column_stack((np.sin(angles), -np.cos(angles)))

    def paint_paper(self, pixels, relief, edges, opening):
        """Map each visible face back into the same flat print about the hinge."""
        for face, (a, b) in enumerate(zip(edges[:-1], edges[1:])):
            vertices = HINGE + np.array([a, b, b * INNER / OUTER, a * INNER / OUTER])
            box = vertices * SCALE
            lo = np.maximum(0, np.floor(box.min(axis=0)).astype(int))
            hi = np.minimum(SAMPLE_SIZE, np.ceil(box.max(axis=0)).astype(int))
            det = a[0] * b[1] - b[0] * a[1]
            if abs(det) < 0.001 or np.any(hi <= lo):
                continue
            x = (np.arange(lo[0], hi[0])[:, None] + 0.5) / SCALE[0] - HINGE[0]
            y = (np.arange(lo[1], hi[1])[None, :] + 0.5) / SCALE[1] - HINGE[1]
            left = (x * b[1] - y * b[0]) / det
            right = (y * a[0] - x * a[1]) / det
            radius = left + right
            inside = (left >= 0) & (right >= 0) & (radius >= INNER / OUTER) & (radius <= 1)
            left, right = left[inside], right[inside]
            flat = (HINGE + left[:, None] * self.flat_edges[face]
                    + right[:, None] * self.flat_edges[face + 1]).astype(int)
            color = self.texture[flat[:, 0], flat[:, 1]].astype(float)
            across = (right / (left + right))[:, None]
            ridge = across if face % 2 else 1 - across
            highlight = np.array([8, 10, 12]) * ridge * (1 + 0.5 * (1 - opening))
            relief[lo[0]:hi[0], lo[1]:hi[1]][inside] = BACKGROUND + highlight
            if face % 2 == 0:
                color *= 0.97 - across * (0.15 + 0.2 * (1 - opening))
            else:
                color += (255 - color) * across * 0.17
            tile = pixels[lo[0]:hi[0], lo[1]:hi[1]]
            tile[inside] = color.astype(np.uint8)

    def swatch(self, opening, t):
        # Black is reserved for empty cells. Every ink used in the scene is brighter.
        sheet = pygame.Surface(SAMPLE_SIZE, depth=32)
        hinge = sample_point(HINGE)
        for i in range(0, FACES + 1, 2):
            u = i / FACES
            rib = [ray(u, 8, opening), ray(max(0, u - 0.007), 206, opening),
                   ray(u, 213, opening), ray(min(1, u + 0.007), 206, opening)]
            pygame.draw.polygon(sheet, BAMBOO, [sample_point(p) for p in rib])

        edges = np.array([ray(i / FACES, OUTER, opening) - HINGE for i in range(FACES + 1)])
        pixels = pygame.surfarray.pixels3d(sheet)
        relief = np.empty((*SAMPLE_SIZE, 3), dtype=np.uint8)
        relief[:] = BACKGROUND
        self.paint_paper(pixels, relief, edges, opening)
        del pixels  # Release the surface lock before drawing the bamboo guards.
        for u in (0, 1):
            pygame.draw.line(sheet, BAMBOO, hinge, sample_point(ray(u, 434, opening)), 2)
        pygame.draw.ellipse(sheet, BAMBOO, pygame.Rect(sample_point(HINGE + [-20, -4]), (14, 4)))
        knot = HINGE + [2 + 5 * math.sin(t * 2.1), 45]
        loop = knot + [5, -26]
        pygame.draw.lines(sheet, SILK, False, [hinge, sample_point(loop), sample_point(knot)])
        pygame.draw.circle(sheet, SILK, sample_point(knot), 1)
        for offset in range(-9, 10, 2):
            pygame.draw.line(sheet, SILK, sample_point(knot), sample_point(knot + [offset, 54]))
        return sheet, relief

    @lru_cache(maxsize=8192)
    def glyph(self, char, color):
        return self.font.render(char, True, color)

    def frame(self, t, size=(WIDTH, HEIGHT)):
        # Rasterize type at the final pixel size, including the display's backing scale.
        width, height = size
        font_size = max(1, round(10 * min(width / WIDTH, height / HEIGHT)))
        if self.font_size != font_size:
            self.font_size = font_size
            self.font = pygame.font.Font(self.font_path, font_size)
            self.glyph.cache_clear()
        t = min(1.0, max(0.0, t))
        opening = t * t * (3 - 2 * t)
        sheet, relief = self.swatch(opening, t)
        # Average covered samples only, keeping thin ink bright along the silhouette.
        samples = pygame.surfarray.array3d(sheet).reshape(COLS, 2, ROWS, 2, 3)
        covered = samples.any(axis=4).sum(axis=(1, 3))
        colors = samples.sum(axis=(1, 3)) / np.maximum(1, covered[:, :, None])
        signal = (38 + colors @ [0.46, 0.40, 0.14]) * covered / 4
        dx = np.roll(signal, -1, axis=0) - np.roll(signal, 1, axis=0)
        dy = (np.roll(signal, -1, axis=1) - np.roll(signal, 1, axis=1)) / 1.6

        canvas = pygame.transform.smoothscale(pygame.surfarray.make_surface(relief), size)
        for col, row in zip(*np.nonzero(covered)):
            r, g, b = colors[col, row]
            x = (col + 0.5) * WIDTH / COLS
            y = (row + 0.5) * HEIGHT / ROWS
            gx, gy = dx[col, row], dy[col, row]
            light = 1.0
            if math.hypot(gx, gy) > 46:
                if abs(gx) > 2.1 * abs(gy):
                    alphabet = "([" if gx > 0 else ")]"
                elif abs(gy) > 1.8 * abs(gx):
                    alphabet = "-=" if gy > 0 else "_-"
                else:
                    alphabet = "/" if gx * gy > 0 else "\\"
                light = 1.15
            elif r > 1.7 * g and r > 1.65 * b:
                alphabet = "086%89"
            elif r > 1.2 * g and b > 0.9 * g:
                alphabet = "8%{*}3"
            elif r > 197 and g > 188 and b > 143 and r - g < 46:
                alphabet = "087%#"
            elif r > 1.08 * g and g > 1.14 * b:
                alphabet = ":|1!"
            elif b > 1.9 * r and g > 1.52 * r:
                alphabet = "234=7"
            else:
                fold = min(1.0, signal[col, row] / 200)
                alphabet = " .:/|:,-" if fold > 0.72 else "   .:,'~"
                angle = math.atan2(x - HINGE[0], HINGE[1] - y)
                u = min(1.0, max(0.0, 0.5 + angle / (2 * SPREAD * (0.025 + 0.975 * opening))))
                r, g, b = 142 + 55 * u, 188 - 13 * u, 221 + 8 * math.sin(math.pi * u)
                light = 0.16 + 0.75 * fold * fold
            char = alphabet[(col + col // 7 * 3 + row * 3 + row // 3) % len(alphabet)]
            if char != " ":
                color = tuple(min(255, int(channel * light)) // 4 * 4 for channel in (r, g, b))
                glyph = self.glyph(char, color)
                canvas.blit(glyph, glyph.get_rect(center=(round(x * width / WIDTH), round(y * height / HEIGHT))))
        return canvas


def run(still=False):
    pygame.display.init()
    pygame.font.init()
    try:
        window = pygame.Window("Moonlit Fan — ASCII Art", size=(900, 648),
                               resizable=True, allow_high_dpi=True)
        fan = Fan()
        clock = pygame.time.Clock()
        start = time.perf_counter()
        previous_t = None
        previous_size = None
        while True:
            for event in pygame.event.get():
                if event.type == pygame.QUIT:
                    return
                if event.type == pygame.WINDOWEXPOSED:
                    previous_size = None
                if event.type == pygame.KEYDOWN:
                    if event.key == pygame.K_ESCAPE:
                        return
                    if event.key == pygame.K_SPACE and not still:
                        start = time.perf_counter()
            t = 1.0 if still else min(1.0, (time.perf_counter() - start) / SECONDS)
            screen = window.get_surface()
            size = screen.get_size()
            if t != previous_t or size != previous_size:
                scale = min(size[0] / WIDTH, size[1] / HEIGHT)
                bounds = pygame.Rect(0, 0, round(WIDTH * scale), round(HEIGHT * scale))
                bounds.center = screen.get_rect().center
                if not bounds.width or not bounds.height:
                    clock.tick(30)
                    continue
                frame = fan.frame(t, bounds.size)
                screen.fill(BACKGROUND)
                screen.blit(frame, bounds)
                window.flip()
                previous_t, previous_size = t, size
            clock.tick(30)
    finally:
        pygame.quit()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--still", action="store_true", help="open on the finished fan")
    run(parser.parse_args().still or reduced_motion())
