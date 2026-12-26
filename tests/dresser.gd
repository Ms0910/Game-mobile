class_name TestDresser
extends RefCounted
## Para las pruebas: pone cualquier arma. Como cada una es de una clase, convierte antes al personaje en alguien de esa clase, sin tocar lo
## demás que lleve; en el juego la clase no cambia nunca.


static func arm(game: Node, id: String) -> void:
	var who := GameData.class_for(GameData.GEAR[id]["model"])
	game.character.hero_class = who
	game.equipment.hero_class = who
	game.reset_skill_bar()
	for item: Dictionary in game.equipment.items:
		if item["id"] == id:
			game.equip_item(item["uid"])
			return
	game.equip_item(game.add_gear(id))
