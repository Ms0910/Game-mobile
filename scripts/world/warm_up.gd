class_name WarmUp
extends Node3D
## Lo prepara todo al entrar en el mundo, detrás de un telón: la tarjeta gráfica monta cada efecto la primera vez que lo dibuja,
## y los sonidos se leen del disco la primera vez que suenan. Si eso pasa jugando, el juego se queda parado al empezar una
## pelea o al ponerse algo. Aquí un maniquí se prueba todo el equipo delante de la cámara y se tira cada efecto una vez.
##
## Un arma, una pieza de equipo o un sonido nuevos entran solos. Un efecto nuevo hay que añadirlo a _show_effects.

## Los primeros fotogramas del mundo, sin pararlo: Scenery, Air y Lamps preparan lo suyo.
const SETTLE := 5
## Fotogramas que está puesto cada conjunto: uno sin la luz de una lámpara y otro con ella, que se dibujan distinto.
const EACH := 2
## Veces que se tiran los efectos. Duran poco, y los de los primeros fotogramas, que son los lentos, ya se han apagado cuando
## les toca dibujarse.
const EFFECTS := 6
const FADE := 0.35
const SOUNDS := "res://assets/sounds/"

## Lo que ya se ha dibujado. Si no lo tuviera nadie, se borraría y habría que montarlo otra vez.
static var _kept := {}

var _curtain := CanvasLayer.new()
var _cover := ColorRect.new()
var _lamp := OmniLight3D.new()
var _dummy: HeroModel


## Sin pantalla (en las pruebas) no hay nada que preparar.
static func is_needed() -> bool:
	return DisplayServer.get_name() != "headless"


func _ready() -> void:
	name = "Calentar"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_curtain.layer = 100
	add_child(_curtain)
	_cover.color = Color(0.05, 0.04, 0.09)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_curtain.add_child(_cover)
	var text := Label.new()
	text.text = "Cargando…"
	text.add_theme_font_size_override("font_size", 34)
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cover.add_child(text)
	# Llega a todo lo que hay alrededor, pero no se nota.
	_lamp.omni_range = 60.0
	_lamp.light_energy = 0.01
	add_child(_lamp)
	_run()


func _exit_tree() -> void:
	get_tree().paused = false


func _run() -> void:
	await _frames(SETTLE)
	# El mundo espera: nadie anda ni ataca detrás del telón.
	get_tree().paused = true
	var eye := get_viewport().get_camera_3d()
	global_position = eye.global_position - eye.global_basis.z * 4.0 - Vector3(0, 1.2, 0)
	_load_sounds(SOUNDS)
	for i in EFFECTS:
		_lamp.visible = i % 2 == 1
		_show_effects()
		await _frames(1)
	_dummy = HeroModel.create()
	if _dummy:
		add_child(_dummy)
		for outfit in _outfits():
			_dummy.wear_gear(outfit[0], outfit[1])
			for i in EACH:
				_lamp.visible = i % 2 == 1
				await _frames(1)
			_keep(self)
		# Y los cuerpos de los enemigos, que se ponen y se quitan según lo lejos que estén.
		_lamp.visible = false
		for kind: String in GameData.ENEMIES:
			_dummy.apply_profile(Rival.profile_of(GameData.ENEMIES[kind].get("look", Rival.LOOK)))
			Rival.dress(_dummy, GameData.ENEMIES[kind])
			await _frames(1)
			_keep(_dummy)
		_dummy.queue_free()
	_lamp.queue_free()
	get_tree().paused = false
	var tween := create_tween()
	tween.tween_property(_cover, "modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


## Conjuntos que entre todos llevan cada objeto de GameData.GEAR: [modelos, objetos], como los pide HeroModel.wear_gear.
static func _outfits() -> Array[Array]:
	var by_slot := {}
	var most := 0
	for slot: String in GameData.GEAR_SLOTS:
		by_slot[slot] = GameData.GEAR.keys().filter(func(id: String) -> bool: return GameData.GEAR[id]["slot"] == slot)
		most = maxi(most, by_slot[slot].size())
	var out: Array[Array] = []
	for i in most:
		var models := {}
		var looks := {}
		for slot: String in by_slot:
			var id: String = by_slot[slot][i] if i < by_slot[slot].size() else ""
			looks[slot] = id
			models[slot] = GameData.GEAR[id]["model"] if id != "" else ""
		out.append([models, looks])
	return out


## Cada efecto del combate, una vez.
func _show_effects() -> void:
	var at := global_position + Vector3(0, 1, 0)
	CombatFx.burst(self, at, Color.WHITE)
	CombatFx.burst(self, at, Color.WHITE, 10, 2.5, 2.5)
	CombatFx.glint(self, Vector3(0, 1, 0))
	CombatFx.rise(self)
	for crit: bool in [false, true]:
		CombatFx.number(self, at, 1234567890, crit)
	add_child(CombatFx.Danger.new(1.0))
	var bar := HealthBar.new()
	add_child(bar)
	bar.show_part(0.5)
	var trail := CombatFx.Trail.new()
	add_child(trail)
	for i in 3:
		trail.step(0.01, true, at + Vector3(i * 0.2, 0, 0), at + Vector3(i * 0.2, 1, 0))
	add_child(Bow.arrow())
	MagicBolt.cast(self, self, Vector3(0, 1, 0), at + Vector3(1, -1, 0), 4.0, &"", 1.0, 1.0, GameData.BOLT_RANKS.size())
	MagicBolt.star(self, at, 1.0, 5.0, Color.WHITE)
	MagicBolt.wave(self, at, Vector3.UP, 1.0, 5.0, 9.0, Color.WHITE)
	Spells.show_all(self, at)
	WaterFx.show_all(self, at)
	var loot := LootDrop.new()
	loot.items = [GameData.GEAR.keys()[0]] as Array[String]
	add_child(loot)


## Se queda con los materiales de todo lo que cuelga de `node`.
static func _keep(node: Node) -> void:
	for one: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		_hold(one.material_override)
		var mesh: Mesh = one.mesh if one is MeshInstance3D or one is CPUParticles3D else null
		if mesh == null:
			continue
		if mesh.resource_path != "":
			_kept[mesh.resource_path] = mesh
		for i in mesh.get_surface_count():
			_hold(mesh.surface_get_material(i))
			if one is MeshInstance3D:
				_hold((one as MeshInstance3D).get_surface_override_material(i))


## De un ShaderMaterial basta con su shader. Los demás comparten el suyo si tienen las mismas opciones: uno de cada.
static func _hold(look: Material) -> void:
	if look is ShaderMaterial:
		_kept[(look as ShaderMaterial).shader] = true
	elif look != null:
		_kept[look.get_rid() if look.resource_path == "" else look.resource_path] = look


static func _load_sounds(folder: String) -> void:
	for file in ResourceLoader.list_directory(folder):
		if file.ends_with("/"):
			_load_sounds(folder + file)
		elif file.ends_with(".ogg"):
			Sound.stream(folder + file)
