#!/usr/bin/env python3
"""Post-proceso de c1_e5_plaza.tscn generada por e5_generar_plaza.gd:
convierte la raiz en escena heredada de Nivel_Base (el pack headless la aplana),
quita los nodos de la base y las redundancias de Vespera, e inyecta el script del director."""
import re, sys
p = "capitulos/cap1/escenas/c1_e5_plaza.tscn"
s = open(p, encoding="utf-8").read()
BASE_NODES = {"Personaje", "Marker2D", "tilemaplayers", "sprites", "NPCS", "UI", "SistemaBotonesMobiles", "enemigos", "transaccion"}
bloques = re.split(r"\n(?=\[node )", s)
cab, nodos = bloques[0], bloques[1:]
out = []
for b in nodos:
    h = b.split("\n", 1)[0]
    nombre = re.match(r'\[node name="([^"]+)"', h).group(1)
    padre = re.search(r'parent="([^"]*)"', h)
    padre = padre.group(1) if padre else None
    if padre is None:
        b = re.sub(r'^\[node name="[^"]+" type="Node2D" unique_id=(\d+)\]', r'[node name="C1E5Plaza" unique_id=\1 instance=ExtResource("base_nivel")]', b)
        out.append(b); continue
    es_base = (padre == "." and nombre in BASE_NODES) or (padre == "Personaje" and nombre == "Marker2D") or (padre == "UI" and nombre == "SistemaBotonesMobiles")
    if es_base:
        continue
    if nombre == "Vespera":
        b = re.sub(r"\nscale = Vector2\(0\.6, 0\.6\)|\ncollision_layer = 2|\nscript = ExtResource\(\"[^\"]+\"\)", "", b)
    if nombre == "Director":
        b = re.sub(r'\[node name="Director" type="Node"', '[node name="Director" type="Node"', b)
        b = b.rstrip("\n") + '\nscript = ExtResource("director_e5")\nhabilidades_iniciales = Array[String](["ataque_basico", "dash", "habilidad_1", "salto"])\nzoom_camara = 2.0\n'
    out.append(b)
cab = cab.replace("[gd_scene format=4]", "[gd_scene format=4]", 1)
nuevas = '[ext_resource type="PackedScene" uid="uid://cyub4fq62c4vy" path="res://scenasBASE/niveles_Base(scenas)/Nivel_Base.tscn" id="base_nivel"]\n[ext_resource type="Script" path="res://capitulos/cap1/escenas/director_e5_plaza.gd" id="director_e5"]\n'
primera = cab.index("[ext_resource")
cab = cab[:primera] + nuevas + cab[primera:]
# ext_resource del script de vespera sobrante
cab = re.sub(r'\[ext_resource type="Script" path="res://personajes_scenes/POR REINOS/Lumenar/vespera/vespera.gd" id="[^"]+"\]\n', "", cab)
# los hijos directos de nodos base necesitan parent_id_path? (Godot lo resuelve por ruta)
res = cab + "\n" + "\n".join(out)
res = re.sub(r"\n{3,}", "\n\n", res)
open(p, "w", encoding="utf-8").write(res.rstrip("\n") + "\n")
print("ok")
