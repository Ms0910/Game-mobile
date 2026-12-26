class_name Spring
extends RefCounted
## Un muelle con freno, para todo lo que se tambalea y vuelve a su sitio: el tronco al recibir un golpe, el muñeco, el tirón de la cámara…
## Para huesos que cuelgan (faldón, pelo) está el de Godot, SpringBoneSimulator3D (HeroSprings).


## Un paso de `delta` segundos. `at`, `speed` y `want` (a dónde tira) son los tres float, Vector2 o Vector3. `stiff` es la rigidez y
## `damp`, el freno. Devuelve [dónde queda, su velocidad]. Va en pasos de `fine` segundos como mucho: a pocos fotogramas por segundo, de
## una vez se dispararía.
static func step(at: Variant, speed: Variant, want: Variant, stiff: float, damp: float, delta: float, fine := 0.017) -> Array:
	var steps := maxi(ceili(delta / fine), 1)
	var dt := delta / steps
	for i in steps:
		speed += ((want - at) * stiff - speed * damp) * dt
		at += speed * dt
	return [at, speed]
