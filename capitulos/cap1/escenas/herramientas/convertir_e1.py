#!/usr/bin/env python3
"""Convierte c1_e1_cabana_plano.tscn (plano) en c1_e1_cabana.tscn heredado de Nivel_Base.tscn."""
import re, sys, os
d = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(d, "c1_e1_cabana_plano.tscn"), encoding="utf-8").read()
bloques = re.split(r"\n\n(?=\[)", src.strip("\n"))
BASE_NODOS = {("Personaje", "."), ("Marker2D", "Personaje"), ("tilemaplayers", "."), ("sprites", "."),
              ("NPCS", "."), ("UI", "."), ("SistemaBotonesMobiles", "UI"), ("enemigos", "."), ("transaccion", ".")}
out = []
botones_id = None
for b in bloques:
    cab = b.split("\n", 1)[0]
    m = re.match(r'\[node name="([^"]+)"(?: type="[^"]+")?(?: parent="([^"]+)")?', cab)
    if cab.startswith("[gd_scene"):
        out.append("[gd_scene format=3]")
        continue
    if cab.startswith("[ext_resource") and "sistemadebotonesmobiles" in cab:
        continue
    if cab.startswith("[node") and m:
        nombre, padre = m.group(1), m.group(2)
        if padre is None:  # raiz
            cuerpo = b.split("\n", 1)[1] if "\n" in b else ""
            out.append('[node name="C1E1Cabana" unique_id=928974403 instance=ExtResource("0_base")]\n' + cuerpo)
            continue
        if (nombre, padre) in BASE_NODOS:
            continue
        if nombre == "Vespera":
            out.append('[node name="Vespera" parent="Personaje" unique_id=1040658430 instance=ExtResource("%s")]\nposition = Vector2(70, -2)' % re.search(r'ExtResource\("([^"]+)"\)', cab).group(1))
            continue
        if "instance=ExtResource" in cab:
            cab2 = re.sub(r' type="[^"]+"', "", cab, count=1)
            b = cab2 + ("\n" + b.split("\n", 1)[1] if "\n" in b else "")
    out.append(b)
res = "\n\n".join(out)
res = res.replace("[gd_scene format=3]", '[gd_scene format=3]\n\n[ext_resource type="PackedScene" uid="uid://cyub4fq62c4vy" path="res://scenasBASE/niveles_Base(scenas)/Nivel_Base.tscn" id="0_base"]', 1)
open(os.path.join(d, "..", "c1_e1_cabana.tscn"), "w", encoding="utf-8").write(res + "\n")
print("OK")
