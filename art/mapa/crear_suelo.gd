extends SceneTree
## Apila las siete texturas del suelo en dos tiras (color y relieve), que Godot importa como una textura por capas.
## Ejecutar: godot --headless --path . -s res://art/mapa/crear_suelo.gd -- <carpeta con 0_diff.jpg, 0_nor_gl.jpg… 6_nor_gl.jpg>
## Cuáles son y de dónde salen: art/mapa/README.md.

const LAYERS := 7
const SIDE := 1024


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/textures/suelo")
	for kind: Array in [["diff", "color", 0.88], ["nor_gl", "relieve", 0.93]]:
		var strip := Image.create(SIDE, SIDE * LAYERS, false, Image.FORMAT_RGB8)
		for i in LAYERS:
			var image := Image.load_from_file("%s/%d_%s.jpg" % [OS.get_cmdline_user_args()[0], i, kind[0]])
			image.convert(Image.FORMAT_RGB8)
			image.resize(SIDE, SIDE)
			strip.blit_rect(image, Rect2i(0, 0, SIDE, SIDE), Vector2i(0, i * SIDE))
		print(kind[1], " ", error_string(strip.save_webp("res://assets/textures/suelo/suelo_%s.webp" % kind[1], true, kind[2])))
	quit()
