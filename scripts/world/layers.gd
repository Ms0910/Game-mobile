class_name Layers
extends RefCounted
## Capas de choque (son bits: se suman con |). En el editor salen con estos nombres: están puestos en project.godot.

## Con lo que se choca al andar: troncos, rocas, campamento, pretiles y gente que no pelea.
const WALLS := 1
## Lo que no deja ver a la cámara.
const CAMERA := 2
## Lo que para flechas y hechizos (LineOfFire).
const SHOTS := 4
## Los que pelean, mientras siguen en pie (BodyMotion).
const FIGHTERS := 8
