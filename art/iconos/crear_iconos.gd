extends SceneTree
## Hace el icono de cada objeto de GameData.GEAR: un maniquí se lo pone, se esconde el cuerpo y se le saca una foto con el
## fondo transparente. Con un objeto nuevo, o si cambia el aspecto de alguno, hay que volver a pasarlo (abre una ventana):
##   godot --path . -s res://art/iconos/crear_iconos.gd            todos
##   godot --path . -s res://art/iconos/crear_iconos.gd -- anillo_ambar capa_hojas
## Deja assets/textures/iconos/<id>.png. El marco y el fondo los pone la interfaz (ItemSlot).

const OUT := "res://assets/textures/iconos/%s.png"
const SIZE := 192
## Se dibuja más grande y se encoge, para que los bordes queden suaves.
const SHARP := 4
const FOV := 18.0
## Cómo se mira cada hueco: desde dónde (el maniquí mira a +Z), lo que se inclina la foto (grados), y qué parte de la pieza se
## encuadra: el centro (de 0 a 1 en cada eje de su caja) y cuánto de su lado mayor.
const VIEWS := {
	"cabeza": {"from": Vector3(0.55, 0.28, 1.0), "roll": 0.0, "at": Vector3(0.5, 0.5, 0.5), "part": 1.08},
	"collar": {"from": Vector3(0.12, 0.05, 1.0), "roll": 0.0, "at": Vector3(0.5, 0.42, 0.5), "part": 1.0},
	"espalda": {"from": Vector3(0.45, 0.15, 1.0), "roll": 0.0, "at": Vector3(0.5, 0.5, 0.5), "part": 0.95},
	"armadura": {"from": Vector3(0.4, 0.1, 1.0), "roll": 0.0, "at": Vector3(0.5, 0.77, 0.5), "part": 0.47},
	"anillo": {"from": Vector3(0.75, 0.55, 1.0), "roll": 0.0, "at": Vector3(0.5, 0.5, 0.5), "part": 1.0},
	"abalorio": {"from": Vector3(0.7, 0.12, 0.8), "roll": 0.0, "at": Vector3(0.5, 0.5, 0.5), "part": 1.08},
	"arma": {"from": Vector3(0.35, 0.0, 1.0), "roll": 45.0, "at": Vector3(0.5, 0.5, 0.5), "part": 0.80},
}

var _view: SubViewport
var _camera: Camera3D
var _hero: HeroModel


func _initialize() -> void:
	root.get_node("Game").save_enabled = false
	Engine.max_fps = 60
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.size = Vector2i.ONE * SIZE * SHARP
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("b9c0d8")
	env.environment.ambient_light_energy = 0.75
	_view.add_child(env)
	_camera = Camera3D.new()
	_camera.fov = FOV
	_camera.near = 0.01
	_view.add_child(_camera)
	# Las luces van con la cámara: todos los iconos, alumbrados igual.
	for light: Array in [[Vector3(-0.7, 0.9, 0.8), Color("fff0d8"), 1.5], [Vector3(0.9, 0.3, -0.7), Color("9fc0ff"), 1.3]]:
		var lamp := DirectionalLight3D.new()
		lamp.light_color = light[1]
		lamp.light_energy = light[2]
		_camera.add_child(lamp)
		lamp.look_at_from_position(light[0], Vector3.ZERO)
	_run.call_deferred()


func _run() -> void:
	_hero = HeroModel.create()
	# El modelo mira a -Z.
	_hero.rotation.y = PI
	_view.add_child(_hero)
	_hero.apply_profile(CharacterProfile.new())
	var wanted := OS.get_cmdline_user_args()
	for id: String in GameData.GEAR:
		if wanted.is_empty() or id in wanted:
			await _shoot(id)
	quit()


func _shoot(id: String) -> void:
	var def: Dictionary = GameData.GEAR[id]
	var slot: String = def["slot"]
	_hero.wear_gear({slot: def["model"]}, {slot: id})
	# A las capas hay que darles tiempo a caer.
	for i in 150 if slot == "espalda" else 12:
		_hero.animate(1.0 / 60.0, 0.0)
		await process_frame
	var skeleton: Skeleton3D = _hero.get("_skeleton")
	var shown: Array[Node] = []
	for part in skeleton.get_children():
		if part is Node3D:
			(part as Node3D).visible = part.name in ["Adornos", "Armadura", "Arma"]
			if part.visible:
				shown.append(part)
	# El arma, fuera de la espalda y de pie.
	var weapon: Node3D = null
	if slot == "arma":
		weapon = _hero.weapon_node().duplicate()
		_view.add_child(weapon)
		weapon.transform = Transform3D.IDENTITY
		shown = [weapon]
		skeleton.visible = false
	var box := AABB()
	for part in shown:
		for node: Node in [part] + part.find_children("*", "", true, false):
			if node is CPUParticles3D:
				(node as Node3D).visible = false
			var mesh := node as MeshInstance3D
			if mesh == null or mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			# Lo que va pegado a los huesos se mide en el esqueleto, no en su nodo.
			var frame := skeleton.global_transform if mesh.skin else mesh.global_transform
			var one := frame * mesh.mesh.get_aabb()
			if mesh is HeroCape:
				# La tela se mueve sola: lo que ocupa son sus puntos, que ya están en el mundo.
				var cloth: PackedVector3Array = mesh.get("_now")
				one = AABB(cloth[0], Vector3.ZERO)
				for point in cloth:
					one = one.expand(point)
			box = one if box.size == Vector3.ZERO else box.merge(one)
	var how: Dictionary = VIEWS[slot]
	var side := box.get_longest_axis_size() * float(how["part"])
	var focus := box.position + box.size * (how["at"] as Vector3)
	var from: Vector3 = (how["from"] as Vector3).normalized()
	var up := Vector3.UP.rotated(from, deg_to_rad(how["roll"]))
	_camera.look_at_from_position(focus + from * side * 0.5 / tan(deg_to_rad(FOV * 0.5)), focus, up)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var shot := _view.get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	shot.resize(SIZE, SIZE, Image.INTERPOLATE_LANCZOS)
	if def["model"] == "arco":
		_lighten(shot)
	shot.save_png(OUT % id)
	print(id, "  ", box.size)
	skeleton.visible = true
	if weapon:
		weapon.queue_free()


## Los arcos son finos y de madera oscura: en pequeño, sobre el fondo oscuro de la interfaz, no se verían.
func _lighten(shot: Image) -> void:
	for y in SIZE:
		for x in SIZE:
			var dot := shot.get_pixel(x, y)
			for part in 3:
				dot[part] = minf(1.0, pow(dot[part], 0.62) * 1.15)
			shot.set_pixel(x, y, dot)
