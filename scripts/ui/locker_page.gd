class_name LockerPage
extends VBoxContainer
## Armario: compra y equipa gorros, skins y estelas con gemas. Vista previa del cubo girando.
## Emite `cosmetics_changed` para que main guarde y vista al cubo del juego.

signal back_requested
signal cosmetics_changed

const TITLE_SIZE: int = 76
const WALLET_SIZE: int = 44
const ITEM_HEIGHT: float = 96.0
const BUTTON_HEIGHT: float = 120.0
const ARROW_WIDTH: float = 120.0
const SPACING: int = 20
const LIST_HEIGHT: float = 560.0
const OWNED_COLOR: Color = NeonPalette.CYAN
const EQUIPPED_COLOR: Color = NeonPalette.LIME
const LOCKED_COLOR: Color = Color(0.55, 0.5, 0.65)
const PRICE_COLOR: Color = Color(1.0, 0.9, 0.2)

var _progress: PlayerProgress
var _slot: Cosmetics.Slot = Cosmetics.Slot.HAT
var _wallet: Label
var _slot_label: Label
var _list: VBoxContainer
var _preview: CosmeticPreview


func setup(progress: PlayerProgress) -> void:
	_progress = progress
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override(&"separation", SPACING)
	add_child(NeonTheme.title_label("ARMARIO", TITLE_SIZE, NeonPalette.PINK, NeonPalette.CYAN, 14))
	_wallet = NeonTheme.title_label("", WALLET_SIZE, PRICE_COLOR, Color.BLACK, 6)
	add_child(_wallet)
	_preview = CosmeticPreview.create()
	add_child(_preview)
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", SPACING)
	row.add_child(_arrow("◀", -1))
	_slot_label = Label.new()
	_slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_slot_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slot_label.add_theme_color_override(&"font_color", NeonPalette.CYAN)
	row.add_child(_slot_label)
	row.add_child(_arrow("▶", 1))
	add_child(row)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0.0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.custom_minimum_size.x = 1.0
	_list.add_theme_constant_override(&"separation", SPACING / 2)
	scroll.add_child(_list)
	var back := Button.new()
	back.text = "◀  VOLVER"
	back.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	back.pressed.connect(back_requested.emit)
	add_child(back)


func refresh() -> void:
	_wallet.text = "◆ %d" % _progress.gems
	_slot_label.text = Cosmetics.SLOT_NAMES[_slot]
	_preview.show_items(_progress.equipped_item(Cosmetics.Slot.HAT), _progress.equipped_item(Cosmetics.Slot.SKIN))
	for child: Node in _list.get_children():
		child.queue_free()
	var equipped: Cosmetics.Item = _progress.equipped_item(_slot)
	for item: Cosmetics.Item in Cosmetics.by_slot(_slot):
		var b := Button.new()
		b.custom_minimum_size = Vector2(0.0, ITEM_HEIGHT)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		# Sin esto el texto largo ensancha la lista y la página se sale de la pantalla.
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		var color: Color = OWNED_COLOR
		if item == equipped:
			b.text = "✓  %s   ·   EQUIPADO" % item.title
			color = EQUIPPED_COLOR
		elif _progress.is_owned(item):
			b.text = "   %s   ·   usar" % item.title
		elif not _progress.is_unlocked(item):
			b.text = "✖  %s   ·   %s" % [item.title, Cosmetics.unlock_text(item.unlock)]
			color = LOCKED_COLOR
		else:
			b.text = "   %s   ·   %d◆" % [item.title, item.price]
			color = PRICE_COLOR if _progress.can_buy(item) else LOCKED_COLOR
		b.add_theme_color_override(&"font_color", color)
		b.pressed.connect(_on_item.bind(item))
		_list.add_child(b)


func _arrow(text: String, direction: int) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(ARROW_WIDTH, BUTTON_HEIGHT * 0.8)
	b.pressed.connect(func() -> void:
		_slot = posmod(_slot + direction, Cosmetics.SLOT_NAMES.size()) as Cosmetics.Slot
		refresh())
	return b


func _on_item(item: Cosmetics.Item) -> void:
	var changed: bool = _progress.equip(item) if _progress.is_owned(item) else _progress.buy(item)
	if changed:
		cosmetics_changed.emit()
	refresh()
