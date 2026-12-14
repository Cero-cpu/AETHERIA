#!/usr/bin/env python3
"""Genera los sprites de luz natural de Lumenar (plataformas del jefe y capas de la calle e4).

Uso: python3 capitulos/cap1/arte/herramientas/generar_luz_natural.py
Escribe en assets/cap1/efectos/. Pixel art sin antialias, solo la paleta del proyecto.
"""
import math
import os
from PIL import Image

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", "..", ".."))
SALIDA = os.path.join(RAIZ, "assets", "cap1", "efectos")

INDIGO = (0x14, 0x0C, 0x29, 255)
VIOLETA = (0x8C, 0x47, 0xD9, 255)
LAVANDA = (0xA4, 0x8C, 0xF0, 255)
DORADO = (0xF5, 0xCC, 0x61, 255)
TEAL = (0x4D, 0xE0, 0xCC, 255)
NADA = (0, 0, 0, 0)


def con_alpha(c, a):
    return (c[0], c[1], c[2], a)


def lienzo(w, h):
    return Image.new("RGBA", (w, h), NADA)


def contorno(img, color=INDIGO):
    """Pone contorno de 1 px (4 vecinos) alrededor de todo lo opaco."""
    w, h = img.size
    src = img.copy()
    px, sp = img.load(), src.load()
    for y in range(h):
        for x in range(w):
            if sp[x, y][3] != 0:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and sp[nx, ny][3] == 255 and sp[nx, ny] != color:
                    px[x, y] = color
                    break
    return img


CORTEZA = (0x3B, 0x2A, 0x6B, 255)      # madera oscura violeta
CORTEZA_L = (0x5E, 0x45, 0x9E, 255)    # luz sobre la corteza
MUSGO = (0x2F, 0xB8, 0xA6, 255)        # musgo teal
MUSGO_O = (0x1F, 0x7F, 0x86, 255)
MUSGO_L = (0x8C, 0xF2, 0xDE, 255)


def repisa(w_vis, frame=2):
    """Frame de 56x10: rama gruesa de corteza con musgo luminoso, flores y hojas colgando.
    w_vis = anchura abierta. frame = 0..2 (el musgo y las flores se abren con el frame)."""
    W, H = 56, 10
    im = lienzo(W, H)
    p = im.load()
    x0 = (W - w_vis) // 2
    x1 = x0 + w_vis - 1

    def pon(x, y, col):
        if 0 <= x < W and 0 <= y < H and x0 <= x <= x1:
            p[x, y] = col

    # cuerpo de la rama: filas 5..8 (corteza), la superficie transitable es la fila 4 (musgo)
    for x in range(x0, x1 + 1):
        # el grosor se afina hacia los extremos (rama que se estrecha)
        d = min(x - x0, x1 - x)
        for y in range(5, 9):
            if d < 2 and y in (5, 8):
                continue
            col = CORTEZA
            if y == 5:
                col = CORTEZA_L
            elif y == 8:
                col = VIOLETA if (x % 5) in (0, 1) else CORTEZA
            elif (x + y) % 6 == 0:
                col = CORTEZA_L   # vetas
            p[x, y] = col
    # nudos de la madera
    for k in range(w_vis // 18):
        cx = x0 + 9 + k * 18
        pon(cx, 6, INDIGO); pon(cx + 1, 6, INDIGO); pon(cx, 7, CORTEZA_L)
    # musgo luminoso en la cara superior (fila 4) con flecos que caen por los lados
    for x in range(x0 + 1, x1):
        if frame == 0 and (x % 3) == 0:
            continue
        pon(x, 4, MUSGO if (x % 4) else MUSGO_L)
    if frame >= 1:
        for x in range(x0 + 3, x1 - 2, 5):
            pon(x, 5, MUSGO_O)           # flecos que caen
            pon(x + 1, 5, MUSGO)
        for x in range(x0 + 6, x1 - 5, 9):
            pon(x, 6, MUSGO_O)
    contorno(im)
    # florecillas y hojas sobre el musgo (filas 0..3), no dañan la superficie
    c = W // 2
    def flor(cx, alto):
        # tallito + flor dorada de 3 px con corazón lavanda
        for k in range(alto):
            pon(cx, 3 - k, MUSGO_O)
        ty = 3 - alto
        pon(cx, ty, DORADO)
        pon(cx - 1, ty, DORADO if frame else MUSGO_L)
        pon(cx + 1, ty, DORADO if frame else MUSGO_L)
        pon(cx, ty - 1, LAVANDA if frame >= 2 else NADA)
    def helecho(cx, alto):
        for k in range(alto):
            pon(cx, 3 - k, MUSGO)
            if k < alto - 1:
                pon(cx - 1 if k % 2 else cx + 1, 3 - k, MUSGO_L)
        pon(cx, 3 - alto, MUSGO_L)
    if frame >= 1:
        if w_vis >= 12:
            flor(c, 3)
        if w_vis >= 30:
            helecho(c - 11, 3)
            flor(c + 10, 2)
        if w_vis >= 50:
            helecho(c + 21, 2)
            flor(c - 21, 3)
            helecho(c - 5, 2)
    # hojas y raicillas colgando por debajo (fila 9 y 8)
    if w_vis >= 14:
        for x in (c - 8, c + 6, c + 15, c - 17):
            if x0 + 2 < x < x1 - 2:
                p[x, 9] = MUSGO_O
                p[x, 8] = MUSGO_O
    return im


def hoja_repisa():
    anchos = (14, 36, 56)
    hoja = lienzo(56 * 3, 10)
    for i, w in enumerate(anchos):
        hoja.paste(repisa(w, i), (56 * i, 0))
    return hoja


def tallo():
    """Enredadera retorcida de 6x16 (se repite en vertical): dos hebras que se cruzan con hojitas."""
    im = lienzo(6, 16)
    p = im.load()
    for y in range(16):
        t = y % 16
        # la hebra principal serpentea entre las columnas 1..4
        a = 2 + round(1.5 * math.sin(t / 16 * 2 * math.pi))
        b = 3 - round(1.5 * math.sin(t / 16 * 2 * math.pi))
        for x in range(1, 5):
            p[x, y] = CORTEZA
        p[0, y] = INDIGO
        p[5, y] = INDIGO
        p[a, y] = MUSGO
        p[b, y] = VIOLETA
        if abs(a - b) == 0:
            p[a, y] = MUSGO_L
    # hojitas que asoman por los bordes
    p[0, 3] = MUSGO; p[0, 4] = MUSGO_L
    p[5, 10] = MUSGO; p[5, 11] = MUSGO_L
    p[0, 13] = MUSGO_O
    p[5, 6] = MUSGO_O
    return im


def brote(frame):
    """Flor luminosa 16x16: bulbo dorado con pétalos teal. Respira entre frames."""
    W = 16
    im = lienzo(W, W)
    p = im.load()
    cx, cy = 7.5, 6.5
    largo = (4.6, 5.6, 6.2, 5.2)[frame]
    # tallo y hojas
    for y in range(11, 16):
        p[7, y] = VIOLETA
        p[8, y] = TEAL
    for dx, y in ((-2, 13), (-1, 12), (3, 14), (2, 13)):
        p[7 + dx if dx < 0 else 8 + dx - 1, y] = TEAL
    # pétalos: 6 elipses radiales
    for k in range(6):
        ang = math.radians(-90 + k * 60 + (12 if frame % 2 else 0))
        for y in range(W):
            for x in range(W):
                dx, dy = x - cx, y - cy
                a = dx * math.cos(ang) + dy * math.sin(ang)
                b = -dx * math.sin(ang) + dy * math.cos(ang)
                if 1.0 < a <= largo and abs(b) <= 1.25 * (1.0 - (a - 1.0) / (largo + 1.5)) + 0.35:
                    col = TEAL
                    if a > largo - 1.4:
                        col = LAVANDA
                    elif a < 2.4:
                        col = VIOLETA
                    p[x, y] = col
    # bulbo dorado
    for y in range(W):
        for x in range(W):
            if (x - cx) ** 2 + (y - cy) ** 2 <= (2.3 if frame in (0, 3) else 2.7) ** 2:
                p[x, y] = DORADO
    p[6, 5] = LAVANDA if frame in (1, 2) else DORADO
    contorno(im)
    # el contorno no debe comerse la punta del tallo (queda abierta abajo)
    return im


def hoja_brote():
    hoja = lienzo(16 * 4, 16)
    for i in range(4):
        hoja.paste(brote(i), (16 * i, 0))
    return hoja


def luciernaga():
    """4 frames 5x5 de parpadeo: núcleo dorado y halo en cruz que se apaga."""
    hoja = lienzo(20, 5)
    p = hoja.load()
    # (alpha del núcleo, alpha del halo)
    niveles = ((255, 150), (255, 70), (150, 0), (255, 40))
    for i, (an, ah) in enumerate(niveles):
        ox = 5 * i
        if ah:
            for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
                p[ox + 2 + dx, 2 + dy] = con_alpha(DORADO, ah)
            if ah >= 100:
                for dx, dy in ((-2, 0), (2, 0), (0, -2), (0, 2)):
                    p[ox + 2 + dx, 2 + dy] = con_alpha(TEAL, 60)
        p[ox + 2, 2] = con_alpha(DORADO if an == 255 else LAVANDA, an)
    return hoja


def flor_farol():
    """3 variantes 6x7 de flor-farol (bulbo 3, 4 y 5 px)."""
    hoja = lienzo(18, 7)
    p = hoja.load()
    for i, ancho in enumerate((3, 4, 5)):
        ox = 6 * i
        izq = ox + (6 - ancho) // 2
        for x in range(izq, izq + ancho):
            p[x, 1] = DORADO
            p[x, 2] = DORADO
        for x in range(izq + 1, izq + ancho - 1):
            p[x, 0] = DORADO
        p[izq + ancho // 2, 1] = LAVANDA
        # tallo y hojita
        for y in range(3, 7):
            p[ox + 3 if ancho % 2 else ox + 2, y] = VIOLETA
        p[ox + 4 if ancho % 2 else ox + 3, 5] = TEAL
        p[ox + 1 if ancho % 2 else ox + 1, 4] = TEAL
    return hoja


def pasto():
    """3 matas de pasto luminoso 6x5."""
    hoja = lienzo(18, 5)
    p = hoja.load()
    formas = (
        ((1, 4, VIOLETA), (1, 3, TEAL), (1, 2, TEAL), (3, 4, VIOLETA), (3, 3, TEAL), (4, 4, VIOLETA), (4, 3, TEAL), (4, 2, LAVANDA), (3, 2, LAVANDA)),
        ((0, 4, VIOLETA), (0, 3, TEAL), (2, 4, VIOLETA), (2, 3, TEAL), (2, 2, TEAL), (2, 1, LAVANDA), (4, 4, VIOLETA), (4, 3, TEAL), (5, 4, VIOLETA)),
        ((1, 4, VIOLETA), (2, 4, VIOLETA), (2, 3, TEAL), (3, 3, TEAL), (3, 2, TEAL), (3, 1, LAVANDA), (4, 4, VIOLETA), (4, 3, TEAL), (1, 3, TEAL), (1, 2, LAVANDA)),
    )
    for i, f in enumerate(formas):
        for x, y, c in f:
            p[6 * i + x, y] = c
    return hoja


def haz_luz():
    """Haz diagonal de 3 bandas escalonadas (44x224). Alpha relativo; el nodo lo baja al 6-12 %."""
    W, H = 44, 224
    im = lienzo(W, H)
    p = im.load()
    bandas = ((14, 120), (8, 190), (3, 255))
    for y in range(H):
        desvio = 28 - (y // 8)      # un píxel cada 8 filas: escalones limpios
        for ancho, a in bandas:
            ini = desvio + (14 - ancho) // 2
            for x in range(ini, ini + ancho):
                if 0 <= x < W:
                    p[x, y] = con_alpha(DORADO, a)
    return im


def polen():
    im = lienzo(2, 2)
    p = im.load()
    for x in range(2):
        for y in range(2):
            p[x, y] = DORADO
    return im


def main():
    os.makedirs(SALIDA, exist_ok=True)
    piezas = {
        "repisa_luz.png": hoja_repisa(),
        "tallo_luz.png": tallo(),
        "brote_luz.png": hoja_brote(),
        "luciernaga_luz.png": luciernaga(),
        "flor_farol.png": flor_farol(),
        "pasto_luz.png": pasto(),
        "haz_luz.png": haz_luz(),
        "polen_luz.png": polen(),
    }
    for nombre, img in piezas.items():
        img.save(os.path.join(SALIDA, nombre))
        print("ok", nombre, img.size)


if __name__ == "__main__":
    main()
