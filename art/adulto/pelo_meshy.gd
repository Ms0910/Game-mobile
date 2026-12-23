extends SceneTree
## Pasa a peinado del juego el pelo que saca art/meshy/ajustar.py de un busto de Meshy:
##   godot --headless --path . -s res://art/adulto/pelo_meshy.gd -- <salida de ajustar.py> <hombre|mujer[_grande]> <peinado>
## Con «barba» detrás, es una barba: va con la cabeza y lleva las formas de la boca y los gestos de la piel.
## Antes hay que copiar sus texturas a assets/textures/pelo/meshy/ e importarlas.

const OUT := "res://assets/models/adulto/pelo/%s_%s.res"
const BEARD_OUT := "res://assets/models/adulto/barba/%s_%s.res"
const TEXTURE := "res://assets/textures/pelo/meshy/%s_%s_%s.png"
## Los que dejan ver el cuero cabelludo: cuánto se pinta (1, como con el resto).
const SHAVED := {"degradado": 0.42, "vikingo": 0.42, "mohicano": 0.42, "cresta": 0.42}
## Lo que cuelga con huesos propios (HeroSprings): dónde empieza a caer, respecto al ojo (y) y al centro (z)
## (el arco de una coleta alta, por encima, va con la cabeza), y la línea [y, z] que lo separa de la cabeza vista de lado: es todo lo que queda detrás.
const TAILS := {
	"amazona": {"y": 0.080, "z": -0.108, "behind": [[-0.40, -0.020], [-0.10, -0.020], [-0.06, -0.038], [-0.04, -0.048], [-0.02, -0.057], [0.02, -0.064], [0.05, -0.061], [0.08, -0.052], [0.10, -0.045], [0.135, -0.055], [0.145, -0.030], [0.20, 0.0]]},
	"vikingo": {"y": -0.062, "z": -0.060, "behind": [[-0.40, 0.0], [-0.064, 0.0], [-0.062, -1.0], [0.2, -1.0]]},
}
const CHAIN := 4
## Puntas de los mechones de la cara que asoman sueltas tras hundirse en la mejilla: por debajo de esa
## altura respecto al ojo, fuera.
const TRIM := {"amazona": -0.055}
const SHADER := "res://assets/shaders/pelo_macizo.gdshader"


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var beard := a.size() > 3 and a[3] == "barba"
	var raw := FileAccess.get_file_as_bytes(a[0] + ".verts").to_float32_array()
	var tris := FileAccess.get_file_as_bytes(a[0] + ".tris").to_int32_array()
	var body := (load("res://assets/models/adulto/%s.scn" % a[1]) as PackedScene).instantiate()
	var m: Dictionary = body.get_meta("medidas")
	var skeleton := body.get_node("Skeleton3D") as Skeleton3D
	var eye: Vector3 = m["ojo"]
	var shoulder: Vector3 = m["hombro"]
	var head := skeleton.find_bone("mixamorig_Head")
	var neck := skeleton.find_bone("mixamorig_Neck")
	var chest := skeleton.find_bone("mixamorig_Spine2")
	var center := Vector3(0, eye.y + 0.02, eye.z - 0.09)
	var n := raw.size() / 8
	var points := PackedVector3Array()
	for i in n:
		points.append(Vector3(raw[i * 8], raw[i * 8 + 1], raw[i * 8 + 2]))
	var hangs := {}
	var line := PackedVector3Array()
	if TAILS.has(a[2]):
		var root := Vector3(0, eye.y + float(TAILS[a[2]]["y"]), float(TAILS[a[2]]["z"]))
		hangs = _hanging(points, eye.y, TAILS[a[2]]["behind"])
		line = _line(points, hangs, root)
		print("cuelgan ", hangs.size(), " vértices de ", n, ": ", line)
	var cloth := _cloth_near(skeleton, shoulder.y + 0.05)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGB_FLOAT)
	for i in n:
		var v := Vector3(raw[i * 8], raw[i * 8 + 1], raw[i * 8 + 2])
		var normal := Vector3(raw[i * 8 + 3], raw[i * 8 + 4], raw[i * 8 + 5]).normalized()
		# Mismo reparto que los mechones (mechones.gd): arriba la cabeza y, de los hombros para abajo, el pecho.
		var down := smoothstep(eye.y - 0.09, shoulder.y - 0.01, v.y) * lerpf(1.0, 0.45, smoothstep(shoulder.z, shoulder.z + 0.05, v.z))
		var low := maxf(down * 2.0 - 1.0, 0.0)
		var high := maxf(1.0 - down * 2.0, 0.0)
		var loose := smoothstep(eye.y - 0.02, shoulder.y - 0.12, v.y)
		if hangs.has(i):
			var on := _chain_weights(v, line)
			var bones := PackedInt32Array([0, 0, 0, 0])
			var weights := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
			var slot := 0
			for k: int in on:
				bones[slot] = head if k < 0 else skeleton.find_bone("mixamorig_PeloA%d" % (k + 1))
				weights[slot] = on[k]
				slot += 1
			st.set_bones(bones)
			st.set_weights(weights)
			loose *= 0.4
		else:
			if beard or not hangs.is_empty():
				# Con coleta, el resto va con la cabeza; la barba, entera.
				high = 1.0
				low = 0.0
				loose = smoothstep(eye.y - 0.13, eye.y - 0.34, v.y) if beard else 0.0
			var on := {head: high, neck: 1.0 - high - low, chest: low}
			if hangs.is_empty() and not beard:
				on = _with_cloth(v, on, cloth)
			var order := on.keys()
			order.sort_custom(func(x: int, y: int) -> bool: return on[x] > on[y])
			order.resize(4)
			var total := 0.0
			for b in order:
				total += on.get(b, 0.0)
			st.set_bones(PackedInt32Array(order.map(func(b: Variant) -> int: return 0 if b == null else b)))
			st.set_weights(PackedFloat32Array(order.map(func(b: Variant) -> float: return on.get(b, 0.0) / total)))
		st.set_color(Color(1.0, 0.5, fposmod(v.x * 9.0 + v.z * 5.0, 1.0) * 0.2 + 0.4, loose))
		# Hacia dónde va el pelo: en la cabeza, hacia atrás y abajo; suelto, hacia abajo.
		var way := Vector3(0, -1, -1).lerp(Vector3.DOWN, smoothstep(center.y + 0.06, center.y - 0.04, v.y))
		if beard:
			way = Vector3(signf(v.x) * 0.6, -1, 0) if v.y > m["boca"].y - 0.004 and absf(v.x) < 0.035 else Vector3.DOWN
		way = (way - normal * way.dot(normal)).normalized()
		st.set_custom(0, Color(way.x, way.y, way.z))
		st.set_normal(normal)
		st.set_uv(Vector2(raw[i * 8 + 6], raw[i * 8 + 7]))
		st.add_vertex(v)
	# Godot tiene la cara delantera al revés que Blender.
	for t in range(0, tris.size(), 3):
		if TRIM.has(a[2]) and range(3).all(func(k: int) -> bool:
			var v := points[tris[t + k]]
			return v.y < eye.y + TRIM[a[2]] and v.z > 0.03):
			continue
		st.add_index(tris[t])
		st.add_index(tris[t + 2])
		st.add_index(tris[t + 1])
	st.generate_tangents()
	var mesh := _with_mouth(st.commit_to_arrays(), body.get_node("Skeleton3D/Cuerpo"), m) if beard else st.commit()
	mesh.surface_set_name(0, "Macizo")
	var sex := a[1].trim_suffix("_grande")
	var mat := ShaderMaterial.new()
	mat.shader = load(SHADER)
	var tex := "barba_" + a[2] if beard else a[2]
	mat.set_shader_parameter("light_tex", load(TEXTURE % [sex, tex, "luz"]))
	mat.set_shader_parameter("relief_tex", load(TEXTURE % [sex, tex, "relieve"]))
	mesh.surface_set_material(0, mat)
	if beard:
		print("barba ", a[2], ": ", tris.size() / 3, " triángulos, ", mesh.get_blend_shape_count(), " formas, ",
				error_string(ResourceSaver.save(mesh, BEARD_OUT % [a[1], a[2]], ResourceSaver.FLAG_COMPRESS)))
		body.free()
		quit()
		return
	# Como los mechones: centro de la cabeza (cuero cabelludo pintado) y sin cadenas de huesos.
	mesh.set_meta("centro_z", (load(OUT % [sex, "coleta" if sex == "mujer" else "rapado"]) as Mesh).get_meta("centro_z"))
	mesh.set_meta("cadenas", [line] if not line.is_empty() else [])
	if SHAVED.has(a[2]):
		mesh.set_meta("cuero", SHAVED[a[2]])
	print(a[2], ": ", tris.size() / 3, " triángulos, ", error_string(ResourceSaver.save(mesh, OUT % [a[1], a[2]], ResourceSaver.FLAG_COMPRESS)))
	body.free()
	quit()


## La barba con las formas de la boca y los gestos: cada punto se mueve como la piel que tiene debajo
## (el bigote, como la de encima de la boca), suavizado para que no se abra entre los labios.
func _with_mouth(arrays: Array, body: MeshInstance3D, m: Dictionary) -> ArrayMesh:
	var p: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var tris: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var mouth: Vector3 = m["boca"]
	var skin: Array = body.mesh.surface_get_arrays(0)
	var sp: PackedVector3Array = skin[Mesh.ARRAY_VERTEX]
	var sn: PackedVector3Array = skin[Mesh.ARRAY_NORMAL]
	var near := []
	for i in sp.size():
		# Sin el forro de los labios, que mira hacia dentro.
		if sp[i].y > mouth.y - 0.075 and sp[i].y < mouth.y + 0.07 and sp[i].z > 0.02 and (sn[i].z > 0.0 or absf(sp[i].x) > 0.03):
			near.append(i)
	# Los puntos repetidos (costuras de la textura) se mueven como uno.
	var same := {}
	var group := PackedInt32Array()
	var spots := PackedVector3Array()
	for v in p:
		var key := Vector3i((v * 100000.0).round())
		if not same.has(key):
			same[key] = spots.size()
			spots.append(v)
		group.append(same[key])
	var from := []
	for v in spots:
		var lip := absf(v.x) < 0.024 and v.y > mouth.y - 0.007
		var best := []
		for i: int in near:
			if lip and sp[i].y < mouth.y + 0.001:
				continue
			var d := v.distance_squared_to(sp[i])
			if best.size() < 4 or d < best[-1][0]:
				best.append([d, i])
				best.sort_custom(func(x, y): return x[0] < y[0])
				if best.size() > 4:
					best.pop_back()
		from.append(best)
	var links := []
	links.resize(spots.size())
	for i in links.size():
		links[i] = {}
	for t in range(0, tris.size(), 3):
		for k in 3:
			var x := group[tris[t + k]]
			var y := group[tris[t + (k + 1) % 3]]
			links[x][y] = true
			links[y][x] = true
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var blends := []
	var shapes := body.mesh.surface_get_blend_shape_arrays(0)
	for s in shapes.size():
		var name: String = body.mesh.get_blend_shape_name(s)
		if not (name.begins_with("boca") or name.begins_with("gesto")):
			continue
		var moved: PackedVector3Array = shapes[s][Mesh.ARRAY_VERTEX]
		var d := PackedVector3Array()
		var most := 0.0
		for i in spots.size():
			var sum := Vector3.ZERO
			var total := 0.0
			for b: Array in from[i]:
				var w := 1.0 / (float(b[0]) + 0.000004)
				sum += (moved[b[1]] - sp[b[1]]) * w
				total += w
			d.append(sum / total)
			most = maxf(most, d[i].length())
		if most < 0.0003:
			continue
		for turn in 10:
			var next := d.duplicate()
			for i in d.size():
				var sum := d[i]
				for k: int in links[i]:
					sum += d[k]
				next[i] = sum / (links[i].size() + 1)
			d = next
		var shaped := p.duplicate()
		for i in p.size():
			shaped[i] += d[group[i]]
		mesh.add_blend_shape(name)
		var blend := []
		blend.resize(Mesh.ARRAY_MAX)
		blend[Mesh.ARRAY_VERTEX] = shaped
		blend[Mesh.ARRAY_NORMAL] = arrays[Mesh.ARRAY_NORMAL]
		blend[Mesh.ARRAY_TANGENT] = arrays[Mesh.ARRAY_TANGENT]
		blends.append(blend)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, blends, {},
			Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return mesh


## Vértices que cuelgan: los que quedan detrás de la línea. eye_y: altura del ojo.
func _hanging(p: PackedVector3Array, eye_y: float, behind: Array) -> Dictionary:
	var out := {}
	for i in p.size():
		var y := clampf(p[i].y - eye_y, behind[0][0], behind[-1][0])
		for k in behind.size() - 1:
			if y <= behind[k + 1][0]:
				if p[i].z < remap(y, behind[k][0], behind[k + 1][0], behind[k][1], behind[k + 1][1]):
					out[i] = true
				break
	return out


## Vértices de la túnica (o de la piel, si va en traje de baño, por debajo de top) cerca del pelo, en celdas
## de CELL: [punto, {hueso: peso}].
const CELL := 0.09
func _cloth_near(skeleton: Skeleton3D, top: float) -> Dictionary:
	var out := {}
	var dressed := skeleton.has_node("Tunica")
	var piece := skeleton.get_node("Tunica" if dressed else "Cuerpo") as MeshInstance3D
	var bone := {}
	for b in piece.skin.get_bind_count():
		var bind_name := piece.skin.get_bind_name(b)
		bone[b] = skeleton.find_bone(bind_name) if bind_name else piece.skin.get_bind_bone(b)
	var arrays := piece.mesh.surface_get_arrays(0)
	var p: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var each := bones.size() / p.size()
	for i in p.size():
		if not dressed and p[i].y > top:
			continue
		var on := {}
		for k in each:
			if weights[i * each + k] > 0.0:
				var b: int = bone[bones[i * each + k]]
				on[b] = on.get(b, 0.0) + weights[i * each + k]
		var cell := Vector3i((p[i] / CELL).floor())
		if not out.has(cell):
			out[cell] = []
		out[cell].append([p[i], on])
	return out


## Lo que se apoya en la túnica se mueve como ella: si no, al inclinarse se mete dentro.
func _with_cloth(v: Vector3, on: Dictionary, cloth: Dictionary) -> Dictionary:
	var at := Vector3i((v / CELL).floor())
	var nearest := INF
	var sum := {}
	var total := 0.0
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				for c: Array in cloth.get(at + Vector3i(x, y, z), []):
					var d := v.distance_to(c[0])
					nearest = minf(nearest, d)
					var w := exp(-pow(d / 0.02, 2.0))
					total += w
					for b: int in c[1]:
						sum[b] = sum.get(b, 0.0) + w * c[1][b]
	var share := smoothstep(CELL, 0.035, nearest)
	if share <= 0.0 or total <= 0.0:
		return on
	var out := {}
	for b: int in on:
		out[b] = on[b] * (1.0 - share)
	for b: int in sum:
		out[b] = out.get(b, 0.0) + sum[b] / total * share
	return out


## Línea por el medio de lo que cuelga y reparto del peso en ella, como en mechones.gd.
func _line(p: PackedVector3Array, hangs: Dictionary, root: Vector3) -> PackedVector3Array:
	var far := PackedFloat32Array()
	var below := hangs.keys().filter(func(i: int) -> bool: return p[i].y < root.y)
	for i: int in below:
		far.append(p[i].distance_to(root))
	far.sort()
	var length := far[int(far.size() * 0.95)]
	var line := PackedVector3Array([root])
	for k in range(1, CHAIN + 1):
		var sum := Vector3.ZERO
		var total := 0.0
		for i: int in below:
			var w := exp(-pow((p[i].distance_to(root) - length * k / CHAIN) / (length * 0.07), 2.0))
			sum += p[i] * w
			total += w
		line.append(sum / total)
	return line


func _chain_weights(v: Vector3, line: PackedVector3Array) -> Dictionary:
	var best := INF
	var at := 0.0
	for k in CHAIN:
		var ab := line[k + 1] - line[k]
		# Por encima del nacimiento, cada vez más de la cabeza.
		var u := clampf((v - line[k]).dot(ab) / ab.length_squared(), -0.5 if k == 0 else 0.0, 1.0)
		var d := v.distance_squared_to(line[k] + ab * u)
		if d < best:
			best = d
			at = k + u
	var s := clampf(at - 0.5, -0.5, CHAIN - 1.0)
	var low := int(floorf(s))
	var t := smoothstep(0.0, 1.0, s - low)
	return {low: 1.0 - t, mini(low + 1, CHAIN - 1): t} if low < CHAIN - 1 else {low: 1.0}
