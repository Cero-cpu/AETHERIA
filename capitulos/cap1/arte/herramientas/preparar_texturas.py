#!/usr/bin/env python3
"""Reduce a 1/3 (nearest exacto) las hojas de tiles x3 y dibuja el skyline lejano de Lumenar.
Salida: res://capitulos/cap1/arte/texturas/ . Ejecutar antes de generar.gd (y luego godot --headless --import)."""
import random, os
from PIL import Image, ImageDraw
R = '/home/cachy/aetheria/assets_externos/cap1/'
O = '/home/cachy/aetheria/capitulos/cap1/arte/texturas/'
def down(src, dst):
    im = Image.open(R + src).convert('RGBA'); w, h = im.size
    out = Image.new('RGBA', (w // 3, h // 3))
    px = im.load(); o = out.load()
    for y in range(h // 3):
        for x in range(w // 3):
            o[x, y] = px[x * 3 + 1, y * 3 + 1]
    out.save(O + 'tiles/' + dst)
for b in ('bosque', 'bosque_marchito'):
    down(b + '/tileset_bosque.png', b + '_a.png')
    down(b + '/tileset_bosque_b.png', b + '_b.png')
down('lumenar/tileset_calle.png', 'lumenar_calle.png')
down('lumenar/tileset_lumenar.png', 'lumenar_fachadas.png')
down('cabana/suelo_tablones.png', 'cabana_suelo.png')
down('cabana/pared_madera.png', 'cabana_pared.png')

# Skyline lejano de Lumenar (1152x400, bloques de 3 px, repetible en horizontal)
random.seed(7)
W, H, B = 384, 134, 3
im = Image.new('RGBA', (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
far = (38, 34, 92, 255); near = (17, 14, 46, 255); gold = (255, 205, 100, 255); gold2 = (255, 170, 70, 255)
def tower(x, w, top, col, spire=0, windows=True, dome=False):
    d.rectangle([x, top, x + w - 1, H], fill=col)
    if spire:
        d.polygon([(x, top), (x + w - 1, top), (x + w // 2, top - spire)], fill=col)
    if dome:
        d.ellipse([x - 1, top - w // 2, x + w, top + w // 2], fill=col)
    if windows:
        for wy in range(top + 4, H - 6, 6):
            for wx in range(x + 2, x + w - 2, 4):
                if random.random() < 0.38:
                    im.putpixel((wx, wy), gold if random.random() < 0.7 else gold2)
# fondo lejano (mas claro, sin ventanas)
x = 0
while x < W:
    w = random.randint(10, 22); tower(x, w, random.randint(62, 96), far, spire=random.choice([0, 0, 10, 16]), windows=False); x += w - 2
# cercano
x = 0
while x < W - 24:
    w = random.randint(9, 20)
    top = random.randint(70, 106)
    tower(x, w, top, near, spire=random.choice([0, 0, 8, 14]), dome=random.random() < 0.12)
    x += w + random.randint(-2, 2)
# palacio central con aguja alta
cx = 188
tower(cx - 18, 36, 56, near, spire=0, windows=True)
tower(cx - 30, 14, 74, near, spire=12); tower(cx + 16, 14, 74, near, spire=12)
tower(cx - 6, 12, 20, near, spire=34)
for yy in range(26, 56, 5): im.putpixel((cx, yy), gold)
im.putpixel((cx, 14), (255, 240, 170, 255))
# bordes bajos para repetir sin costura
d.rectangle([0, 118, 6, H], fill=near); d.rectangle([W - 7, 118, W, H], fill=near)
im.resize((W * B, H * B), Image.NEAREST).save(O + 'skyline_lumenar.png')
print('ok')
