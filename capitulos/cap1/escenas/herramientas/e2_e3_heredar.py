"""Convierte una escena plana generada por e2_e3_generar.gd en escena HEREDADA de Nivel_Base.tscn.
Uso: python3 -I e2_e3_heredar.py ruta1.tscn [ruta2.tscn ...]   (Godot no puede crear escenas heredadas desde GDScript)."""
import re
import sys

BASE_UID = "uid://cyub4fq62c4vy"
BASE_PATH = "res://scenasBASE/niveles_Base(scenas)/Nivel_Base.tscn"
ID_BASE = "0_nivelbase"
ROOT_ID = 928974403
# nodos de Nivel_Base: ruta -> (unique_id, numero de hijos que ya tiene en la base)
BASE = {
    ".": (ROOT_ID, 7),
    "Personaje": (1356722181, 1),
    "tilemaplayers": (1896530133, 0),
    "sprites": (1668785259, 0),
    "NPCS": (100156684, 0),
    "UI": (1982736451, 1),
    "enemigos": (542734384, 0),
    "transaccion": (217721086, 0),
}
BASE_COMPLETOS = set(BASE) | {"Personaje/Marker2D", "UI/SistemaBotonesMobiles"}


def convertir(ruta):
    txt = open(ruta, encoding="utf-8").read()
    partes = re.split(r"(?m)^(?=\[node )", txt)
    cab, bloques = partes[0], partes[1:]
    linea = '[ext_resource type="PackedScene" uid="%s" path="%s" id="%s"]\n' % (BASE_UID, BASE_PATH, ID_BASE)
    cab = cab[:cab.index("[ext_resource")] + linea + cab[cab.index("[ext_resource"):]
    salida = []
    contador = {k: v[1] for k, v in BASE.items()}
    for b in bloques:
        m = re.match(r'\[node name="([^"]*)"([^\]]*)\]', b)
        nombre = m.group(1)
        resto = m.group(2)
        pm = re.search(r'parent="([^"]*)"', resto)
        padre = pm.group(1) if pm else None
        ruta_nodo = "." if padre is None else (nombre if padre == "." else padre + "/" + nombre)
        if padre is None:
            salida.append('[node name="%s" unique_id=%d instance=ExtResource("%s")]\n\n' % (nombre, ROOT_ID, ID_BASE))
            continue
        if ruta_nodo in BASE_COMPLETOS:
            continue
        if padre in BASE:
            pid, _ = BASE[padre]
            idx = contador[padre]
            contador[padre] += 1
            nuevo = b.replace('parent="%s"' % padre, 'parent="%s" parent_id_path=PackedInt32Array(%d) index="%d"' % (padre, pid, idx), 1)
            salida.append(nuevo)
        else:
            salida.append(b)
    open(ruta, "w", encoding="utf-8").write(cab + "".join(salida))


for r in sys.argv[1:]:
    convertir(r)
    print("heredada:", r)
