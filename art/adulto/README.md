# Protagonistas adultos (dark fantasy)

Hombre y mujer jóvenes (unos 25 años), vestidos, con el esqueleto de Mixamo del juego y dos
constituciones (normal y grande). Son el protagonista: `HeroModel.CURRENT = "adulto"`, que maneja
`scripts/world/adult_model.gd` (`AdultModel`). El modelo anterior sigue en el proyecto y vuelve
poniendo `"mixamo"` en esa línea.

El cuerpo sale de los datos de [MakeHuman](https://github.com/makehumancommunity/makehuman)
(malla base, formas, esqueleto y pesos), que son **CC0** (`LICENSE.ASSETS.md` de ese repositorio):
se pueden usar en el juego sin condiciones. No están en este repositorio; hay que descargar su
carpeta `makehuman/data`.

| Archivo | Qué hace |
|---|---|
| `crear_adulto.gd` | Construye los cuatro cuerpos y los guarda en `assets/models/adulto/`. La mezcla de formas está en `MODELS`, los colores en `CLOTH` y `FACE` |
| `mh_datos.gd` | Lee los datos de MakeHuman y pasa sus huesos a los de Mixamo |
| `ropa.gd` | Túnica, faldón, cinturón, pantalón, botas y vendas, y los dientes y la lengua. Quita la piel que tapan |
| `mechones.gd` | Peinados de mechones planos con textura de hebras: el rapado y los recogidos de mujer |
| `pelo_meshy.gd` | Pasa al juego los peinados y las barbas macizos de Meshy. Las barbas llevan las formas de la boca y los gestos |
| `rasgos.gd` | Ojos, narices, bocas, orejas, parpadeo y gestos (`gesto_*`): qué formas de MakeHuman suma cada estilo |
| `marca.gd` | Hace crecer la marca del micelio por la piel y la pinta en una textura |

```sh
godot --headless --path . -s res://art/adulto/crear_adulto.gd -- datos=<makehuman/data>/ [pelo] [hebras] [marca] [solo=mujer_grande]
```

Con `marca` hay que importar (`--import`) y construir otra vez, para que el modelo la recoja.

Para añadir un peinado de mechones: una entrada en `STYLES` (`mechones.gd`), ponerla en `HAIRS`
(`crear_adulto.gd`) y en las listas de `HeroModel`, y construir con `pelo`. `hebras` vuelve a pintar
la textura (después hay que importar). Los peinados que caen sobre los hombros llevan `shoulders` y salen
uno por constitución.

Los peinados macizos (`degradado`, `corto`, `cascada`…) y todas las barbas son de Meshy: `art/meshy/README.md`.

Shaders: `piel_adulta.gdshader` (piel, cejas, labios, barba incipiente, cicatriz y marca),
`ojo.gdshader`, `boca.gdshader` (dientes y lengua), `ropa.gdshader` y `mechones.gdshader` (pelo y barba). La marca crece con `mark_amount` (0 a 1).

Movimiento (en `scripts/world/`, en este orden, encima de los clips):

- `hero_gestures.gd`: mirada, manos, alcance, huesos de giro (`ArmTwist`, `ForeArmTwist`, `UpLegTwist`:
  el brazo y el muslo se retuercen poco a poco) y la tela que sube con el muslo.
- `hero_springs.gd`: rebote del faldón (8 cadenas `Falda`) y del pelo recogido (`PeloA` y `PeloB`; sus
  puntos van en la malla del peinado, en `cadenas`).
- `ropa.gdshader` saca la túnica de dentro del muslo, con la forma que mide `Ropa._measure_thigh`.
- `hero_face.gd`: expresiones (`MOODS`), que son mezclas de los gestos de `rasgos.gd`. Una nueva es
  una línea ahí; se pone con `show_mood("alegre", segundos)`.

Para añadir un estilo de cara: una entrada en `SHAPES` (`rasgos.gd`) con el nombre `rasgo_estilo`,
construir los cuatro cuerpos y poner el estilo en su lista de `HeroModel` (`EYE_STYLES`,
`NOSE_STYLES`…). Las cejas, la cicatriz, la sombra de barba y las pecas no son malla: las pinta el
shader y se ajustan en `AdultModel` (`BROWS`, `STUBBLE`, `MARKS`).

## Cuerpos base

Ya no salen vestidos: ella va en traje de baño y él en bóxer, pintados en la piel, y su forma y su textura vienen
de Meshy (`art/meshy/README.md`). La ropa irá encima.
`crear_adulto.gd` les da dos retoques a la forma: el largo del antebrazo (`FOREARM`) y la curva del frente del
bóxer (`BOXER_FRONT`).

Además de los huesos de Mixamo tienen los dedos de los pies (`Toe11` … `Toe52`), los cuatro de la
palma (`HandPalm1` … `4`, de los que salen los dedos) y los de giro del cuello y la espinilla (`NeckTwist`,
`LegTwist`): 97 en total. Los mueve `HeroGestures`. Sin túnica no hay faldón, y `HeroSprings` lo tiene en cuenta.
