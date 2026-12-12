#!/usr/bin/env python3
"""Genera c1_e4_lumenar.tscn (punto de partida). Tras generarla, la .tscn es la fuente de verdad:
NO volver a ejecutar sobre una escena que el usuario ya editó."""
import base64, struct, random
R = "/home/cachy/aetheria/capitulos/cap1/escenas/"
random.seed(4)

# ---------- recursos externos ----------
ext = {}   # clave -> (tipo, ruta)
def E(key, tipo, ruta):
    ext[key] = (tipo, ruta); return key
P = "res://capitulos/cap1/arte/props/"
for k, f in {"farol":"farol","farol_alto":"farol_alto","fuente":"fuente","puesto":"puesto_mercado","barril":"barril",
             "cajas":"cajas","ventana":"ventana_dorada","runa":"runa_flotante","arbol":"arbol_gigante","hongo":"hongo_luminoso"}.items():
    E(k, "PackedScene", P + f + ".tscn")
E("base", "PackedScene", "res://scenasBASE/niveles_Base(scenas)/Nivel_Base.tscn")
E("fondo", "PackedScene", "res://capitulos/cap1/arte/fondos/parallax_lumenar.tscn")
E("ts", "TileSet", "res://capitulos/cap1/arte/tilesets/ts_lumenar.tres")
E("vespera", "PackedScene", "res://personajes_scenes/POR REINOS/Lumenar/vespera/vespera.tscn")
E("spawn", "Script", "res://sistemas/scene_transition/spawn_point.gd")
E("civil", "PackedScene", "res://capitulos/cap1/npcs/civil.tscn")
E("comer", "PackedScene", "res://capitulos/cap1/npcs/comerciante.tscn")
E("interact", "Script", "res://sistemas/interaccion/interactuable.gd")
E("director", "Script", "res://capitulos/cap1/escenas/director_e4_lumenar.gd")
E("corriente", "Script", "res://capitulos/cap1/escenas/piezas_e4/corriente_arcana.gd")
E("automata", "PackedScene", "res://capitulos/cap1/escenas/piezas_e4/automata_e4.tscn")
E("orbe", "PackedScene", "res://capitulos/cap1/escenas/piezas_e4/orbe_e4.tscn")
T = "res://assets_externos/cap1/lumenar/"
for k in ["casa_a","casa_b","casa_c","pila_cajas","carreta","seto_topiario","toldo_a","toldo_b","toldo_c","cartel_colgante"]:
    E(k, "Texture2D", T + k + ".png")

# ---------- terreno ----------
cells = {}   # (x,y) -> (src, ax, ay)
def altura(x):          # fila de la superficie
    if x <= -14: return -3
    if x in (-13, -12): return -2
    if x in (-11, -10): return -1
    return 0
X0, X1 = -40, 110
for x in range(X0, X1 + 1):
    h = altura(x)
    cells[(x, h)] = (0, 8 + random.randint(0, 1), 0)
    for y in range(h + 1, 2):
        cells[(x, y)] = (0, 8 + random.randint(0, 1), 1)
def plataforma(x0, x1, y):
    for x in range(x0, x1 + 1):
        cells[(x, y)] = (0, 8 + (x % 2), 4)
plataforma(20, 24, -3)    # terraza ante casa A
plataforma(38, 42, -4)    # terraza del aprendiz
plataforma(70, 74, -3)    # terraza ante casa A2
def pack():
    b = bytearray(struct.pack("<H", 0))
    for (x, y), (s, ax, ay) in cells.items():
        b += struct.pack("<hhHHHH", x, y, s, ax, ay, 0)
    return base64.b64encode(bytes(b)).decode()

# ---------- escritura ----------
nodes = []
def N(name, parent=".", type=None, inst=None, props=None, groups=None, extra=""):
    h = f'[node name="{name}"'
    if type: h += f' type="{type}"'
    if parent is not None: h += f' parent="{parent}"'
    if groups: h += " groups=[" + ", ".join(f'"{g}"' for g in groups) + "]"
    if inst: h += f' instance=ExtResource("{inst}")'
    h += "]"
    lines = [h]
    for k, v in (props or {}).items(): lines.append(f"{k} = {v}")
    nodes.append("\n".join(lines) + "\n")
def V(x, y): return f"Vector2({x}, {y})"
S3 = "Vector2(0.33333334, 0.33333334)"

N("C1E4Lumenar", parent=None, inst="base", props={"texture_filter": 1})
N("Fondo", inst="fondo", props={"z_index": -20})
N("Vespera", parent="Personaje", inst="vespera", props={"position": V(-430, -50)})
N("SpawnInicio", type="Marker2D", props={"position": V(-430, -50), "script": 'ExtResource("spawn")', "door_id": '"inicio"'})
N("CamaraPaneo", type="Camera2D", props={"zoom": "Vector2(2.6, 2.6)"})
N("Suelo", parent="tilemaplayers", type="TileMapLayer", groups=["tilemap"],
  props={"texture_filter": 1, "tile_map_data": f'PackedByteArray("{pack()}")', "tile_set": 'ExtResource("ts")'})

# límites invisibles
sub = []
def rect_shape(sid, w, h): sub.append(f'[sub_resource type="RectangleShape2D" id="{sid}"]\nsize = Vector2({w}, {h})\n')
rect_shape("Muro", 8, 400); rect_shape("ZonaTienda", 110, 50)
for nm, x in (("LimiteIzquierdo", -644), ("LimiteDerecho", 1772)):
    N(nm, type="StaticBody2D", props={"position": V(x, -100)})
    N("CollisionShape2D", parent=nm, type="CollisionShape2D", props={"shape": 'SubResource("Muro")'})

# ---------- ciudad ----------
N("Ciudad", type="Node2D")
N("Bosque", parent="Ciudad", type="Node2D", props={"z_index": -3})
for nm, k, x, y in [("ArbolA","arbol",-615,-48),("ArbolB","arbol",-535,-48)]:
    N(nm, parent="Ciudad/Bosque", inst=k, props={"position": V(x, y), **({"scale": "Vector2(0.75, 0.75)"} if k == "arbol" and nm == "ArbolC" else {})})

casas = [("CasaB1","casa_b",160,-315,-732),("CasaA1","casa_a",400,-252,-549),("CasaC1","casa_c",640,-331.5,-549),
         ("CasaA2","casa_a",1120,-252,-549),("CasaB2","casa_b",1330,-315,-732)]
N("Casas", parent="Ciudad", type="Node2D", props={"z_index": -2})
for nm, k, x, ox, oy in casas:
    N(nm, parent="Ciudad/Casas", type="Sprite2D", props={"texture_filter": 1, "position": V(x, 0), "scale": S3, "texture": f'ExtResource("{k}")',
                                                         "centered": "false", "offset": V(ox, oy)})
# toldos sobre algunas puertas
N("Toldos", parent="Ciudad", type="Node2D", props={"z_index": -1})
for nm, k, x, y in [("ToldoA","toldo_a",400,-40),("ToldoC","toldo_b",640,-40),("ToldoB","toldo_c",1330,-48)]:
    N(nm, parent="Ciudad/Toldos", type="Sprite2D", props={"texture_filter": 1, "position": V(x, y), "scale": S3, "texture": f'ExtResource("{k}")'})

N("Mobiliario", parent="Ciudad", type="Node2D")
mob = [("FarolAltoEntrada1","farol_alto",-70),("FarolAltoEntrada2","farol_alto",50),("Farol1","farol",300),("Barril1","barril",495),("Cajas1","cajas",525),
       ("FarolAlto2","farol_alto",780),("Farol2","farol",1040),("Fuente","fuente",900),("Farol3","farol",1235),("Barril2","barril",1470),
       ("FarolMercado","farol",1465),("Barril3","barril",1640),("Cajas2","cajas",1665),("Cajas3","cajas",1005)]
for nm, k, x in mob:
    g = ["luces_ciudad"] if k.startswith("farol") else None
    N(nm, parent="Ciudad/Mobiliario", inst=k, props={"position": V(x, 0), "texture_filter": 1}, groups=g)
for nm, k, x, sx, y in [("SetoA","seto_topiario",815,0.33333334,0),("SetoB","seto_topiario",1000,0.33333334,0),("PilaCajas","pila_cajas",1265,0.33333334,0),("Carreta","carreta",1190,0.33333334,0)]:
    ay = {"seto_topiario":348,"pila_cajas":204,"carreta":225}[k]; aw = {"seto_topiario":282,"pila_cajas":219,"carreta":279}[k]
    N(nm, parent="Ciudad/Mobiliario", type="Sprite2D", props={"texture_filter": 1, "position": V(x, 0), "scale": S3, "texture": f'ExtResource("{k}")',
                                                              "centered": "false", "offset": V(-aw/2, -ay)})

# luces: ventanas doradas
N("Ventanas", parent="Ciudad", type="Node2D", props={"z_index": -1})
vent = [(125,-70),(195,-70),(160,-150),(370,-72),(430,-72),(600,-72),(680,-72),(1090,-72),(1150,-72),(1295,-72),(1365,-72),(1330,-160)]
for i, (x, y) in enumerate(vent):
    N(f"Ventana{i+1}", parent="Ciudad/Ventanas", inst="ventana", groups=["luces_ciudad"], props={"position": V(x, y), "texture_filter": 1})

# runas flotantes sobre las puertas + portal de entrada
N("Runas", parent="Ciudad", type="Node2D", props={"z_index": 2})
runas = [("RunaEntrada", -10, -108, 3), ("RunaPuertaB1",160,-70,1),("RunaPuertaA1",400,-62,5),("RunaPuertaC1",640,-62,2),
         ("RunaPuertaA2",1120,-62,7),("RunaPuertaB2",1330,-70,4),("RunaTienda",1560,-96,6),("RunaFuente",900,-120,8)]
for nm, x, y, v in runas:
    N(nm, parent="Ciudad/Runas", inst="runa", props={"position": V(x, y), "variante": v, "texture_filter": 1})

# corrientes arcanas
N("Corrientes", parent="Ciudad", type="Node2D", props={"z_index": 1})
for nm, y, w, a, ph in [("CorrienteCalle", -2, 1.6, 1.8, 0.0), ("CorrienteMedia", -6, 1.0, 1.2, 1.3), ("CorrienteAlta", -11, 0.8, 0.9, 2.4)]:
    N(nm, parent="Ciudad/Corrientes", type="Line2D", props={"position": V(0, y), "width": w, "texture_filter": 1, "modulate": "Color(1, 1, 1, 0.6)",
      "material": 'SubResource("Aditivo")', "script": 'ExtResource("corriente")', "amplitud": a, "velocidad": 1.0 + ph * 0.1})
N("MotasArcanas", parent="Ciudad/Corrientes", type="CPUParticles2D", groups=["corrientes_particulas"], props={
  "position": V(800, -6), "material": 'SubResource("Aditivo")', "amount": 90, "lifetime": 3.5, "preprocess": 3.5,
  "emission_shape": 3, "emission_rect_extents": V(960, 3), "direction": V(0, -1), "spread": 25.0,
  "gravity": V(0, -3), "initial_velocity_min": 3.0, "initial_velocity_max": 9.0, "scale_amount_min": 0.8, "scale_amount_max": 1.6,
  "color": 'Color(0.45, 0.95, 0.85, 0.8)'})

# ---------- tienda ----------
N("Tienda", type="Node2D")
N("PuestoMercado", parent="Tienda", inst="puesto", props={"position": V(1560, 0), "texture_filter": 1})
N("CartelColgante", parent="Tienda", type="Sprite2D", props={"texture_filter": 1, "position": V(1612, -98), "scale": S3, "texture": 'ExtResource("cartel_colgante")'})
N("Interactuable", parent="Tienda", type="Area2D", props={
  "position": V(1520, 0), "collision_layer": 0, "collision_mask": 3, "script": 'ExtResource("interact")', "id": '"tienda"',
  "dialogue_path": '"res://sistemas/dialogue_system/dialogues/cap1/c1_e4_tienda.json"', "offset_icono": V(0, -62)})
N("CollisionShape2D", parent="Tienda/Interactuable", type="CollisionShape2D", props={"position": V(0, -22), "shape": 'SubResource("ZonaTienda")'})

# ---------- NPCs ----------
N("NPCS", props={"z_index": 4})   # sobrescribe el nodo heredado: NPCs detrás de Vespera (z 5)
N("Comerciante", parent="NPCS", inst="comer", props={"position": V(1548, 0), "mira_derecha": "false"})
civ = [("Aldeana1","aldeana",235,True),("AldeanoSombrero1","aldeano_sombrero",470,False),("Anciano1","anciano",845,True),
       ("Aldeana2","aldeana",962,False),("Aprendiz","aldeano_sombrero",650,True),("AldeanoSombrero2","aldeano_sombrero",1060,True),
       ("Anciano2","anciano",1265,False),("Aldeana3","aldeana",1440,True)]
for nm, t, x, mr in civ:
    y = -64 if nm == "Aprendiz" else 0
    p = {"position": V(x, y), "tipo": f'"{t}"'}
    if not mr: p["mira_derecha"] = "false"
    N(nm, parent="NPCS", inst="civil", props=p)
# pequeños actos mágicos
N("OrbeAprendiz", parent="NPCS", inst="orbe", props={"position": V(662, -92)})
N("OrbeAldeana1", parent="NPCS", inst="orbe", props={"position": V(247, -30), "scale": "Vector2(0.8, 0.8)"})
N("ChispasAnciano1", parent="NPCS", type="CPUParticles2D", props={
  "position": V(852, -30), "material": 'SubResource("Aditivo")', "amount": 14, "lifetime": 1.6, "direction": V(0, -1), "spread": 40.0,
  "gravity": V(0, -4), "initial_velocity_min": 4.0, "initial_velocity_max": 9.0, "scale_amount_min": 0.8, "scale_amount_max": 1.4,
  "color": 'Color(1, 0.86, 0.45, 0.9)'})
N("ChispasAldeano2", parent="NPCS", type="CPUParticles2D", props={
  "position": V(1068, -34), "material": 'SubResource("Aditivo")', "amount": 10, "lifetime": 1.3, "direction": V(0, -1), "spread": 30.0,
  "gravity": V(0, -5), "initial_velocity_min": 4.0, "initial_velocity_max": 8.0, "scale_amount_min": 0.8, "scale_amount_max": 1.4,
  "color": 'Color(0.75, 0.6, 1, 0.9)'})

# autómatas
N("Automatas", type="Node2D", props={"z_index": 4})
N("AutomataA", parent="Automatas", inst="automata", props={"position": V(220, 0), "x_min": 70.0, "x_max": 520.0, "velocidad": 24.0})
N("AutomataB", parent="Automatas", inst="automata", props={"position": V(1180, 0), "x_min": 1060.0, "x_max": 1440.0, "velocidad": 30.0})

N("Director", type="Node", props={"script": 'ExtResource("director")', "habilidades_iniciales": 'Array[String](["__ninguna"])', "zoom_camara": 2.6})

# ---------- salida ----------
sub.insert(0, '[sub_resource type="CanvasItemMaterial" id="Aditivo"]\nblend_mode = 1\n')
out = "[gd_scene format=3]\n\n"
for k, (t, r) in ext.items():
    out += f'[ext_resource type="{t}" path="{r}" id="{k}"]\n'
out += "\n" + "\n".join(sub) + "\n" + "\n".join(nodes)
open(R + "c1_e4_lumenar.tscn", "w").write(out)

# automata
a = '''[gd_scene format=3]

[ext_resource type="Script" path="res://capitulos/cap1/escenas/piezas_e4/automata_patrulla.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets_externos/cap1/efectos/halo_dorado_64.png" id="2"]
[ext_resource type="Script" path="res://capitulos/cap1/arte/props/luz_pulso.gd" id="3"]

[sub_resource type="CanvasItemMaterial" id="Aditivo"]
blend_mode = 1

[node name="AutomataE4" type="Node2D"]
texture_filter = 1
script = ExtResource("1")

[node name="Ruedas" type="Node2D" parent="."]

[node name="RuedaA" type="Polygon2D" parent="Ruedas"]
position = Vector2(-5, -3)
color = Color(0.36, 0.27, 0.19, 1)
polygon = PackedVector2Array(-3, 0, -2, -2, 0, -3, 2, -2, 3, 0, 2, 2, 0, 3, -2, 2)

[node name="MozoA" type="Polygon2D" parent="Ruedas/RuedaA"]
color = Color(0.92, 0.77, 0.42, 1)
polygon = PackedVector2Array(-1, -1, 1, -1, 1, 1, -1, 1)

[node name="RuedaB" type="Polygon2D" parent="Ruedas"]
position = Vector2(5, -3)
color = Color(0.36, 0.27, 0.19, 1)
polygon = PackedVector2Array(-3, 0, -2, -2, 0, -3, 2, -2, 3, 0, 2, 2, 0, 3, -2, 2)

[node name="MozoB" type="Polygon2D" parent="Ruedas/RuedaB"]
color = Color(0.92, 0.77, 0.42, 1)
polygon = PackedVector2Array(-1, -1, 1, -1, 1, 1, -1, 1)

[node name="Cuerpo" type="Node2D" parent="."]

[node name="Chasis" type="Polygon2D" parent="Cuerpo"]
color = Color(0.85, 0.68, 0.33, 1)
polygon = PackedVector2Array(-8, -6, -7, -13, 7, -13, 8, -6)

[node name="Panel" type="Polygon2D" parent="Cuerpo"]
color = Color(0.97, 0.88, 0.58, 1)
polygon = PackedVector2Array(-6, -8, -6, -12, 0, -12, 0, -8)

[node name="Ojo" type="Polygon2D" parent="Cuerpo"]
color = Color(0.5, 1, 0.9, 1)
polygon = PackedVector2Array(3, -11, 6, -11, 6, -9, 3, -9)

[node name="Antena" type="Line2D" parent="Cuerpo"]
points = PackedVector2Array(-4, -13, -4, -17)
width = 1.0
default_color = Color(0.85, 0.68, 0.33, 1)

[node name="Caja" type="Polygon2D" parent="Cuerpo"]
color = Color(0.6, 0.42, 0.25, 1)
polygon = PackedVector2Array(-5, -13, -5, -20, 4, -20, 4, -13)

[node name="CintaCaja" type="Polygon2D" parent="Cuerpo/Caja"]
color = Color(0.42, 0.28, 0.16, 1)
polygon = PackedVector2Array(-1, -13, -1, -20, 1, -20, 1, -13)

[node name="Halo" type="Sprite2D" parent="."]
modulate = Color(1, 1, 1, 0.55)
material = SubResource("Aditivo")
position = Vector2(0, -10)
scale = Vector2(0.4, 0.4)
texture = ExtResource("2")
script = ExtResource("3")
'''
open(R + "piezas_e4/automata_e4.tscn", "w").write(a)

o = '''[gd_scene format=3]

[ext_resource type="Script" path="res://capitulos/cap1/escenas/piezas_e4/orbe_magico.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets_externos/cap1/efectos/halo_violeta_64.png" id="2"]
[ext_resource type="Texture2D" path="res://assets_externos/cap1/efectos/halo_teal_64.png" id="3"]

[sub_resource type="CanvasItemMaterial" id="Aditivo"]
blend_mode = 1

[node name="OrbeE4" type="Node2D"]
texture_filter = 1
script = ExtResource("1")

[node name="Violeta" type="Sprite2D" parent="."]
material = SubResource("Aditivo")
scale = Vector2(0.22, 0.22)
texture = ExtResource("2")

[node name="Teal" type="Sprite2D" parent="."]
material = SubResource("Aditivo")
scale = Vector2(0.16, 0.16)
texture = ExtResource("3")
'''
open(R + "piezas_e4/orbe_e4.tscn", "w").write(o)
print("ok")
