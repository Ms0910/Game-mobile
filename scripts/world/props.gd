class_name Props
extends RefCounted
## Piezas 3D provisionales hechas con formas simples (cajas, cilindros, esferas).
## Cuando haya modelos de verdad, se sustituyen aquí sin tocar la lógica.

static var _materials: Dictionary = {}


## Material mate (o brillante si emission > 0). Se reutiliza por color.
static func mat(color: Color, emission := 0.0, transparent := false) -> StandardMaterial3D:
	var key := "%s|%s|%s" % [color.to_html(), emission, transparent]
	if _materials.has(key):
		return _materials[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	if transparent:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_materials[key] = m
	return m


static func mesh_node(mesh: Mesh, material: Material, pos := Vector3.ZERO, shadows := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	if not shadows:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func box(size: Vector3, color: Color, pos := Vector3.ZERO, emission := 0.0) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return mesh_node(m, mat(color, emission), pos)


static func cylinder(radius_top: float, radius_bottom: float, height: float, color: Color, pos := Vector3.ZERO, segments := 16, emission := 0.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radius_top
	m.bottom_radius = radius_bottom
	m.height = height
	m.radial_segments = segments
	m.rings = 1
	return mesh_node(m, mat(color, emission), pos)


static func sphere(radius: float, color: Color, pos := Vector3.ZERO, emission := 0.0, hemisphere := false) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = radius
	m.height = radius if hemisphere else radius * 2.0
	m.is_hemisphere = hemisphere
	m.radial_segments = 16
	m.rings = 8
	return mesh_node(m, mat(color, emission), pos)


## Disco plano en el suelo (para círculos y zonas).
static func disc(radius: float, color: Color, y := 0.02, emission := 0.0, transparent := false) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = 0.04
	m.radial_segments = 32
	m.rings = 1
	var node := mesh_node(m, mat(color, emission, transparent), Vector3(0, y, 0), false)
	return node


static func ring(radius: float, thickness: float, color: Color, y := 0.05, emission := 0.7) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = radius - thickness
	m.outer_radius = radius
	m.rings = 32
	m.ring_segments = 6
	var node := mesh_node(m, mat(color, emission), Vector3(0, y, 0), false)
	node.scale = Vector3(1, 0.3, 1)
	return node


## Capa de render de los letreros (bit 2): la cámara la oculta cuando no deben verse,
## como en la pantalla del personaje, donde se pintarían encima de él.
const LABEL_LAYER := 2


static func label(text: String, pos: Vector3, font_size := 64, color := Color.WHITE) -> Label3D:
	var l := Label3D.new()
	l.layers = LABEL_LAYER
	l.text = text
	l.position = pos
	l.font_size = font_size
	l.pixel_size = 0.0075
	l.modulate = color
	l.outline_size = 14
	l.outline_modulate = Color(0.05, 0.03, 0.1, 0.9)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.render_priority = 10
	return l


## Hongo: pie + sombrero con manchas brillantes.
static func mushroom(cap_color: Color, scale := 1.0) -> Node3D:
	var root := Node3D.new()
	root.add_child(cylinder(0.09 * scale, 0.12 * scale, 0.35 * scale, Color("e9dfc8"), Vector3(0, 0.175 * scale, 0), 8))
	root.add_child(sphere(0.3 * scale, cap_color, Vector3(0, 0.3 * scale, 0), 0.25, true))
	root.add_child(sphere(0.06 * scale, Color("f3d9ff"), Vector3(0.12 * scale, 0.48 * scale, 0.08 * scale), 1.2))
	root.add_child(sphere(0.045 * scale, Color("f3d9ff"), Vector3(-0.1 * scale, 0.5 * scale, -0.06 * scale), 1.2))
	return root


## Espora que se carga en la pila.
static func spore(item_type: int) -> MeshInstance3D:
	var color: Color = GameData.ITEM_TYPES[item_type]["color"]
	var node := sphere(0.17, color, Vector3.ZERO, 0.9)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Cristal de esencia (rombo violeta).
static func crystal() -> MeshInstance3D:
	var node := box(Vector3(0.22, 0.22, 0.22), Color("e9a8ff"), Vector3.ZERO, 0.8)
	node.rotation = Vector3(deg_to_rad(45), 0, deg_to_rad(45))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


## Árbol del bosque: tronco + conos apilados. dead = árbol marchito y gris.
static func tree(rng: RandomNumberGenerator, dead := false) -> Node3D:
	# Verdes azulados con algo de variación.
	var root := Node3D.new()
	var s := rng.randf_range(0.8, 1.35)
	var trunk_color := Color("4a3b33") if not dead else Color("4b4752")
	root.add_child(cylinder(0.14 * s, 0.22 * s, 1.0 * s, trunk_color, Vector3(0, 0.5 * s, 0), 8))
	var leaf := Color("1d4f3c").lerp(Color("2a6b4a"), rng.randf())
	if dead:
		leaf = Color("5d5a66").lerp(Color("6e6a75"), rng.randf())
	for i in 3:
		var r := (0.95 - i * 0.24) * s
		var h := 0.9 * s
		root.add_child(cylinder(0.0, r, h, leaf, Vector3(0, (1.0 + i * 0.5) * s, 0), 10))
	root.rotation.y = rng.randf() * TAU
	return root


## Roca decorativa.
static func rock(rng: RandomNumberGenerator) -> MeshInstance3D:
	var s := rng.randf_range(0.25, 0.6)
	var node := sphere(s, Color("5f5a70").lerp(Color("7a7590"), rng.randf()), Vector3(0, s * 0.3, 0))
	node.scale = Vector3(1.0, 0.6, rng.randf_range(0.8, 1.2))
	return node


## Casita de la Herbolaria.
static func herbolaria() -> Node3D:
	var root := Node3D.new()
	root.add_child(box(Vector3(2.6, 1.8, 2.2), Color("8a6a4f"), Vector3(0, 0.9, 0)))
	var roof := PrismMesh.new()
	roof.size = Vector3(3.2, 1.3, 2.6)
	root.add_child(mesh_node(roof, mat(Color("6b3f8f")), Vector3(0, 2.45, 0)))
	root.add_child(box(Vector3(0.7, 1.1, 0.1), Color("3d2a20"), Vector3(0.4, 0.55, 1.11)))
	root.add_child(box(Vector3(0.5, 0.45, 0.1), Color("ffd27a"), Vector3(-0.65, 1.1, 1.11), 1.5))
	# Hongos decorativos en el tejado y un caldero.
	var m := mushroom(Color("d84f8a"), 1.4)
	m.position = Vector3(-0.9, 2.2, 0.4)
	root.add_child(m)
	root.add_child(cylinder(0.35, 0.28, 0.4, Color("2b2b33"), Vector3(1.6, 0.2, 0.9), 12))
	root.add_child(cylinder(0.3, 0.3, 0.05, Color("8dffb0"), Vector3(1.6, 0.41, 0.9), 12, 1.5))
	root.add_child(label("Herbolaria", Vector3(0, 3.6, 0), 72, Color("f3d9ff")))
	return root
