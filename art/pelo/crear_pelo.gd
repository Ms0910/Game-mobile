extends SceneTree
## crear_pelo.gd — Genera en Godot (sin Blender) los peinados nuevos del protagonista.
##
## Uso, desde la raíz del repositorio:
##
##     godot --headless --path . -s res://art/pelo/crear_pelo.gd -- <estilo> [<estilo>…]
##     godot --headless --path . -s res://art/pelo/crear_pelo.gd -- todos
##
## Cada peinado sale como assets/models/pelo/pelo_<estilo>.glb, en las coordenadas del OBJ
## en T-pose (metros, Y arriba, la cara mira a +Z), como los de crear_pelo.py (Blender). La
## cabeza se mide en la malla del personaje que usa el juego (HeroModel), así que encaja
## exacta. Después hay que abrir el proyecto (o `godot --headless --path . --import`) para
## que Godot importe los .glb.
##
## Es el mismo método que crear_pelo.py: casquete pegado a la cabeza por encima de la línea
## del pelo, mechones como tejas que nacen dentro de él, fila de mechones cortos en la línea
## del pelo y relleno de huecos. Además:
## - Pelo que cae (largo, melena): al pasar por la parte más ancha de la cabeza, el mechón
##   deja de seguir la piel y cae recto, por fuera de todo lo que tenga debajo (orejas,
##   mejillas, hombros). Debajo va una cortina por las dos caras para que no se vea a
##   través entre los mechones.
## - Pelo recogido (coleta, moño): los mechones se peinan hacia la goma en vez de salir de
##   la coronilla; la coleta y el moño son mechones alrededor de un eje o de una bola. La
##   goma es otra malla («Goma») con su propio color.
## - Afro: casquete inflado con bultos de rizos (más oscuro entre rizos).
## - Rapado y cresta: mechones diminutos pegados a la cabeza; la cresta añade una fila de
##   pinchos por el centro.
## El color de vértice es gris (oscuro en la raíz, claro en la punta) y el juego lo
## multiplica por el color del pelo.

const OUT_PATH := "res://assets/models/pelo/pelo_%s.glb"
const ALL_STYLES := ["rapado", "largo", "melena", "coleta", "mono", "afro", "cresta"]

const HEAD_CENTER := Vector3(0.0, 0.73, -0.008)
## Remolino de la coronilla: de aquí sale el pelo en todas direcciones.
const WHORL := Vector3(0.03, 0.945, -0.10)
## Rejilla para buscar triángulos de la malla, y mapa esférico de la cabeza (radio y normal
## de la piel en cada dirección desde HEAD_CENTER).
const CELL := 0.03
const MAP_A := 160
const MAP_T := 96
const MAP_T_MAX := 2.6
## Tabla de la caída: para cada ángulo alrededor de la cabeza y altura, hasta dónde llega
## (en horizontal) lo que hay debajo del pelo que cae.
const DRAPE_A := 96
const DRAPE_Y0 := 0.12
const DRAPE_DY := 0.01
const DRAPE_ROWS := 87

const BASE := {
	"seed": 7,
	# Línea del pelo: altura (y) según el ángulo alrededor de la cabeza (0 = frente, π = nuca).
	"hairline": [[0.00, 0.800], [0.55, 0.790], [0.90, 0.735], [1.15, 0.665], [1.42, 0.690],
		[1.95, 0.685], [2.35, 0.590], [PI, 0.530]],
	# Cuánto pueden pasar los mechones por debajo de la línea del pelo.
	"overhang": [[0.00, 0.080], [0.60, 0.060], [0.95, 0.025], [1.15, 0.030], [1.42, 0.015],
		[1.95, 0.015], [2.35, 0.030], [PI, 0.035]],
	"locks": 80, "sides": 5, "ring_gap": 0.035, "min_rings": 6,
	"cap_lift_edge": 0.003, "cap_lift_in": 0.016, "cap_blend": 0.050,
	"layer_min": 0.002, "layer_max": 0.012, "crown_locks": 7,
	"fill_gap": 0.03, "fill_tries": 2500, "root_gap": 0.034,
	"length": [0.15, 0.26], "width": [0.065, 0.085], "flat": [0.24, 0.30],
	"volume": 0.0, "volume_ramp": 0.10, "curl_out": 0.0, "curl_side": 0.0,
	"underside": 0.35, "tip_sharpness": 3.0, "edge_locks": true,
	"edge_spacing": 0.034, "edge_length": [0.05, 0.08], "edge_width": [0.040, 0.052],
	# Gris del pelo en la raíz (en la punta, 1) y del casquete.
	"shade_root": 0.62, "shade_cap": 0.50,
	# Hacia dónde se peina: "corona" (sale del remolino) o "goma" (va hacia la goma).
	"flow": "corona",
	# Flequillo peinado de lado (negativo, hacia la derecha del personaje) o raya en x.
	"sweep": -0.55, "part": null,
	# Pelo que cae: desde qué ángulo (0 = frente), hasta qué altura según el ángulo, cuánto
	# se ondula de lado y cuánto se meten (curl_in) las puntas hacia el cuello.
	"drape": false, "drape_from": 1.2, "hem": [[0.0, 0.40], [PI, 0.40]],
	"sway": 0.0, "curl_in": 0.0, "curtain_from": 1.35,
	# Variación de gris entre mechones (el más oscuro).
	"tint": 0.86,
}

## Peinados. Cada uno cambia algunos de los valores de BASE.
const STYLES := {
	# Rapado al uno: mechones diminutos pegados a la cabeza.
	"rapado": {
		"seed": 3, "locks": 220, "sides": 4, "min_rings": 4, "ring_gap": 0.02,
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.0035, "cap_blend": 0.03,
		"layer_min": 0.0002, "layer_max": 0.0006, "crown_locks": 0, "root_gap": 0.018,
		"length": [0.040, 0.060], "width": [0.034, 0.044], "flat": [0.07, 0.09],
		"edge_spacing": 0.022, "edge_length": [0.025, 0.035], "edge_width": [0.024, 0.030],
		"fill_gap": 0.02, "fill_tries": 3000, "underside": 0.2, "shade_root": 0.84,
		"shade_cap": 0.70, "sweep": 0.0, "tint": 0.94,
		"overhang": [[0.00, 0.006], [PI, 0.006]],
	},
	# Largo hasta media espalda, con raya al lado y mechones que enmarcan la cara.
	"largo": {
		"seed": 21, "locks": 70, "sides": 5, "ring_gap": 0.045, "length": [0.30, 0.42],
		"width": [0.095, 0.120], "flat": [0.30, 0.36], "underside": 0.6, "tip_sharpness": 2.4,
		"volume": 0.024, "volume_ramp": 0.10, "curl_side": 0.006, "layer_max": 0.014,
		"edge_spacing": 0.042, "fill_gap": 0.034, "sweep": 0.0, "part": 0.055,
		"hairline": [[0.00, 0.800], [0.55, 0.790], [0.90, 0.735], [1.15, 0.680],
			[1.42, 0.712], [1.95, 0.705], [2.35, 0.590], [PI, 0.530]],
		"overhang": [[0.00, 0.040], [0.60, 0.060], [0.95, 0.040], [1.15, 0.045],
			[1.42, 0.010], [1.95, 0.010], [2.35, 0.040], [PI, 0.040]],
		"drape": true, "drape_from": 0.85, "sway": 0.010, "curl_in": 0.012,
		"hem": [[0.0, 0.44], [0.9, 0.42], [1.35, 0.38], [1.75, 0.33], [2.3, 0.24], [PI, 0.19]],
	},
	# Melena corta hasta la barbilla, con flequillo recto y las puntas metidas hacia dentro.
	"melena": {
		"seed": 5, "locks": 75, "sides": 5, "ring_gap": 0.04, "length": [0.24, 0.34],
		"width": [0.095, 0.120], "flat": [0.32, 0.38], "underside": 0.6, "tip_sharpness": 2.4,
		"volume": 0.026, "volume_ramp": 0.10, "layer_max": 0.014, "edge_spacing": 0.042,
		"fill_gap": 0.034, "sweep": -0.12,
		"hairline": [[0.00, 0.800], [0.55, 0.790], [0.90, 0.735], [1.15, 0.680],
			[1.42, 0.712], [1.95, 0.705], [2.35, 0.590], [PI, 0.530]],
		"overhang": [[0.00, 0.110], [0.45, 0.105], [0.70, 0.080], [0.95, 0.050],
			[1.42, 0.010], [1.95, 0.010], [2.35, 0.040], [PI, 0.040]],
		"drape": true, "drape_from": 0.80, "sway": 0.004, "curl_in": 0.030,
		"hem": [[0.0, 0.50], [0.8, 0.49], [1.3, 0.47], [2.0, 0.445], [PI, 0.43]],
	},
	# Coleta alta en la nuca: todo el pelo peinado hacia atrás hasta la goma.
	"coleta": {
		"seed": 9, "locks": 70, "sides": 5, "flow": "goma", "goma": Vector3(0.0, 0.70, -0.5),
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.009, "layer_min": 0.0015, "layer_max": 0.007, "crown_locks": 0,
		"length": [0.25, 0.40], "width": [0.080, 0.100], "flat": [0.22, 0.26],
		"edge_length": [0.10, 0.16], "edge_spacing": 0.038, "fill_gap": 0.028,
		"overhang": [[0.00, 0.004], [PI, 0.004]], "tail": 0.36,
	},
	# Moño en lo alto de la cabeza, un poco hacia atrás.
	"mono": {
		"seed": 13, "locks": 70, "sides": 5, "flow": "goma", "goma": Vector3(0.0, 1.02, -0.32),
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.009, "layer_min": 0.0015, "layer_max": 0.007, "crown_locks": 0,
		"length": [0.25, 0.40], "width": [0.080, 0.100], "flat": [0.22, 0.26],
		"edge_length": [0.10, 0.16], "edge_spacing": 0.038, "fill_gap": 0.028,
		"overhang": [[0.00, 0.004], [PI, 0.004]], "bun": 0.072,
	},
	# Afro: masa redonda de rizos.
	"afro": {
		"seed": 17, "locks": 0, "crown_locks": 0, "edge_locks": false, "fill_tries": 0,
		"afro": 0.31, "afro_center": Vector3(0.0, 0.80, -0.03), "afro_bump": 0.035,
		"afro_ramp": 0.085, "cap_lift_in": 0.010,
		"hairline": [[0.00, 0.795], [0.55, 0.785], [0.90, 0.730], [1.15, 0.670],
			[1.42, 0.700], [1.95, 0.690], [2.35, 0.585], [PI, 0.525]],
	},
	# Cresta: los lados rapados y una fila de pinchos de la frente a la nuca.
	"cresta": {
		"seed": 4, "locks": 220, "sides": 4, "min_rings": 4, "ring_gap": 0.02,
		"cap_lift_edge": 0.0015, "cap_lift_in": 0.0035, "cap_blend": 0.03,
		"layer_min": 0.0002, "layer_max": 0.0006, "crown_locks": 0, "root_gap": 0.018,
		"length": [0.040, 0.060], "width": [0.034, 0.044], "flat": [0.07, 0.09],
		"edge_spacing": 0.022, "edge_length": [0.025, 0.035], "edge_width": [0.024, 0.030],
		"fill_gap": 0.02, "fill_tries": 3000, "underside": 0.2, "shade_root": 0.84, "tint": 0.94,
		"shade_cap": 0.70, "sweep": 0.0, "spikes": 15,
		"overhang": [[0.00, 0.006], [PI, 0.006]],
	},
}

var S := {}
var rng := RandomNumberGenerator.new()

# Malla de la cabeza (en coordenadas del OBJ).
var _tris := PackedVector3Array()
var _tri_normals := PackedVector3Array()
var _grid := {}
var _map_r := PackedFloat32Array()
var _map_n := PackedVector3Array()
var _drape_raw := PackedFloat32Array()
var _drape_run := PackedFloat32Array()
var _drape := PackedFloat32Array()

# Malla en construcción: el pelo y la goma.
var _v := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _idx := PackedInt32Array()
var _band := {}

# Estado de cada peinado.
var _goma := Vector3.ZERO
var _goma_n := Vector3.ZERO
var _cap_tris := []
var _cap_areas := PackedFloat32Array()
var _cap_total := 0.0
var _cap_edge := []
var _covered := {}


func _initialize() -> void:
	var styles := OS.get_cmdline_user_args()
	if styles.is_empty() or styles[0] == "todos":
		styles = PackedStringArray(ALL_STYLES)
	for style in styles:
		if not STYLES.has(style):
			push_error("Peinado desconocido: %s (hay: %s)" % [style, ", ".join(ALL_STYLES)])
			quit(1)
			return
	var hero := HeroModel.create()
	root.add_child(hero)
	await process_frame
	var t0 := Time.get_ticks_msec()
	_load_head(hero)
	print("cabeza medida en %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	for style in styles:
		t0 = Time.get_ticks_msec()
		_make(style)
		print("%s: %.1f s" % [style, (Time.get_ticks_msec() - t0) / 1000.0])
	quit()


# --- Cabeza ------------------------------------------------------------------------------

func _load_head(hero: HeroModel) -> void:
	var body: MeshInstance3D = hero.call("_skinned_mesh")
	var s: float = body.get_aabb().size.y / HeroModel.HAIR_SOURCE_HEIGHT
	var arrays := body.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0, index.size(), 3):
		var a := verts[index[i]] / s
		var b := verts[index[i + 1]] / s
		var c := verts[index[i + 2]] / s
		if (a.y + b.y + c.y) / 3.0 < 0.26:
			continue
		var t := _tris.size() / 3
		_tris.append_array([a, b, c])
		_tri_normals.append_array([normals[index[i]], normals[index[i + 1]], normals[index[i + 2]]])
		var lo := a.min(b).min(c) - Vector3.ONE * CELL * 0.5
		var hi := a.max(b).max(c) + Vector3.ONE * CELL * 0.5
		for x in range(floori(lo.x / CELL), floori(hi.x / CELL) + 1):
			for y in range(floori(lo.y / CELL), floori(hi.y / CELL) + 1):
				for z in range(floori(lo.z / CELL), floori(hi.z / CELL) + 1):
					var key := Vector3i(x, y, z)
					if not _grid.has(key):
						_grid[key] = []
					_grid[key].append(t)
	# Mapa esférico de la cabeza: el primer choque desde el centro (el cráneo, no la oreja).
	_map_r.resize(MAP_T * MAP_A)
	_map_n.resize(MAP_T * MAP_A)
	for i in MAP_T:
		var th := MAP_T_MAX * i / (MAP_T - 1)
		for j in MAP_A:
			var a := TAU * j / MAP_A - PI
			var dir := Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a))
			var hit := _raycast(HEAD_CENTER, dir, 0.12, 0.45, false)
			_map_r[i * MAP_A + j] = hit[0] if hit[0] > 0.0 else 0.45
			_map_n[i * MAP_A + j] = hit[1] if hit[0] > 0.0 else dir
	# Tabla de la caída: lo más lejos que llega el cuerpo en horizontal (orejas incluidas;
	# por debajo de los hombros, sin los brazos).
	_drape_raw.resize(DRAPE_A * DRAPE_ROWS)
	for k in DRAPE_A:
		var a := TAU * k / DRAPE_A - PI
		var dir := Vector3(sin(a), 0.0, cos(a))
		for r in DRAPE_ROWS:
			var y := DRAPE_Y0 + r * DRAPE_DY
			var o := Vector3(HEAD_CENTER.x, y, HEAD_CENTER.z)
			var hit := _raycast(o, dir, 0.0, 0.34 if y > 0.37 else 0.21, true)
			_drape_raw[k * DRAPE_ROWS + r] = maxf(hit[0], 0.0)
	# Cae recto: en cada altura, lo más ancho de lo que hay por encima. Después se suaviza.
	var run := _drape_run
	run.resize(DRAPE_A * DRAPE_ROWS)
	for k in DRAPE_A:
		var m := 0.0
		for r in range(DRAPE_ROWS - 1, -1, -1):
			m = maxf(m, _drape_raw[k * DRAPE_ROWS + r])
			run[k * DRAPE_ROWS + r] = m
	_drape_run = run
	# Lo que asoma más abajo (orejas, mejillas) ya lo aparta un poco antes, como el pelo de
	# verdad, en vez de dar un escalón.
	var ahead := PackedFloat32Array()
	ahead.resize(DRAPE_A * DRAPE_ROWS)
	for k in DRAPE_A:
		for r in DRAPE_ROWS:
			var m := 0.0
			for d in 11:
				m = maxf(m, run[k * DRAPE_ROWS + maxi(r - d, 0)] - 0.6 * d * DRAPE_DY)
			ahead[k * DRAPE_ROWS + r] = m
	_drape.resize(DRAPE_A * DRAPE_ROWS)
	for k in DRAPE_A:
		for r in DRAPE_ROWS:
			var sum := 0.0
			var n := 0
			for dk in range(-1, 2):
				for dr in range(-4, 5):
					var rr := clampi(r + dr, 0, DRAPE_ROWS - 1)
					sum += ahead[posmod(k + dk, DRAPE_A) * DRAPE_ROWS + rr]
					n += 1
			_drape[k * DRAPE_ROWS + r] = maxf(sum / n, ahead[k * DRAPE_ROWS + r] - 0.004)
	# Y sigue sin estrecharse hacia abajo.
	for k in DRAPE_A:
		for r in range(DRAPE_ROWS - 2, -1, -1):
			_drape[k * DRAPE_ROWS + r] = maxf(_drape[k * DRAPE_ROWS + r], _drape[k * DRAPE_ROWS + r + 1])


## [t, normal] del choque más cercano (o el más lejano, si last) de o + d·t con la malla,
## para t entre t0 y t1. t = -1 si no choca.
func _raycast(o: Vector3, d: Vector3, t0: float, t1: float, last: bool) -> Array:
	var best := -1.0
	var best_n := Vector3.ZERO
	var t := t0
	var prev := Vector3i(1 << 20, 0, 0)
	while t <= t1 + CELL * 0.5:
		var p := o + d * t
		var key := Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))
		t += CELL * 0.5
		if key == prev or not _grid.has(key):
			prev = key
			continue
		prev = key
		for tri: int in _grid[key]:
			var a := _tris[tri * 3]
			var e1 := _tris[tri * 3 + 1] - a
			var e2 := _tris[tri * 3 + 2] - a
			var pv := d.cross(e2)
			var det := e1.dot(pv)
			if absf(det) < 1e-12:
				continue
			var inv := 1.0 / det
			var sv := o - a
			var u := sv.dot(pv) * inv
			if u < 0.0 or u > 1.0:
				continue
			var q := sv.cross(e1)
			var v := d.dot(q) * inv
			if v < 0.0 or u + v > 1.0:
				continue
			var th := e2.dot(q) * inv
			if th < t0 or th > t1:
				continue
			if best < 0.0 or (th > best if last else th < best):
				best = th
				var n := (_tri_normals[tri * 3] * (1.0 - u - v) + _tri_normals[tri * 3 + 1] * u
					+ _tri_normals[tri * 3 + 2] * v).normalized()
				best_n = n if n.dot(d) > 0.0 else -n
		if best > 0.0 and not last and best < t - CELL:
			break
	return [best, best_n]


## Punto de la piel en la dirección de p desde el centro de la cabeza, y su normal.
func _surface(p: Vector3) -> Array:
	var dir := (p - HEAD_CENTER).normalized()
	var th := acos(clampf(dir.y, -1.0, 1.0))
	var a := atan2(dir.x, dir.z)
	var fi := clampf(th / MAP_T_MAX * (MAP_T - 1), 0.0, MAP_T - 1.001)
	var fj := (a + PI) / TAU * MAP_A
	var i0 := floori(fi)
	var j0 := floori(fj)
	var ti := fi - i0
	var tj := fj - j0
	var ja := posmod(j0, MAP_A)
	var jb := posmod(j0 + 1, MAP_A)
	var r := lerpf(lerpf(_map_r[i0 * MAP_A + ja], _map_r[i0 * MAP_A + jb], tj),
		lerpf(_map_r[(i0 + 1) * MAP_A + ja], _map_r[(i0 + 1) * MAP_A + jb], tj), ti)
	var n := (_map_n[i0 * MAP_A + ja] * (1 - ti) * (1 - tj) + _map_n[i0 * MAP_A + jb] * (1 - ti) * tj
		+ _map_n[(i0 + 1) * MAP_A + ja] * ti * (1 - tj) + _map_n[(i0 + 1) * MAP_A + jb] * ti * tj)
	return [HEAD_CENTER + dir * r, n.normalized()]


## Radio (horizontal, desde el eje de la cabeza) por el que cae el pelo en el ángulo a y la
## altura y; exact: sin suavizar (lo más ancho del cuerpo por encima de y).
func _drape_r(a: float, y: float, exact := false) -> float:
	var table := _drape_run if exact else _drape
	var fk := (a + PI) / TAU * DRAPE_A
	var fr := clampf((y - DRAPE_Y0) / DRAPE_DY, 0.0, DRAPE_ROWS - 1.001)
	var k0 := floori(fk)
	var r0 := floori(fr)
	var tk := fk - k0
	var tr := fr - r0
	var ka := posmod(k0, DRAPE_A) * DRAPE_ROWS
	var kb := posmod(k0 + 1, DRAPE_A) * DRAPE_ROWS
	return lerpf(lerpf(table[ka + r0], table[ka + r0 + 1], tr), lerpf(table[kb + r0], table[kb + r0 + 1], tr), tk)


func _angle(p: Vector3) -> float:
	return atan2(p.x - HEAD_CENTER.x, p.z - HEAD_CENTER.z)


static func _interp(table: Array, x: float) -> float:
	x = absf(x)
	for i in table.size() - 1:
		var x0: float = table[i][0]
		var x1: float = table[i + 1][0]
		if x <= x1:
			var t := (x - x0) / (x1 - x0)
			t = t * t * (3.0 - 2.0 * t)
			return lerpf(table[i][1], table[i + 1][1], t)
	return table[-1][1]


static func _smooth(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


func _hairline(p: Vector3) -> float:
	return _interp(S["hairline"], _angle(p))


func _volume(p: Vector3) -> float:
	if S["volume"] <= 0.0:
		return 0.0
	return S["volume"] * _smooth((p.y - _hairline(p) + 0.015) / S["volume_ramp"])


## ¿Pasa el pelo por aquí a caer recto? (Por debajo de lo más ancho de la cabeza.)
func _drapes(p: Vector3) -> bool:
	if not _drape_side(p) or p.y > 0.80:
		return false
	var rr := Vector2(p.x - HEAD_CENTER.x, p.z - HEAD_CENTER.z).length()
	return rr < _drape_r(_angle(p), p.y, true) - 0.004


## ¿Es un lado de la cabeza por el que cae el pelo?
func _drape_side(p: Vector3) -> bool:
	return S["drape"] and absf(_angle(p)) >= S["drape_from"]


# --- Malla -------------------------------------------------------------------------------

func _vert(p: Vector3, shade: float, uv: Vector2) -> int:
	_v.append(p)
	_c.append(Color(shade, shade, shade))
	_uv.append(uv)
	return _v.size() - 1


## Triángulo con la cara de delante mirando hacia fuera de `inside` (en Godot, las caras de
## delante van en el sentido de las agujas del reloj).
func _tri(a: int, b: int, c: int, inside: Vector3) -> void:
	var out := (_v[a] + _v[b] + _v[c]) / 3.0 - inside
	if (_v[b] - _v[a]).cross(_v[c] - _v[a]).dot(out) > 0.0:
		_idx.append_array([a, c, b])
	else:
		_idx.append_array([a, b, c])


## Tubo de sección como una hoja (lomo arriba, más plano por debajo) por los centros dados;
## normals: hacia dónde queda «arriba» en cada anillo; widths: el ancho en cada anillo. El
## último anillo es la punta.
func _tube(centers: Array, normals: Array, widths: Array, flat: float, underside: float,
		tint: float, sides: int, shade_root: float, tip := true) -> void:
	var count := centers.size()
	var rings := []
	for i in count:
		var c: Vector3 = centers[i]
		var t: Vector3 = (centers[mini(i + 1, count - 1)] - centers[maxi(i - 1, 0)]).normalized()
		var b: Vector3 = t.cross(normals[i]).normalized()
		var nn := b.cross(t).normalized()
		var s := float(i) / (count - 1)
		var shade := (shade_root + (1.0 - shade_root) * pow(s, 0.7)) * tint
		if tip and i == count - 1:
			rings.append([_vert(c, shade, Vector2(0.5, s))])
			continue
		var w: float = widths[i]
		var ring := []
		for k in sides:
			var ang := TAU * k / sides
			var up := sin(ang)
			var off := b * cos(ang) * w * 0.5 + nn * up * w * flat * 0.5 * (1.0 if up > 0.0 else underside)
			ring.append(_vert(c + off, shade, Vector2(float(k) / sides, s)))
		rings.append(ring)
	for i in count - 1:
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var mid: Vector3 = (centers[i] + centers[i + 1]) * 0.5
		for k in sides:
			var k2 := (k + 1) % sides
			if r1.size() == 1:
				_tri(r0[k], r0[k2], r1[0], mid)
			else:
				_tri(r0[k], r0[k2], r1[k2], mid)
				_tri(r0[k], r1[k2], r1[k], mid)


## Rejilla de puntos (filas × columnas, las columnas cerradas en anillo si wrap) como
## superficie; inside: punto por dentro; double: también la cara de dentro, más oscura.
func _sheet(points: Array, shades: Array, inside: Vector3, wrap: bool, double := false) -> void:
	for side in (2 if double else 1):
		var ids := []
		for r in points.size():
			var row := []
			for c in points[r].size():
				var shade: float = shades[r][c] * (0.85 if side == 1 else 1.0)
				row.append(_vert(points[r][c], shade, Vector2.ZERO))
			ids.append(row)
		for r in points.size() - 1:
			var cols: int = points[r].size()
			for c in (cols if wrap else cols - 1):
				var c2 := (c + 1) % cols
				var a: int = ids[r][c]
				var b: int = ids[r][c2]
				var d: int = ids[r + 1][c]
				var e: int = ids[r + 1][c2]
				var p0: Vector3 = (_v[a] + _v[e]) * 0.5
				var into := inside if side == 0 else p0 * 2.0 - inside
				_tri(a, b, e, into)
				_tri(a, e, d, into)


func _reset() -> void:
	_v = PackedVector3Array()
	_c = PackedColorArray()
	_uv = PackedVector2Array()
	_idx = PackedInt32Array()
	_covered = {}


func _take_mesh() -> ArrayMesh:
	var normals := PackedVector3Array()
	normals.resize(_v.size())
	for i in range(0, _idx.size(), 3):
		var a := _v[_idx[i]]
		var n := -(_v[_idx[i + 1]] - a).cross(_v[_idx[i + 2]] - a)
		for k in 3:
			normals[_idx[i + k]] += n
	for i in normals.size():
		normals[i] = normals[i].normalized() if normals[i].length() > 1e-12 else Vector3.UP
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = _c
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_INDEX] = _idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	print("  %d vértices, %d triángulos" % [_v.size(), _idx.size() / 3])
	_reset()
	return mesh


# --- Peinado -----------------------------------------------------------------------------

func _make(style: String) -> void:
	S = BASE.duplicate(true)
	S.merge(STYLES[style], true)
	rng.seed = S["seed"]
	_reset()
	if S["flow"] == "goma":
		var g := _surface(S["goma"])
		_goma = g[0]
		_goma_n = g[1]
	_build_cap()
	if S["locks"] > 0:
		_scalp_locks()
	if S.has("tail"):
		_ponytail()
	if S.has("bun"):
		_bun()
	if S.has("spikes"):
		_spikes()
	if S["drape"]:
		_curtain()
	var hair_mesh := _take_mesh()
	var scene := Node3D.new()
	scene.name = "Pelo_" + style
	var hair := MeshInstance3D.new()
	hair.name = "Pelo"
	hair.mesh = hair_mesh
	var mat := StandardMaterial3D.new()
	mat.resource_name = "Pelo"
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.75
	hair_mesh.surface_set_material(0, mat)
	scene.add_child(hair)
	hair.owner = scene
	if not _band.is_empty():
		_v = _band["v"]
		_c = _band["c"]
		_uv = _band["uv"]
		_idx = _band["idx"]
		_band = {}
		var band_mesh := _take_mesh()
		var band_mat := StandardMaterial3D.new()
		band_mat.resource_name = "Goma"
		band_mat.albedo_color = Color(0.86, 0.22, 0.36)
		band_mat.roughness = 0.5
		band_mesh.surface_set_material(0, band_mat)
		var band := MeshInstance3D.new()
		band.name = "Goma"
		band.mesh = band_mesh
		scene.add_child(band)
		band.owner = scene
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(scene, state)
	if err == OK:
		err = doc.write_to_filesystem(state, ProjectSettings.globalize_path(OUT_PATH % style))
	if err != OK:
		push_error("No se pudo exportar %s (%d)" % [style, err])
	else:
		print("  exportado ", OUT_PATH % style)
	scene.free()


## Casquete: la piel por encima de la línea del pelo, separada poco en el borde y más hacia
## dentro. Es una rejilla por ángulo alrededor de la cabeza (columnas) y distancia desde la
## coronilla hasta la línea del pelo (filas).
func _build_cap() -> void:
	var cols := 120 if not S.has("afro") else 180
	var rows := 30 if not S.has("afro") else 56
	var grid := []  # [fila][columna] = punto de la piel
	var normals := []
	for r in rows + 1:
		grid.append([])
		normals.append([])
	for k in cols:
		var a := TAU * k / cols - PI
		# Ángulo desde arriba en el que la piel baja hasta la línea del pelo.
		var lo := 0.2
		var hi := 2.5
		for _i in 30:
			var mid := (lo + hi) * 0.5
			var p: Vector3 = _surface(HEAD_CENTER + Vector3(sin(mid) * sin(a), cos(mid), sin(mid) * cos(a)))[0]
			if p.y > _hairline(p):
				lo = mid
			else:
				hi = mid
		for r in rows + 1:
			var th := lo * float(r) / rows
			var sn := _surface(HEAD_CENTER + Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a)))
			grid[r].append(sn[0])
			normals[r].append(sn[1])
	# Distancia de cada punto al borde, bajando por su columna.
	var dist := []
	for r in rows + 1:
		dist.append([])
		dist[r].resize(cols)
	for k in cols:
		dist[rows][k] = 0.0
		for r in range(rows - 1, -1, -1):
			dist[r][k] = dist[r + 1][k] + (grid[r][k] - grid[r + 1][k]).length()
	_cap_edge = []
	for k in cols:
		_cap_edge.append(grid[rows][k])
	# Triángulos de la piel para repartir raíces.
	_cap_tris = []
	_cap_areas = PackedFloat32Array()
	_cap_total = 0.0
	for r in rows:
		for k in cols:
			var k2 := (k + 1) % cols
			for tri in [[grid[r][k], grid[r][k2], grid[r + 1][k2]], [grid[r][k], grid[r + 1][k2], grid[r + 1][k]]]:
				var area: float = 0.5 * (tri[1] - tri[0]).cross(tri[2] - tri[0]).length()
				if area > 1e-9:
					_cap_tris.append(tri)
					_cap_areas.append(area)
					_cap_total += area
	# Bultos del afro: rizos repartidos por direcciones.
	# Bultos del afro: rizos grandes y, encima, otros pequeños, por direcciones desde su centro.
	var curls := []
	var small := []
	if S.has("afro"):
		for list in [[curls, 170, 0.15, 0.23], [small, 420, 0.06, 0.10]]:
			while list[0].size() < list[1]:
				var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))
				if d.length() > 0.05 and d.length() <= 1.0:
					list[0].append([d.normalized(), rng.randf_range(list[2], list[3])])
	var points := []
	var shades := []
	for r in rows + 1:
		points.append([])
		shades.append([])
		for k in cols:
			var t := _smooth(dist[r][k] / S["cap_blend"])
			var p: Vector3 = grid[r][k]
			var n: Vector3 = normals[r][k]
			var lift: float = S["cap_lift_edge"] + (S["cap_lift_in"] - S["cap_lift_edge"]) * t + _volume(p) * 0.85 * t
			var shade: float = S["shade_cap"] + 0.10 * t
			if S.has("afro"):
				# Hasta una esfera alrededor de la cabeza, con bultos de rizos.
				var ca: Vector3 = S["afro_center"]
				var dir := (p - ca).normalized()
				var bump := 0.0
				var bump2 := 0.0
				for curl in curls:
					var ang: float = acos(clampf(dir.dot(curl[0]), -1.0, 1.0))
					bump = maxf(bump, 1.0 - pow(ang / curl[1], 2.0))
				for curl in small:
					var ang: float = acos(clampf(dir.dot(curl[0]), -1.0, 1.0))
					bump2 = maxf(bump2, 1.0 - pow(ang / curl[1], 2.0))
				var b := bump * 0.7 + bump2 * 0.3
				var ramp := _smooth(dist[r][k] / S["afro_ramp"])
				var out := maxf(0.0, (ca + dir * S["afro"] - p).dot(n))
				lift += (out + S["afro_bump"] * (b - 0.6)) * ramp
				shade = lerpf(0.40, 1.0, b) * lerpf(0.7, 1.0, ramp)
			points[r].append(p + n * lift)
			shades[r].append(shade)
	# La fila de la coronilla es un solo punto: la rejilla la trata como una tira degenerada.
	_sheet(points, shades, HEAD_CENTER, true)


func _random_cap_point() -> Vector3:
	var x := rng.randf() * _cap_total
	var acc := 0.0
	var tri: Array = _cap_tris[-1]
	for i in _cap_areas.size():
		acc += _cap_areas[i]
		if acc >= x:
			tri = _cap_tris[i]
			break
	var u := rng.randf()
	var v := rng.randf()
	if u + v > 1.0:
		u = 1.0 - u
		v = 1.0 - v
	return _surface(tri[0] + (tri[1] - tri[0]) * u + (tri[2] - tri[0]) * v)[0]


## Dirección del pelo en p, pegada a la superficie.
func _flow(p: Vector3, n: Vector3) -> Vector3:
	var d: Vector3
	if S["flow"] == "goma":
		d = _goma - p
	else:
		var r := p - WHORL
		d = r.normalized()
		# Cerca de la coronilla gira en espiral (remolino) en vez de salir en estrella.
		d += n.cross(r).normalized() * 1.1 * maxf(0.0, 1.0 - r.length() / 0.16)
		var front := maxf(0.0, cos(_angle(p)))
		if S["part"] is float:
			# Raya: el pelo de delante se aparta a cada lado de ella.
			d += Vector3(signf(p.x - S["part"]) * 0.9, 0, 0.0) * front * front
		else:
			# El flequillo se peina un poco hacia un lado.
			d += Vector3(S["sweep"], 0, 0) * front * front
		# Hacia abajo cuanto más lejos de la coronilla.
		d += Vector3(0, -0.6, 0) * maxf(0.0, (WHORL.y - p.y) / 0.3)
	d -= n * d.dot(n)
	if d.length() < 1e-6:
		d = Vector3(0, 0, 1) - n * n.z
	return d.normalized()


func _stops(p: Vector3) -> bool:
	if S["flow"] == "goma" and p.distance_to(_goma) < 0.03:
		return true
	return p.y < _hairline(p) - _interp(S["overhang"], _angle(p))


## Camino de un mechón por la piel: [puntos, normales, índice desde el que cae recto o -1].
func _grow(root: Vector3, length: float, jitter_amount: float) -> Array:
	var pts := [root]
	var nrm := [_surface(root)[1]]
	var p := root
	var travelled := 0.0
	var step := 0.008
	var jitter := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * jitter_amount
	while travelled < length:
		var sn := _surface(p)
		var loc: Vector3 = sn[0]
		var n: Vector3 = sn[1]
		var d := _flow(loc, n) + jitter - n * jitter.dot(n)
		p = loc + d.normalized() * step
		travelled += step
		var sn2 := _surface(p)
		if _stops(sn2[0]):
			# Donde el pelo cae, al llegar al borde cae recto desde ahí.
			if _drape_side(sn2[0]) and pts.size() > 1:
				return [pts, nrm, pts.size() - 1]
			break
		pts.append(sn2[0])
		nrm.append(sn2[1])
		if _drapes(sn2[0]):
			return [pts, nrm, pts.size() - 1]
	return [pts, nrm, -1]


func _resample(pts: Array, count: int) -> Array:
	var lengths := [0.0]
	for i in pts.size() - 1:
		lengths.append(lengths[-1] + (pts[i + 1] - pts[i]).length())
	var total: float = lengths[-1]
	var out := []
	var j := 0
	for i in count:
		var target := total * i / (count - 1)
		while j < pts.size() - 2 and lengths[j + 1] < target:
			j += 1
		var seg: float = lengths[j + 1] - lengths[j]
		var t: float = 0.0 if seg < 1e-9 else (target - lengths[j]) / seg
		out.append(pts[j].lerp(pts[j + 1], t))
	return out


func _layer_for(root: Vector3) -> float:
	var t: float
	if S["flow"] == "goma":
		# Hacia la goma: encima el que viene de más lejos.
		t = 1.0 - minf(1.0, root.distance_to(_goma) / 0.45)
	else:
		t = minf(1.0, (root - WHORL).length() / 0.42)
	return S["layer_min"] + (S["layer_max"] - S["layer_min"]) * (1.0 - t)


## Un mechón: tira aplanada que se afila hacia la punta. Devuelve false si no cabe.
## tuck: 0..1, cuánto baja la punta hacia la piel (los de la línea del pelo).
## tuft: cuánto se levanta la punta de la cabeza (mechones de punta).
## root_lift: altura de la raíz sobre la piel (por defecto, dentro del casquete);
## root_width: ancho de la raíz (fracción del ancho del mechón).
func _lock(root: Vector3, length: float, width: float, flatness: float, tuck: float,
		layer: float, jitter_amount: float, tuft := 0.0, root_lift := -1.0, root_width := 0.55) -> bool:
	var grown := _grow(root, length, jitter_amount)
	var raw: Array = grown[0]
	var raw_n: Array = grown[1]
	var drape_at: int = grown[2]
	if drape_at >= 0:
		# Desde aquí cae recto hasta el bajo, con una onda suave de lado.
		var start: Vector3 = raw[drape_at]
		var a0 := _angle(start)
		var hem := _interp(S["hem"], a0) + rng.randf_range(-0.015, 0.015)
		var phase := rng.randf() * TAU
		var amp: float = S["sway"] * rng.randf_range(0.5, 1.0)
		var y := start.y - 0.012
		while y > hem:
			var a := a0 + amp * sin(phase + (start.y - y) * 9.0) / 0.25
			var r := _drape_r(a, y)
			raw.append(Vector3(HEAD_CENTER.x + sin(a) * r, y, HEAD_CENTER.z + cos(a) * r))
			raw_n.append(Vector3(sin(a), 0.0, cos(a)))
			y -= 0.012
	if raw.size() < 4:
		return false
	for i in range(1, raw.size()):
		var key := Vector3i((raw[i] / S["fill_gap"]).floor())
		_covered[key] = true
	# Altura de cada punto sobre la piel.
	var lengths := [0.0]
	for i in raw.size() - 1:
		lengths.append(lengths[-1] + (raw[i + 1] - raw[i]).length())
	var total: float = lengths[-1]
	var vol_drape := _volume(raw[drape_at]) if drape_at >= 0 else 0.0
	var centers := []
	for i in raw.size():
		var s: float = lengths[i] / total
		var loc: Vector3 = raw[i]
		var n: Vector3 = raw_n[i]
		var draped := drape_at >= 0 and i >= drape_at
		var below := 0.0 if draped else maxf(0.0, _hairline(loc) - loc.y)
		var base: float = S["cap_lift_in"] * 0.55 - (S["cap_lift_in"] * 0.55 - 0.0025) * tuck * pow(s, 1.5)
		var rise := _smooth(s / 0.25) if drape_at < 0 else _smooth(lengths[i] / 0.06)
		var lift: float = base + layer * rise + 0.15 * below + (vol_drape if draped else _volume(loc))
		var flare := clampf((s - 0.45) / 0.55, 0.0, 1.0)
		lift += S["curl_out"] * flare * flare * (1.0 - tuck) + tuft * pow(s, 1.4)
		if draped:
			lift -= S["curl_in"] * _smooth((s - 0.82) / 0.18)
		if root_lift >= 0.0:
			lift = lerpf(root_lift, lift, _smooth(s / 0.2))
		elif i == 0:
			lift = S["cap_lift_in"] * 0.4 + _volume(loc) * 0.6
		centers.append(loc + n * lift)
	var count := maxi(S["min_rings"], int(total / S["ring_gap"]) + 1)
	var ring_c := _resample(centers, count)
	var ring_n := _resample(raw_n, count)
	for i in count:
		ring_n[i] = (ring_n[i] as Vector3).normalized()
	# Onda de lado: el mechón se curva hacia un lado y la punta vuelve un poco.
	if S["curl_side"] > 0.0:
		var wave := (-1.0 if rng.randf() < 0.5 else 1.0) * rng.randf_range(0.6, 1.0)
		for i in range(1, count):
			var s := float(i) / (count - 1)
			var t: Vector3 = (ring_c[mini(i + 1, count - 1)] - ring_c[i - 1]).normalized()
			var side: Vector3 = t.cross(ring_n[i]).normalized()
			ring_c[i] += side * wave * S["curl_side"] * sin(PI * s * 1.25)
	var widths := []
	for i in count:
		var s := float(i) / (count - 1)
		widths.append(width * pow(1.0 - pow(s, S["tip_sharpness"]), 0.7) * lerpf(root_width, 1.0, _smooth(s / 0.15)))
	_tube(ring_c, ring_n, widths, flatness, S["underside"], rng.randf_range(S["tint"], 1.0),
		S["sides"], S["shade_root"])
	return true


func _scalp_locks() -> void:
	# Raíces repartidas por toda la cabeza, separadas entre sí.
	var roots := []
	var tries := 0
	while roots.size() < S["locks"] and tries < S["locks"] * 400:
		tries += 1
		var p := _random_cap_point()
		# Pocas pegadas al borde, salvo en el flequillo: para eso está la fila del borde.
		if p.y - _hairline(p) < 0.03 and (cos(_angle(p)) < 0.7 or S["flow"] == "goma"):
			continue
		# En el pelo que cae, nada que nazca por debajo de lo más ancho (lo tapa la cortina).
		if _drapes(p):
			continue
		var ok := true
		for q in roots:
			if p.distance_to(q) < S["root_gap"]:
				ok = false
				break
		if ok:
			roots.append(p)
	var made := 0
	# Peinado hacia atrás: la raíz mira a la frente, así que va afilada y metida.
	var pulled: bool = S["flow"] == "goma"
	var root_lift: float = S["cap_lift_in"] * 0.5 if pulled else -1.0
	var root_width := 0.25 if pulled else 0.55
	for p in roots:
		made += int(_lock(p, rng.randf_range(S["length"][0], S["length"][1]),
			rng.randf_range(S["width"][0], S["width"][1]), rng.randf_range(S["flat"][0], S["flat"][1]),
			0.0, _layer_for(p), 0.12, 0.0, root_lift, root_width))
	# Remolino de la coronilla.
	for k in S["crown_locks"]:
		var ang: float = TAU * k / S["crown_locks"]
		var sn := _surface(WHORL)
		var tangent: Vector3 = (sn[1] as Vector3).cross(Vector3.RIGHT).normalized()
		var root_p: Vector3 = _surface(sn[0] + tangent.rotated(sn[1], ang) * 0.018)[0]
		made += int(_lock(root_p, rng.randf_range(0.11, 0.15) * (2.0 if S["drape"] else 1.0),
			rng.randf_range(0.060, 0.075), rng.randf_range(0.24, 0.30), 0.0, S["layer_max"] + 0.003, 0.05))
	# Fila de la línea del pelo: mechones cortos que tapan el borde del casquete.
	if S["edge_locks"]:
		var pts := []
		for p in _cap_edge:
			var far := true
			for q in pts:
				if p.distance_to(q) < S["edge_spacing"]:
					far = false
					break
			if far:
				pts.append(p)
		for p in pts:
			var sn := _surface(p)
			if pulled:
				# Peinado hacia atrás: nace justo en la línea del pelo, metido en la piel.
				var root_p: Vector3 = _surface(sn[0] + _flow(sn[0], sn[1]) * 0.006)[0]
				made += int(_lock(root_p, rng.randf_range(S["edge_length"][0], S["edge_length"][1]),
					rng.randf_range(S["edge_width"][0], S["edge_width"][1]), rng.randf_range(0.20, 0.24),
					0.0, S["layer_min"] * 0.5, 0.06, 0.0, 0.0008, 0.15))
				continue
			var root_p: Vector3 = _surface(sn[0] - _flow(sn[0], sn[1]) * 0.035)[0]
			made += int(_lock(root_p, rng.randf_range(S["edge_length"][0], S["edge_length"][1]),
				rng.randf_range(S["edge_width"][0], S["edge_width"][1]), rng.randf_range(0.20, 0.24),
				1.0, S["layer_min"] * 0.5, 0.10))
	# Huecos: donde el casquete quede a la vista, otro mechón que nazca un poco más arriba.
	var filled := 0
	for _i in S["fill_tries"]:
		var p := _random_cap_point()
		if p.y - _hairline(p) < 0.015 or _drapes(p):
			continue
		if _covered.has(Vector3i((p / S["fill_gap"]).floor())):
			continue
		var sn := _surface(p)
		var root_p: Vector3 = _surface(p - _flow(sn[0], sn[1]) * 0.035)[0]
		if _lock(root_p, rng.randf_range(S["length"][0], S["length"][1]) * 0.7,
				rng.randf_range(S["width"][0] * 0.92, S["width"][1] * 0.94),
				rng.randf_range(S["flat"][0], S["flat"][1]), 0.0, _layer_for(root_p), 0.10, 0.0,
				root_lift, root_width):
			made += 1
			filled += 1
	print("  mechones: %d (huecos rellenados: %d)" % [made, filled])


## Cortina por debajo del pelo que cae, por las dos caras: tapa los huecos entre mechones.
func _curtain() -> void:
	var cols := 72
	var from: float = S["curtain_from"]
	var points := []
	var shades := []
	var rows := 24
	var lift: float = S["cap_lift_in"] * 0.9 + S["volume"] * 0.85
	for r in rows + 1:
		points.append([])
		shades.append([])
	for c in cols + 1:
		# De un lado al otro pasando por la nuca.
		var a := from + (TAU - 2.0 * from) * c / cols
		a = wrapf(a, -PI, PI)
		var top := _drape_top(a) + 0.03
		var hem := _interp(S["hem"], a) + 0.03
		# En los bordes de los lados se mete un poco, para que lo tapen los mechones.
		var edge := 1.0 - _smooth(minf(c, cols - c) / 6.0)
		for r in rows + 1:
			var y := lerpf(top, hem, float(r) / rows)
			var rad := _drape_r(a, y) + lift - 0.02 * edge
			if r == rows:
				rad -= S["curl_in"] * 0.6
			points[r].append(Vector3(HEAD_CENTER.x + sin(a) * rad, y, HEAD_CENTER.z + cos(a) * rad))
			shades[r].append(0.6)
	_sheet(points, shades, Vector3(HEAD_CENTER.x, 0.5, HEAD_CENTER.z), false, true)
	# Mechones por encima de toda la cortina, en dos capas, para que no se vea.
	var made := 0
	for layer in 2:
		var a := from + 0.09 * layer
		while a < TAU - from:
			var aa := wrapf(a + rng.randf_range(-0.03, 0.03), -PI, PI)
			var th := _drape_elevation(aa) - 0.22
			var root_p: Vector3 = _surface(HEAD_CENTER + Vector3(sin(th) * sin(aa), cos(th), sin(th) * cos(aa)))[0]
			made += int(_lock(root_p, 0.25, rng.randf_range(S["width"][0], S["width"][1]) * 1.1,
				rng.randf_range(S["flat"][0], S["flat"][1]), 0.0, S["layer_min"] + 0.002 * layer, 0.02))
			a += 0.13
	print("  mechones de la cortina: %d" % made)


## Ángulo desde arriba (en el mapa de la cabeza) en el que el pelo empieza a caer recto.
func _drape_elevation(a: float) -> float:
	var th := 1.0
	while th < 2.4:
		var p: Vector3 = _surface(HEAD_CENTER + Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a)))[0]
		var rr := Vector2(p.x - HEAD_CENTER.x, p.z - HEAD_CENTER.z).length()
		if rr < _drape_r(a, p.y, true) - 0.004 or p.y < _hairline(p) - _interp(S["overhang"], a):
			return th
		th += 0.01
	return th


## Altura a la que el pelo empieza a caer recto en el ángulo a.
func _drape_top(a: float) -> float:
	var th := _drape_elevation(a)
	return (_surface(HEAD_CENTER + Vector3(sin(th) * sin(a), cos(th), sin(th) * cos(a)))[0] as Vector3).y


## Anillo (toro) alrededor de `axis` en `center`, en la malla de la goma.
func _band_ring(center: Vector3, axis: Vector3, radius: float, thick: float) -> void:
	var save := [_v, _c, _uv, _idx]
	if _band.is_empty():
		_band = {"v": PackedVector3Array(), "c": PackedColorArray(), "uv": PackedVector2Array(), "idx": PackedInt32Array()}
	_v = _band["v"]
	_c = _band["c"]
	_uv = _band["uv"]
	_idx = _band["idx"]
	var b1 := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var b2 := axis.cross(b1).normalized()
	var segs := 20
	var around := 8
	var ids := []
	for i in segs:
		var ang := TAU * i / segs
		var dir := b1 * cos(ang) + b2 * sin(ang)
		var ring := []
		for k in around:
			var ph := TAU * k / around
			ring.append(_vert(center + dir * (radius + cos(ph) * thick) + axis * sin(ph) * thick * 1.4, 1.0, Vector2.ZERO))
		ids.append(ring)
	for i in segs:
		var i2 := (i + 1) % segs
		var ang := TAU * (i + 0.5) / segs
		var inner := center + (b1 * cos(ang) + b2 * sin(ang)) * radius
		for k in around:
			var k2 := (k + 1) % around
			_tri(ids[i][k], ids[i2][k], ids[i2][k2], inner)
			_tri(ids[i][k], ids[i2][k2], ids[i][k2], inner)
	_band = {"v": _v, "c": _c, "uv": _uv, "idx": _idx}
	_v = save[0]
	_c = save[1]
	_uv = save[2]
	_idx = save[3]


## Marco a lo largo de una curva (transporte paralelo).
static func _frames(axis: Array, first: Vector3) -> Array:
	var out := []
	var b := first
	for i in axis.size():
		var t: Vector3 = (axis[mini(i + 1, axis.size() - 1)] - axis[maxi(i - 1, 0)]).normalized()
		b = (b - t * b.dot(t)).normalized()
		out.append([t, b, t.cross(b).normalized()])
	return out


func _bezier(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: float) -> Vector3:
	var u := 1.0 - t
	return p0 * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + p3 * t * t * t


## Coleta: mechones alrededor de un eje que sale de la goma hacia atrás y cae.
func _ponytail() -> void:
	var length: float = S["tail"]
	var base := _goma + _goma_n * 0.012
	var out := Vector3(_goma_n.x, 0.0, _goma_n.z).normalized()
	var p1 := base + (_goma_n + Vector3.UP * 0.35).normalized() * 0.09
	var p2 := base + out * 0.12 + Vector3.DOWN * 0.10
	var p3 := base + out * 0.08 + Vector3.DOWN * length
	var steps := 24
	var axis := []
	for i in steps + 1:
		axis.append(_bezier(base, p1, p2, p3, float(i) / steps))
	var frames := _frames(axis, Vector3.RIGHT)
	var radius := func(s: float) -> float:
		return lerpf(0.030, 0.068, _smooth(s / 0.25)) * (1.0 - 0.72 * _smooth((s - 0.55) / 0.45))
	# Alma de la coleta (para que no se vea a través) y mechones alrededor.
	var core_c := []
	var core_n := []
	var core_w := []
	for i in axis.size():
		var s := float(i) / steps
		core_c.append(axis[i])
		core_n.append(frames[i][1])
		core_w.append(radius.call(s) * 1.5)
	_tube(core_c, core_n, core_w, 1.0, 1.0, 0.85, 8, 0.5)
	var locks := 16
	for l in locks:
		var ph := TAU * l / locks + rng.randf_range(-0.15, 0.15)
		var twist := rng.randf_range(0.5, 0.9)
		var tint := rng.randf_range(0.86, 1.0)
		var end := steps - rng.randi_range(0, 3)
		var cs := []
		var ns := []
		var ws := []
		for i in end + 1:
			var s := float(i) / steps
			var ang := ph + twist * s * PI
			var radial: Vector3 = frames[i][1] * cos(ang) + frames[i][2] * sin(ang)
			cs.append(axis[i] + radial * radius.call(s) * 0.62)
			ns.append(radial)
			ws.append(TAU * radius.call(s) / locks * 2.1 * (1.0 - pow(float(i) / end, 3.0) * 0.6))
		_tube(cs, ns, ws, 0.4, 0.6, tint, 5, 0.6)
	_band_ring(base + _goma_n * 0.004, _goma_n, 0.028, 0.009)


## Moño: una bola con mechones enrollados alrededor, sobre la goma.
func _bun() -> void:
	var radius: float = S["bun"]
	var center := _goma + _goma_n * radius * 0.75
	# Bola de dentro.
	var points := []
	var shades := []
	var b1 := _goma_n.cross(Vector3.RIGHT).normalized()
	var b2 := _goma_n.cross(b1).normalized()
	for r in 13:
		var th := PI * r / 12
		points.append([])
		shades.append([])
		for c in 20:
			var ph := TAU * c / 20
			var dir := _goma_n * cos(th) + (b1 * cos(ph) + b2 * sin(ph)) * sin(th)
			points[r].append(center + dir * radius * 0.9)
			shades[r].append(0.55)
	_sheet(points, shades, center, true)
	# Mechones enrollados: arcos sobre la bola en planos distintos.
	for l in 11:
		var axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var u := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
		var w := axis.cross(u)
		var span := rng.randf_range(1.3, 1.7) * PI
		var start := rng.randf() * TAU
		var cs := []
		var ns := []
		var ws := []
		var count := 22
		for i in count:
			var s := float(i) / (count - 1)
			var ang := start + span * s
			var dir := u * cos(ang) + w * sin(ang)
			var lift := 1.0 + 0.10 * sin(PI * s)
			cs.append(center + dir * radius * lift)
			ns.append(dir)
			ws.append(0.060 * pow(sin(PI * clampf(s * 1.08, 0.0, 1.0)), 0.5) + 0.004)
		_tube(cs, ns, ws, 0.35, 0.5, rng.randf_range(0.86, 1.0), 5, 0.75)
	_band_ring(_goma + _goma_n * 0.012, _goma_n, radius * 0.55, 0.010)


## Cresta: pinchos por el centro de la cabeza, de la frente a la nuca, echados hacia atrás.
func _spikes() -> void:
	var count: int = S["spikes"]
	for i in count:
		var s := float(i) / (count - 1)
		# De la frente (arriba y delante) a la nuca, por la línea del centro.
		var th := lerpf(0.95, -1.75, s)
		var x := 0.012 * (1.0 if i % 2 == 0 else -1.0)
		var sn := _surface(HEAD_CENTER + Vector3(x, cos(th), sin(th)))
		var root_p: Vector3 = sn[0]
		var n: Vector3 = sn[1]
		var back := Vector3(0, -sin(th), cos(th)) * -1.0
		back = (back - n * back.dot(n)).normalized()
		var length := lerpf(0.10, 0.17, sin(PI * clampf(s * 1.1, 0.0, 1.0))) * rng.randf_range(0.9, 1.05)
		var dir := (n * 0.85 + back * 0.55).normalized()
		var cs := []
		var ns := []
		var ws := []
		var rings := 7
		for k in rings:
			var t := float(k) / (rings - 1)
			# Se curva un poco hacia atrás al subir.
			var p := root_p - n * 0.01 + dir * length * t + back * length * 0.25 * t * t
			cs.append(p)
			ns.append(Vector3.RIGHT)
			ws.append(lerpf(0.075, 0.0, pow(t, 1.3)) + 0.004)
		_tube(cs, ns, ws, 0.45, 0.45, rng.randf_range(0.88, 1.0), 6, 0.6)
