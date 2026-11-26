class_name Cosmetics
extends RefCounted
## Catálogo de cosméticos del cubo: gorros, skins (color del cubo) y estelas.
## Se compran con gemas o se desbloquean con logros. Solo datos: la geometría de los gorros
## está en HatBuilder y lo que el jugador tiene, en PlayerProgress.

enum Slot { HAT, SKIN, TRAIL }

## Condiciones de desbloqueo (además de pagar `price`).
const UNLOCK_NONE: String = ""
const UNLOCK_STREAK_7: String = "streak7"
const UNLOCK_BOSS: String = "boss"
const UNLOCK_MISSIONS_10: String = "missions10"
const UNLOCK_ALL_STAGES: String = "all_stages"

## Lo que cada jugador tiene desde el principio (uno por ranura).
const DEFAULTS: Dictionary[int, String] = {
	Slot.HAT: "no_hat", Slot.SKIN: "skin_white", Slot.TRAIL: "trail_cyan",
}

const SLOT_NAMES: Array[String] = ["GORROS", "SKINS", "ESTELAS"]


class Item:
	extends RefCounted
	var id: String
	var title: String
	var slot: Slot
	## Precio en gemas (0 = gratis una vez desbloqueado).
	var price: int
	var unlock: String
	var color: Color
	var accent: Color

	func _init(p_id: String, p_title: String, p_slot: Slot, p_price: int, p_unlock: String,
			p_color: Color, p_accent: Color) -> void:
		id = p_id
		title = p_title
		slot = p_slot
		price = p_price
		unlock = p_unlock
		color = p_color
		accent = p_accent


static var _items: Array[Item] = []


static func items() -> Array[Item]:
	if not _items.is_empty():
		return _items
	var pink: Color = NeonPalette.PINK
	var cyan: Color = NeonPalette.CYAN
	var lime: Color = NeonPalette.LIME
	var gold := Color(1.0, 0.8, 0.2)
	var red := Color(1.0, 0.05, 0.1)
	# Gorros (la forma la decide HatBuilder por id).
	_add("no_hat", "Sin gorro", Slot.HAT, 0, UNLOCK_NONE, Color.WHITE, Color.WHITE)
	_add("hat_party", "Cono de fiesta", Slot.HAT, 60, UNLOCK_NONE, pink, lime)
	_add("hat_cap", "Gorra", Slot.HAT, 80, UNLOCK_NONE, cyan, pink)
	_add("hat_antenna", "Antena", Slot.HAT, 100, UNLOCK_NONE, lime, red)
	_add("hat_halo", "Aureola", Slot.HAT, 120, UNLOCK_NONE, gold, gold)
	_add("hat_horns", "Cuernos", Slot.HAT, 150, UNLOCK_NONE, red, red)
	_add("hat_headphones", "Audífonos", Slot.HAT, 180, UNLOCK_NONE, NeonPalette.PURPLE, cyan)
	_add("hat_mohawk", "Cresta punk", Slot.HAT, 200, UNLOCK_NONE, pink, cyan)
	_add("hat_witch", "Sombrero de bruja", Slot.HAT, 250, UNLOCK_NONE, NeonPalette.PURPLE, lime)
	_add("hat_crown", "Corona", Slot.HAT, 400, UNLOCK_NONE, gold, pink)
	_add("hat_flame_crown", "Corona de fuego", Slot.HAT, 0, UNLOCK_STREAK_7, NeonPalette.ORANGE, red)
	_add("hat_kernel", "Cuernos de KERNEL", Slot.HAT, 0, UNLOCK_BOSS, red, lime)
	# Skins: color de las aristas del cubo.
	_add("skin_white", "Blanco", Slot.SKIN, 0, UNLOCK_NONE, Color.WHITE, Color.WHITE)
	_add("skin_pink", "Rosa neón", Slot.SKIN, 50, UNLOCK_NONE, pink, pink)
	_add("skin_cyan", "Cian", Slot.SKIN, 50, UNLOCK_NONE, cyan, cyan)
	_add("skin_acid", "Ácido", Slot.SKIN, 120, UNLOCK_NONE, lime, lime)
	_add("skin_gold", "Oro", Slot.SKIN, 500, UNLOCK_NONE, gold, gold)
	_add("skin_holo", "Holograma", Slot.SKIN, 0, UNLOCK_MISSIONS_10, Color(0.7, 0.6, 1.0), cyan)
	_add("skin_void", "Vacío", Slot.SKIN, 0, UNLOCK_ALL_STAGES, Color(0.25, 0.0, 0.4), red)
	# Estelas.
	_add("trail_cyan", "Cian", Slot.TRAIL, 0, UNLOCK_NONE, cyan, cyan)
	_add("trail_pink", "Rosa", Slot.TRAIL, 40, UNLOCK_NONE, pink, pink)
	_add("trail_lime", "Lima", Slot.TRAIL, 40, UNLOCK_NONE, lime, lime)
	_add("trail_white", "Blanca", Slot.TRAIL, 80, UNLOCK_NONE, Color.WHITE, Color.WHITE)
	_add("trail_fire", "Fuego", Slot.TRAIL, 150, UNLOCK_NONE, NeonPalette.ORANGE, red)
	_add("trail_gold", "Oro", Slot.TRAIL, 300, UNLOCK_NONE, gold, gold)
	return _items


static func by_slot(slot: Slot) -> Array[Item]:
	var out: Array[Item] = []
	for item: Item in items():
		if item.slot == slot:
			out.append(item)
	return out


static func find(id: String) -> Item:
	for item: Item in items():
		if item.id == id:
			return item
	return null


## Texto de la condición de desbloqueo para el armario.
static func unlock_text(unlock: String) -> String:
	match unlock:
		UNLOCK_STREAK_7:
			return "racha de 7 días"
		UNLOCK_BOSS:
			return "vence a KERNEL"
		UNLOCK_MISSIONS_10:
			return "10 misiones"
		UNLOCK_ALL_STAGES:
			return "supera todos los niveles"
	return ""


static func _add(id: String, title: String, slot: Slot, price: int, unlock: String, color: Color, accent: Color) -> void:
	_items.append(Item.new(id, title, slot, price, unlock, color, accent))
