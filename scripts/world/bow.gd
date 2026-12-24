class_name Bow
extends Node3D
## El arco que se ve: el modelo con la cuerda suelta, para que se doble al tensarla, y la flecha puesta en ella.
## Ejes del modelo: a lo largo +Y, y la cuerda hacia +X (el lado de quien tira).

## Punta de arriba de la cuerda (la de abajo, igual), en metros. Otro arco puede traer las suyas en el meta «cuerda» de su malla.
const TIP := Vector3(0.1525, 0.5916, 0.0)
const ARROW := 0.88

var _strings: Array[MeshInstance3D] = []
var _arrow: Node3D
var _tips := PackedVector3Array([TIP, TIP * Vector3(1, -1, 1)])


static func wrap(model: Node3D) -> Bow:
	var bow := Bow.new()
	bow.add_child(model)
	# La cuerda del modelo es recta y no se puede doblar.
	var hidden := StandardMaterial3D.new()
	hidden.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	hidden.albedo_color = Color(0, 0, 0, 0)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mesh.mesh.has_meta("cuerda"):
			bow._tips = mesh.mesh.get_meta("cuerda")
		if mesh.mesh.get_surface_count() > 1:
			mesh.set_surface_override_material(1, hidden)
	for i in 2:
		var line := Props.cylinder(0.0026, 0.0026, 1.0, Color("b8a888"), Vector3.ZERO, 6)
		bow.add_child(line)
		bow._strings.append(line)
	bow._arrow = arrow()
	bow._arrow.visible = false
	bow.add_child(bow._arrow)
	bow.draw_string(Vector3(TIP.x, HeroCombat.REST, 0), false)
	return bow


## Flecha con la punta hacia -Z y el origen en el culatín.
static func arrow() -> Node3D:
	var root := Node3D.new()
	var shaft := Props.cylinder(0.0045, 0.0045, ARROW, Color("a9855a"), Vector3(0, 0, -ARROW / 2.0), 8)
	shaft.rotation.x = -PI / 2.0
	root.add_child(shaft)
	var head := Props.cylinder(0.0, 0.013, 0.05, Color("b9c0c9"), Vector3(0, 0, -ARROW - 0.02), 4)
	head.rotation.x = -PI / 2.0
	root.add_child(head)
	for i in 3:
		var feather := Props.box(Vector3(0.002, 0.026, 0.10), Color("d9d2c3") if i > 0 else Color("a33b34"))
		var pivot := Node3D.new()
		pivot.rotation.z = i * TAU / 3.0
		feather.position = Vector3(0, 0.015, -0.075)
		pivot.add_child(feather)
		root.add_child(pivot)
	return root


## Lleva la cuerda hasta `nock`, en el espacio del arco. Con `nocked`, se ve la flecha puesta en ella.
func draw_string(nock: Vector3, nocked: bool) -> void:
	for i in 2:
		var tip := _tips[i]
		var way := tip - nock
		var up := way.normalized()
		var side := up.cross(Vector3.BACK).normalized()
		_strings[i].transform = Transform3D(Basis(side, up * way.length(), side.cross(up)), (tip + nock) / 2.0)
	_arrow.visible = nocked
	_arrow.transform = Transform3D(Basis.looking_at(Vector3(0, HeroCombat.REST, 0) - nock, Vector3.UP), nock)
