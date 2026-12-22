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
| `ropa.gd` | Túnica, faldón, cinturón, pantalón, botas y vendas. Quita la piel que tapan |
| `mechones.gd` | Peinados y barbas de mechones planos con textura de hebras: ligeros y con un leve vaivén en las puntas |
| `rasgos.gd` | Ojos, narices, bocas, orejas y parpadeo: qué formas de MakeHuman suma cada estilo |
| `marca.gd` | Hace crecer la marca del micelio por la piel y la pinta en una textura |

```sh
godot --headless --path . -s res://art/adulto/crear_adulto.gd -- datos=<makehuman/data>/ [pelo] [barba] [hebras] [marca] [solo=mujer_grande]
```

Con `marca` hay que importar (`--import`) y construir otra vez, para que el modelo la recoja.

Para añadir un peinado o una barba: una entrada en `STYLES` o `BEARDS` (`mechones.gd`), ponerla en `HAIRS`
(`crear_adulto.gd`) y en las listas de `HeroModel`, y construir con `pelo` o `barba`. `hebras` vuelve a pintar
la textura (después hay que importar). Los peinados que caen sobre los hombros llevan `shoulders` y salen
uno por constitución.

Shaders: `piel_adulta.gdshader` (piel, cejas, labios, barba incipiente, cicatriz y marca),
`ojo.gdshader`, `ropa.gdshader` y `mechones.gdshader` (pelo y barba). La marca crece con `mark_amount` (0 a 1).

Para añadir un estilo de cara: una entrada en `SHAPES` (`rasgos.gd`) con el nombre `rasgo_estilo`,
construir los cuatro cuerpos y poner el estilo en su lista de `HeroModel` (`EYE_STYLES`,
`NOSE_STYLES`…). Las cejas, la cicatriz, la sombra de barba y las pecas no son malla: las pinta el
shader y se ajustan en `AdultModel` (`BROWS`, `STUBBLE`, `MARKS`).
