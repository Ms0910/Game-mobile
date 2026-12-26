class_name GearLook
extends RefCounted
## Aspecto de cada arma y cada armadura (por su id de GameData.GEAR). Parten de los modelos de iniciado: se retiñen con
## assets/shaders/equipo_modelo.gdshader y se les cambian o añaden piezas hechas con Forge. El mango de la espada, el cuerpo del arco
## y el de la varita son siempre los mismos, porque las manos están ajustadas a ellos. Lo demás que se ve puesto, en HeroGear.

const EMBER := Color("ff5a1e")
const VIOLET := Color("a45cff")
const STORM := Color("6fb8ff")
const ICE := Color("7ff0ff")

## Armadura: cómo se retiñe (valores del shader).
const ARMORS := {
	"tunica_musgo": {"base": Color("4a4a2c"), "metal_tint": Color("5c5a3c"), "pattern": 2, "second": Color("37501c"), "size": 7.0, "rough": 0.95, "gain": 2.2},
	"tunica_aprendiz": {"base": Color("2e3b66"), "metal_tint": Color("b9c4da"), "rough": 0.9, "gain": 2.5, "glow": Color("6fa8ff"), "rim": 0.10},
	"coraza_quitina": {"base": Color("1c2c30"), "metal_tint": Color("2c5d5a"), "pattern": 0, "rough": 0.42, "glow": Color("38c9a8"), "rim": 0.12},
	"coraza_ceniza": {"base": Color("2b2624"), "metal_tint": Color("4a413d"), "pattern": 1, "second": Color("120c0a"), "size": 13.0, "spread": 0.55, "glow": EMBER,
		"glow_power": 1.5, "rim": 0.06, "rough": 0.75},
}
## Arma: cómo se retiñe lo que queda de su modelo.
const WEAPONS := {
	"espadon_vigia": {"base": Color("3f5a35"), "metal_tint": Color("a58a55"), "rough": 0.6},
	"espadon_ceniza": {"base": Color("2a2220"), "metal_tint": Color("4a3f3c"), "glow": EMBER, "rim": 0.25},
	"hoz_cristal": {"base": Color("31526b"), "metal_tint": Color("bfe6ee"), "glow": ICE, "rim": 0.35},
	"espadon_rey": {"base": Color("3a1512"), "metal_tint": Color("d8a03c"), "glow": EMBER, "rim": 0.45},
	"arco_vigia": {"base": Color("a8763f"), "metal_tint": Color("b08d4c"), "rough": 0.55},
	"arco_sombra": {"base": Color("2c2438"), "metal_tint": Color("4b3f66"), "pattern": 1, "second": Color("08060c"), "size": 26.0, "glow": VIOLET,
		"glow_power": 2.2, "rim": 0.35},
	"baston_micelio": {"base": Color("cbb891"), "metal_tint": Color("e6d8b4"), "gain": 2.1, "rough": 0.85},
	"arco_cristal": {"base": Color("4a86a8"), "metal_tint": Color("cdf3fa"), "glow": ICE, "rim": 0.5, "rough": 0.25},
	"arco_rey": {"base": Color("3a1512"), "metal_tint": Color("d8a03c"), "pattern": 1, "second": Color("120806"), "size": 24.0, "glow": EMBER, "glow_power": 2.6, "rim": 0.35},
	"varita_cristal": {"base": Color("4a86a8"), "metal_tint": Color("cdf3fa"), "glow": ICE, "rim": 0.5, "rough": 0.25},
	"cetro_rey": {"base": Color("3a1512"), "metal_tint": Color("d8a03c"), "glow": EMBER, "rim": 0.45},
	"varita_tormenta": {"base": Color("2b3557"), "metal_tint": Color("8fb0e8"), "glow": STORM, "rim": 0.4},
}

static var _rested := {}


## Viste la malla de la armadura. Sin aspecto propio, se queda como es.
static func armor(id: String, node: MeshInstance3D) -> void:
	if not ARMORS.has(id):
		return
	node.mesh = _with_rest(node.mesh)
	var how: Dictionary = (ARMORS[id] as Dictionary).duplicate()
	how["skinned"] = true
	node.set_surface_override_material(0, _repaint(node.mesh.surface_get_material(0), how))


## Viste el modelo del arma (la escena de assets/models/equipo).
static func weapon(id: String, model: Node3D) -> void:
	if not WEAPONS.has(id):
		return
	var node := model as MeshInstance3D
	if node == null:
		node = model.find_children("*", "MeshInstance3D", true, false)[0]
	node.set_surface_override_material(0, _repaint(node.mesh.surface_get_material(0), WEAPONS[id]))
	match id:
		"espadon_vigia": _vigia(node)
		"espadon_ceniza": _ceniza(node)
		"hoz_cristal": _cristal(node)
		"espadon_rey": _rey(node)
		"arco_vigia": _tejo(node)
		"arco_sombra": _sombra(node)
		"baston_micelio": _micelio(node)
		"varita_tormenta": _tormenta(node)
		"arco_cristal": _arco_cristal(node)
		"arco_rey": _arco_rey(node)
		"varita_cristal": _varita_cristal(node)
		"cetro_rey": _cetro(node)


## La rama nudosa no usa el modelo de la espada: se construye entera, con el mismo grueso de mango.
static func branch() -> Node3D:
	var root := Node3D.new()
	var bark := Forge.material({"base": Color("7d6043"), "second": Color("4a3523"), "pattern": 4, "size": 30.0, "depth": 0.45, "rough": 0.95})
	var path := Forge.curve([Vector3(0, -0.22, 0), Vector3(0, 0.0, 0), Vector3(0.0, 0.14, 0), Vector3(0.018, 0.36, 0.01), Vector3(-0.014, 0.58, -0.008),
		Vector3(0.012, 0.80, 0.01), Vector3(0.0, 1.0, 0), Vector3(-0.02, 1.09, 0.0)], 46)
	var radii := PackedFloat32Array()
	for i in path.size():
		var y := path[i].y
		var r := lerpf(0.0165, 0.045, smoothstep(0.12, 0.95, y))
		# Nudos, y la punta redondeada.
		for knot: Vector2 in [Vector2(0.33, 0.010), Vector2(0.56, 0.013), Vector2(0.79, 0.014), Vector2(0.97, 0.018)]:
			r += knot.y * exp(-pow((y - knot.x) / 0.035, 2.0))
		radii.append(r * sqrt(clampf((1.095 - y) / 0.05, 0.0, 1.0)) if y > 1.04 else r)
	radii[0] = 0.004
	root.add_child(Forge.node(Forge.tube(path, radii, 14), bark))
	for twig: Array in [[0.56, 0.4, 0.13], [0.79, 2.6, 0.17], [0.93, 4.6, 0.14], [1.02, 1.4, 0.10]]:
		var way := Vector3(sin(twig[1]), 0, cos(twig[1]))
		var from := Vector3(0, twig[0], 0)
		var far: float = twig[2]
		var points := [from, from + way * far * 0.45 + Vector3(0, far * 0.25, 0), from + way * far * 0.7 + Vector3(0, far * 0.75, 0)]
		root.add_child(Forge.node(Forge.horn(points, 0.013, 7, 0.003), bark))
		if twig[2] > 0.12:
			var green := Forge.material({"base": Color("7da03c"), "second": Color("4c6b24"), "pattern": 7, "size": 30.0, "rough": 0.8})
			var leaf := Forge.node(Forge.leaf(0.075, 0.042), green, points[2])
			leaf.basis = Basis(Quaternion(Vector3.UP, (way + Vector3(0, 0.6, 0)).normalized()))
			root.add_child(leaf)
	return root


# --- Espadas ----------------------------------------------------------------------

## Deja solo el mango del espadón; la guarda y la hoja, nuevas.
static func _hilt(node: MeshInstance3D) -> void:
	var paint := node.get_surface_override_material(0)
	node.mesh = Forge.cut(node.mesh as ArrayMesh, func(v: Vector3) -> bool: return v.y > 0.118)
	node.set_surface_override_material(0, paint)


## Del vigía: hoja ancha y recta de acero, con una muesca por cada noche en un filo.
static func _vigia(node: MeshInstance3D) -> void:
	_hilt(node)
	var outline := [[0.13, 0.030, 0.030], [0.20, 0.052, 0.052]]
	for i in 7:
		var y := 0.30 + i * 0.085
		outline.append_array([[y - 0.012, 0.052, 0.052], [y, 0.052, 0.042], [y + 0.012, 0.052, 0.052]])
	outline.append_array([[0.94, 0.050, 0.050], [1.02, 0.043, 0.043], [1.08, 0.022, 0.022], [1.105, 0.0, 0.0]])
	node.add_child(Forge.node(Forge.blade(outline, 0.0075, 0.5), Forge.material({"base": Color("aeb9ba"), "second": Color("6f7d78"), "metal": 0.85, "rough": 0.34,
		"pattern": 7, "size": 26.0})))
	var bronze := Forge.material({"base": Color("a9853f"), "second": Color("5a4520"), "metal": 0.8, "rough": 0.45, "pattern": 7, "size": 40.0})
	for side: float in [1.0, -1.0]:
		node.add_child(Forge.node(Forge.horn([Vector3(0, 0.13, 0), Vector3(0.075 * side, 0.128, 0), Vector3(0.135 * side, 0.152, 0), Vector3(0.150 * side, 0.19, 0)], 0.019, 10, 0.007), bronze))
	node.add_child(Forge.node(Forge.gem(0.024, 0.016, 0.016), Forge.material({"base": Color("3f8f4e"), "second": Color("1d4a2a"), "rough": 0.15, "glow": Color("4fd06a"), "rim": 0.3}),
		Vector3(0, 0.137, 0.012), Vector3(PI / 2.0, 0, 0)))


## De ceniza: hoja negra y mellada, con brasas dentro.
static func _ceniza(node: MeshInstance3D) -> void:
	_hilt(node)
	var outline := [[0.13, 0.034, 0.034], [0.19, 0.060, 0.050]]
	for i in 6:
		var y := 0.24 + i * 0.125
		var w := 0.050 - i * 0.0022
		outline.append_array([[y, w, w + 0.018], [y + 0.035, w + 0.004, w - 0.006], [y + 0.085, w + 0.017, w + 0.002], [y + 0.105, w - 0.006, w + 0.008]])
	outline.append_array([[1.02, 0.030, 0.034], [1.11, 0.0, 0.0]])
	node.add_child(Forge.node(Forge.blade(outline, 0.0095, 0.35), Forge.material({"base": Color("3a3431"), "second": Color("15100e"), "metal": 0.55, "rough": 0.55,
		"pattern": 1, "size": 24.0, "depth": 0.3, "glow": EMBER, "glow_power": 3.0, "rim": 0.18})))
	var iron := Forge.material({"base": Color("35302e"), "second": Color("16110f"), "metal": 0.7, "rough": 0.5, "pattern": 7, "size": 40.0})
	for side: float in [1.0, -1.0]:
		node.add_child(Forge.node(Forge.horn([Vector3(0, 0.135, 0), Vector3(0.07 * side, 0.142, 0), Vector3(0.145 * side, 0.112, 0)], 0.021, 7), iron))
		node.add_child(Forge.node(Forge.horn([Vector3(0.03 * side, 0.14, 0), Vector3(0.075 * side, 0.175, 0), Vector3(0.088 * side, 0.235, 0)], 0.013, 6), iron))


## De cristal: una hoja de una pieza, tallada, que deja pasar la luz, con esquirlas en la guarda.
static func _cristal(node: MeshInstance3D) -> void:
	_hilt(node)
	var ice := {"base": Color("bdf3ff"), "second": Color("3f9fc4"), "metal": 0.1, "rough": 0.08, "pattern": 5, "size": 11.0, "glow": ICE, "glow_power": 0.9, "rim": 0.6}
	node.add_child(Forge.node(Forge.blade([[0.12, 0.028, 0.028], [0.24, 0.066, 0.040], [0.36, 0.044, 0.050], [0.62, 0.050, 0.038], [0.82, 0.036, 0.050], [0.97, 0.030, 0.034],
		[1.115, 0.0, 0.004]], 0.013, 0.12), Forge.material(ice)))
	var shard := Forge.material(ice)
	for spec: Array in [[0.05, 1.25, 0.12], [-0.05, -1.2, 0.13], [0.035, 0.75, 0.09], [-0.035, -0.7, 0.085]]:
		node.add_child(Forge.node(Forge.gem(0.014, 0.03, spec[2]), shard, Vector3(spec[0] * 0.5, 0.135, 0), Vector3(0, 0, -float(spec[1]))))
	node.add_child(motes(ICE, 9, Vector3(0.05, 0.42, 0.03), Vector3(0, 0.62, 0)))


## Del rey: hoja ondulada, negra y dorada, con el fuego corriendo por el centro.
static func _rey(node: MeshInstance3D) -> void:
	_hilt(node)
	var outline := []
	for i in 40:
		var t := i / 39.0
		var y := lerpf(0.13, 1.12, t)
		var w := lerpf(0.060, 0.044, t) * minf(1.0, pow((1.0 - t) / 0.16, 0.7))
		var wave := sin(t * 27.0) * 0.0095 * smoothstep(0.08, 0.2, t) * minf(1.0, (1.0 - t) / 0.2)
		outline.append([y, maxf(w + wave, 0.0), maxf(w - wave, 0.0)])
	node.add_child(Forge.node(Forge.blade(outline, 0.0095, 0.3), Forge.material({"base": Color("2c2523"), "second": Color("6a4a2c"), "metal": 0.85, "rough": 0.28, "pattern": 7,
		"size": 9.0, "glow": EMBER, "rim": 0.4})))
	# El canal encendido.
	var fire := Forge.material({"base": Color("ffb648"), "second": Color("d8430e"), "pattern": 5, "size": 26.0, "glow": Color("ff6a1c"), "glow_power": 3.2, "rim": 0.0})
	node.add_child(Forge.node(Forge.blade([[0.17, 0.012, 0.012], [0.6, 0.011, 0.011], [0.86, 0.008, 0.008], [0.97, 0.0, 0.0]], 0.0225, 0.6), fire))
	var gold := Forge.material({"base": Color("e0a942"), "second": Color("7a4d18"), "metal": 0.9, "rough": 0.32, "pattern": 7, "size": 34.0, "glow": EMBER, "rim": 0.15})
	for side: float in [1.0, -1.0]:
		node.add_child(Forge.node(Forge.horn([Vector3(0, 0.13, 0), Vector3(0.08 * side, 0.125, 0), Vector3(0.150 * side, 0.150, 0), Vector3(0.165 * side, 0.215, 0)], 0.022, 10, 0.002), gold))
		node.add_child(Forge.node(Forge.horn([Vector3(0.05 * side, 0.13, 0), Vector3(0.085 * side, 0.165, 0), Vector3(0.078 * side, 0.225, 0)], 0.013, 8), gold))
		node.add_child(Forge.node(Forge.horn([Vector3(0.09 * side, 0.13, 0), Vector3(0.125 * side, 0.110, 0), Vector3(0.135 * side, 0.075, 0)], 0.012, 8), gold))
	node.add_child(Forge.node(Forge.gem(0.030, 0.020, 0.020), Forge.material({"base": Color("ff7a2a"), "second": Color("a01c08"), "pattern": 5, "size": 40.0, "rough": 0.1, "glow": EMBER,
		"glow_power": 2.6}), Vector3(0, 0.137, 0.014), Vector3(PI / 2.0, 0, 0)))
	node.add_child(motes(Color("ff8a3a"), 14, Vector3(0.05, 0.42, 0.03), Vector3(0, 0.62, 0), 0.35))


# --- Arcos y varitas ----------------------------------------------------------------

## Por dónde va la madera del arco: su centro a cada altura.
static func _limb(mesh: Mesh, y: float) -> Vector3:
	var sum := Vector3.ZERO
	var many := 0
	for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(v.y - y) < 0.02:
			sum += v
			many += 1
	return sum / many if many > 0 else Vector3(0, y, 0)


## Del vigía: tejo claro, con vendas verdes y puntas de bronce.
static func _tejo(node: MeshInstance3D) -> void:
	var cloth := Forge.material({"base": Color("44663a"), "second": Color("2b4224"), "pattern": 7, "size": 60.0, "rough": 0.95})
	var bronze := Forge.material({"base": Color("b58d44"), "second": Color("6a4f22"), "metal": 0.8, "rough": 0.4, "pattern": 7, "size": 50.0})
	for side: float in [1.0, -1.0]:
		for i in 5:
			var at := _limb(node.mesh, side * (0.15 + i * 0.016))
			node.add_child(Forge.node(Forge.lathe([Vector2(0.021, -0.009), Vector2(0.0245, 0.0), Vector2(0.021, 0.009)], 14), cloth, at, Vector3(0.0, 0.0, 0.10 * side)))
		for y: float in [0.34, 0.49]:
			node.add_child(Forge.node(Forge.lathe([Vector2(0.015, -0.012), Vector2(0.021, -0.006), Vector2(0.021, 0.006), Vector2(0.015, 0.012)], 14), bronze, _limb(node.mesh, side * y)))
		var end := _limb(node.mesh, side * 0.64)
		node.add_child(Forge.node(Forge.horn([_limb(node.mesh, side * 0.59), end, end + Vector3(-0.035, 0.05 * side, 0), end + Vector3(-0.085, 0.055 * side, 0)], 0.015, 8, 0.002), bronze))
	var feather := Forge.material({"base": Color("d8cfb8"), "second": Color("7b6b50"), "pattern": 7, "size": 45.0})
	for i in 2:
		var plume := Forge.node(Forge.leaf(0.12, 0.026), feather, _limb(node.mesh, -0.49) + Vector3(-0.01, -0.01, 0.012 * (i * 2 - 1)), Vector3(0, 0, PI * (0.96 + 0.10 * i)))
		node.add_child(plume)


## De sombra: negro, con grietas violeta y cuchillas por fuera.
static func _sombra(node: MeshInstance3D) -> void:
	var dark := Forge.material({"base": Color("2a2338"), "second": Color("6a4fa0"), "metal": 0.75, "rough": 0.3, "pattern": 7, "size": 30.0, "glow": VIOLET, "rim": 0.5})
	for side: float in [1.0, -1.0]:
		for spec: Array in [[0.20, 0.075], [0.31, 0.10], [0.42, 0.085], [0.53, 0.07]]:
			var at := _limb(node.mesh, side * float(spec[0]))
			var far: float = spec[1]
			node.add_child(Forge.node(Forge.horn([at, at + Vector3(-far * 0.55, far * 0.35 * side, 0), at + Vector3(-far * 0.8, far * 1.1 * side, 0)], 0.0125, 6), dark))
		var end := _limb(node.mesh, side * 0.62)
		node.add_child(Forge.node(Forge.horn([end, end + Vector3(-0.02, 0.07 * side, 0), end + Vector3(-0.085, 0.12 * side, 0)], 0.013, 6), dark))
	node.add_child(Forge.node(Forge.gem(0.017, 0.028, 0.028), Forge.material({"base": Color("c79bff"), "second": Color("5a2ca0"), "pattern": 5, "size": 40.0, "rough": 0.1, "glow": VIOLET,
		"glow_power": 2.4}), _limb(node.mesh, 0.105) + Vector3(-0.016, 0, 0)))
	node.add_child(motes(VIOLET, 8, Vector3(0.05, 0.5, 0.04), Vector3.ZERO))


## De micelio: madera pálida con un ramillete de setas que alumbran en la punta.
static func _micelio(node: MeshInstance3D) -> void:
	var stem := Forge.material({"base": Color("efe4c8"), "second": Color("b9a57c"), "pattern": 7, "size": 60.0, "rough": 0.8})
	var cap := Forge.material({"base": Color("7fd6b0"), "second": Color("e9ffe9"), "pattern": 6, "size": 75.0, "rough": 0.45, "glow": Color("6dffc4"), "rim": 0.9})
	var under := Forge.material({"base": Color("d9ffe8"), "rough": 0.9, "pattern": 5, "size": 60.0, "second": Color("8fe8c0"), "glow": Color("6dffc4"), "glow_power": 1.6})
	for spec: Array in [[0.0, 0.0, 0.36, 0.046], [0.4, 0.035, 0.30, 0.030], [2.5, 0.038, 0.275, 0.026], [4.4, 0.034, 0.32, 0.024], [1.5, 0.030, 0.215, 0.019], [3.6, 0.030, 0.19, 0.017]]:
		var way := Vector3(sin(spec[0]), 0, cos(spec[0])) * float(spec[1])
		var r: float = spec[3]
		var top := Vector3(way.x, spec[2], way.z)
		node.add_child(Forge.node(Forge.horn([Vector3(way.x * 0.2, float(spec[2]) - 0.09, way.z * 0.2), Vector3(way.x * 0.9, float(spec[2]) - 0.035, way.z * 0.9), top], r * 0.26, 8, r * 0.18, 8), stem))
		var hat := Node3D.new()
		hat.position = top
		hat.rotation = Vector3(way.z, 0, -way.x) * 9.0
		hat.add_child(Forge.node(Forge.lathe([Vector2(r, -r * 0.18), Vector2(r * 1.04, -r * 0.04), Vector2(r * 0.86, r * 0.36), Vector2(r * 0.5, r * 0.66), Vector2(0.0002, r * 0.76)], 20), cap))
		hat.add_child(Forge.node(Forge.lathe([Vector2(r * 0.2, -r * 0.02), Vector2(r, -r * 0.18)], 20), under))
		node.add_child(hat)
	node.add_child(motes(Color("8dffd0"), 7, Vector3(0.05, 0.05, 0.05), Vector3(0, 0.33, 0)))


## De tormenta: un cristal afilado y tres esquirlas que giran a su alrededor.
static func _tormenta(node: MeshInstance3D) -> void:
	var look := {"base": Color("dff0ff"), "second": Color("3a6fd0"), "pattern": 5, "size": 30.0, "rough": 0.08, "glow": STORM, "glow_power": 2.2, "rim": 0.6}
	node.add_child(Forge.node(Forge.gem(0.024, 0.05, 0.085), Forge.material(look), Vector3(0, 0.335, 0)))
	var steel := Forge.material({"base": Color("7d8fb8"), "second": Color("3a4568"), "metal": 0.85, "rough": 0.3, "pattern": 7, "size": 50.0})
	for i in 3:
		var way := Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0))
		node.add_child(Forge.node(Forge.horn([way * 0.014 + Vector3(0, 0.24, 0), way * 0.045 + Vector3(0, 0.29, 0), way * 0.030 + Vector3(0, 0.365, 0)], 0.0065, 7), steel))
	var spin := Spin.new()
	spin.position = Vector3(0, 0.345, 0)
	for i in 3:
		var way := Vector3(sin(TAU * i / 3.0 + 0.5), 0, cos(TAU * i / 3.0 + 0.5))
		spin.add_child(Forge.node(Forge.gem(0.0075, 0.018, 0.026), Forge.material(look), way * 0.068 + Vector3(0, 0.012 * (i - 1), 0), Vector3(0.3, 0, 0.3)))
	node.add_child(spin)
	node.add_child(motes(STORM, 9, Vector3(0.06, 0.06, 0.06), Vector3(0, 0.34, 0)))


## De cristal: placas talladas que asoman por fuera de la madera, de mayor a menor hacia las puntas.
static func _arco_cristal(node: MeshInstance3D) -> void:
	var ice := Forge.material({"base": Color("bdf3ff"), "second": Color("3f9fc4"), "metal": 0.1, "rough": 0.08, "pattern": 5, "size": 14.0, "glow": ICE, "glow_power": 0.9,
		"rim": 0.6})
	for side: float in [1.0, -1.0]:
		for i in 6:
			var at := _limb(node.mesh, side * (0.17 + i * 0.075))
			var far := 0.085 - i * 0.008
			node.add_child(Forge.node(Forge.gem(0.012, far * 0.42, far), ice, at + Vector3(-far * 0.45, far * 0.35 * side, 0), Vector3(0, 0, (0.85 - i * 0.07) * side + (PI if side < 0.0 else 0.0))))
		var end := _limb(node.mesh, side * 0.62)
		node.add_child(Forge.node(Forge.gem(0.013, 0.05, 0.075), ice, end + Vector3(-0.03, 0.055 * side, 0), Vector3(0, 0, 0.5 * side + (PI if side < 0.0 else 0.0))))
	node.add_child(motes(ICE, 10, Vector3(0.05, 0.5, 0.04), Vector3.ZERO))


## Del rey: negro y dorado, con astas en las puntas y una brasa sobre la empuñadura.
static func _arco_rey(node: MeshInstance3D) -> void:
	var gold := Forge.material({"base": Color("e0a942"), "second": Color("7a4d18"), "metal": 0.9, "rough": 0.32, "pattern": 7, "size": 34.0, "glow": EMBER, "rim": 0.15})
	var fire := Forge.material({"base": Color("ff7a2a"), "second": Color("a01c08"), "pattern": 5, "size": 40.0, "rough": 0.1, "glow": EMBER, "glow_power": 2.6})
	for side: float in [1.0, -1.0]:
		for y: float in [0.16, 0.30, 0.45]:
			node.add_child(Forge.node(Forge.lathe([Vector2(0.015, -0.014), Vector2(0.023, -0.007), Vector2(0.023, 0.007), Vector2(0.015, 0.014)], 14), gold, _limb(node.mesh, side * y)))
		for spec: Array in [[0.24, 0.085], [0.38, 0.10], [0.52, 0.085]]:
			var at := _limb(node.mesh, side * float(spec[0]))
			var far: float = spec[1]
			node.add_child(Forge.node(Forge.horn([at, at + Vector3(-far * 0.7, far * 0.15 * side, 0), at + Vector3(-far * 0.95, far * 0.95 * side, 0)], 0.013, 9, 0.002), gold))
			node.add_child(Forge.node(Forge.gem(0.009, 0.013, 0.022), fire, at + Vector3(-0.016, 0, 0)))
		var end := _limb(node.mesh, side * 0.62)
		node.add_child(Forge.node(Forge.horn([end, end + Vector3(-0.05, 0.05 * side, 0), end + Vector3(-0.13, 0.045 * side, 0), end + Vector3(-0.165, 0.10 * side, 0)], 0.016, 10, 0.002), gold))
		node.add_child(Forge.node(Forge.horn([end + Vector3(-0.05, 0.05 * side, 0), end + Vector3(-0.06, 0.12 * side, 0)], 0.010, 8, 0.002), gold))
	node.add_child(Forge.node(Forge.gem(0.020, 0.028, 0.034), fire, _limb(node.mesh, 0.105) + Vector3(-0.018, 0, 0)))
	node.add_child(motes(Color("ff8a3a"), 12, Vector3(0.05, 0.5, 0.04), Vector3.ZERO, 0.35))


## De cristal: una punta larga y tallada entre una corona de esquirlas abiertas.
static func _varita_cristal(node: MeshInstance3D) -> void:
	var ice := Forge.material({"base": Color("bdf3ff"), "second": Color("3f9fc4"), "metal": 0.1, "rough": 0.08, "pattern": 5, "size": 20.0, "glow": ICE, "glow_power": 1.2, "rim": 0.6})
	node.add_child(Forge.node(Forge.gem(0.026, 0.06, 0.125), ice, Vector3(0, 0.335, 0)))
	for i in 6:
		var turn := TAU * i / 6.0
		var way := Vector3(sin(turn), 0, cos(turn))
		var one := Forge.node(Forge.gem(0.009, 0.024, 0.062 if i % 2 == 0 else 0.044), ice, Vector3(0, 0.285, 0) + way * 0.036)
		one.basis = Basis(Quaternion(Vector3.UP, (way * 0.85 + Vector3.UP).normalized()))
		node.add_child(one)
	node.add_child(motes(ICE, 10, Vector3(0.06, 0.08, 0.06), Vector3(0, 0.35, 0)))


## El cetro del rey: una brasa sujeta por cinco puntas de corona, con un anillo que gira.
static func _cetro(node: MeshInstance3D) -> void:
	var gold := Forge.material({"base": Color("e0a942"), "second": Color("7a4d18"), "metal": 0.9, "rough": 0.32, "pattern": 7, "size": 34.0, "glow": EMBER, "rim": 0.15})
	var fire := Forge.material({"base": Color("ff8a34"), "second": Color("a01c08"), "pattern": 5, "size": 34.0, "rough": 0.1, "glow": EMBER, "glow_power": 2.8})
	node.add_child(Forge.node(Forge.gem(0.034, 0.044, 0.052), fire, Vector3(0, 0.335, 0)))
	node.add_child(Forge.node(Forge.lathe([Vector2(0.014, -0.02), Vector2(0.030, -0.006), Vector2(0.034, 0.006), Vector2(0.020, 0.016)], 18), gold, Vector3(0, 0.27, 0)))
	for i in 5:
		var way := Vector3(sin(TAU * i / 5.0), 0, cos(TAU * i / 5.0))
		node.add_child(Forge.node(Forge.horn([way * 0.022 + Vector3(0, 0.272, 0), way * 0.062 + Vector3(0, 0.315, 0), way * 0.056 + Vector3(0, 0.365, 0),
			way * 0.034 + Vector3(0, 0.415, 0)], 0.0085, 9, 0.0015), gold))
	var spin := Spin.new()
	spin.position = Vector3(0, 0.335, 0)
	for i in 4:
		var way := Vector3(sin(TAU * i / 4.0), 0, cos(TAU * i / 4.0))
		spin.add_child(Forge.node(Forge.gem(0.007, 0.012, 0.018), fire, way * 0.088))
	node.add_child(spin)
	node.add_child(motes(Color("ff8a3a"), 12, Vector3(0.06, 0.07, 0.06), Vector3(0, 0.36, 0), 0.35))


## Gira despacio sobre sí mismo.
class Spin extends Node3D:
	func _process(delta: float) -> void:
		rotate_y(delta * 1.9)


# --- Ayudas ---------------------------------------------------------------------------

## Motas de luz que salen de la pieza: las legendarias y lo que está vivo.
static func motes(color: Color, count: int, area: Vector3, at: Vector3, rise := 0.12) -> CPUParticles3D:
	var dust := CPUParticles3D.new()
	dust.position = at
	dust.amount = count
	dust.lifetime = 1.6
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = area
	dust.direction = Vector3.UP
	dust.spread = 40.0
	dust.gravity = Vector3(0, rise, 0)
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.10
	var size := Curve.new()
	for p: Vector2 in [Vector2(0, 0), Vector2(0.25, 1), Vector2(1, 0)]:
		size.add_point(p)
	dust.scale_amount_curve = size
	dust.scale_amount_min = 0.5
	var dot := QuadMesh.new()
	dot.size = Vector2.ONE * 0.026
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	look.albedo_color = color
	look.albedo_texture = _soft_dot()
	dot.material = look
	dust.mesh = dot
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return dust


static func _soft_dot() -> GradientTexture2D:
	if not _rested.has("punto"):
		var fade := Gradient.new()
		fade.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
		fade.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = fade
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		tex.width = 32
		tex.height = 32
		_rested["punto"] = tex
	return _rested["punto"]


## El material de un modelo, con sus texturas, en manos del shader de equipo.
static func _repaint(from: Material, how: Dictionary) -> ShaderMaterial:
	var old := from as BaseMaterial3D
	var look := {"color_tex": old.albedo_texture, "relief_tex": old.normal_texture,
		"orm_tex": old.roughness_texture if old.roughness_texture else old.metallic_texture}
	look.merge(how)
	return Forge.material(look, true)


## La misma malla con el sitio de cada punto en reposo (CUSTOM0), para que el dibujo no resbale al doblarse.
static func _with_rest(mesh: Mesh) -> ArrayMesh:
	var key := mesh.resource_path
	if key == "" or _rested.has(key):
		return _rested.get(key, mesh)
	var arrays := mesh.surface_get_arrays(0)
	arrays[Mesh.ARRAY_CUSTOM0] = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).to_byte_array().to_float32_array()
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
	out.surface_set_material(0, mesh.surface_get_material(0))
	_rested[key] = out
	return out
