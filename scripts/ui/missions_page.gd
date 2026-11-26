class_name MissionsPage
extends VBoxContainer
## Página del menú con las misiones del día, el cofre y la racha. Solo muestra; el avance
## lo calcula PlayerProgress al terminar cada partida.

signal back_requested

const TITLE_SIZE: int = 76
const ROW_SIZE: int = 30
const SMALL_SIZE: int = 26
const BUTTON_HEIGHT: float = 120.0
const SPACING: int = 24
const STREAK_GOAL: int = 7
const DONE_COLOR: Color = NeonPalette.LIME
const TODO_COLOR: Color = NeonPalette.CYAN

var _progress: PlayerProgress
var _missions_box: VBoxContainer
var _chest_label: Label
var _streak_label: Label


func setup(progress: PlayerProgress) -> void:
	_progress = progress
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override(&"separation", SPACING)
	add_child(NeonTheme.title_label("MISIONES", TITLE_SIZE, NeonPalette.LIME, NeonPalette.PURPLE, 14))
	var window: RetroWindow = RetroWindow.create("hoy.txt", NeonPalette.LIME)
	add_child(window)
	_missions_box = VBoxContainer.new()
	_missions_box.add_theme_constant_override(&"separation", SPACING)
	window.body.add_child(_missions_box)
	_chest_label = _label("", ROW_SIZE, NeonPalette.ORANGE)
	window.body.add_child(_chest_label)
	var streak_window: RetroWindow = RetroWindow.create("racha.exe", NeonPalette.ORANGE)
	add_child(streak_window)
	_streak_label = _label("", ROW_SIZE, NeonPalette.ORANGE)
	streak_window.body.add_child(_streak_label)
	var back := Button.new()
	back.text = "◀  VOLVER"
	back.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT)
	back.pressed.connect(back_requested.emit)
	add_child(back)


func refresh() -> void:
	for child: Node in _missions_box.get_children():
		child.queue_free()
	var day: int = PlayerProgress.today_index()
	var list: Array[DailyMissions.Mission] = _progress.missions_for(day)
	var done: int = 0
	for i: int in list.size():
		var m: DailyMissions.Mission = list[i]
		var value: int = _progress.mission_progress[i]
		var finished: bool = value >= m.target
		done += 1 if finished else 0
		var mark: String = "✓ " if finished else "□ "
		_missions_box.add_child(_label(mark + m.text, ROW_SIZE, DONE_COLOR if finished else TODO_COLOR))
		var detail: String = "%d / %d   ·   +%d◆" % [value, m.target, m.reward]
		_missions_box.add_child(_label(detail, SMALL_SIZE, NeonTheme.TEXT))
	if _progress.chest_paid:
		_chest_label.text = "✦ COFRE ABIERTO ✦"
	else:
		_chest_label.text = "COFRE: %d/%d misiones  →  +%d◆" % [done, list.size(), DailyMissions.CHEST_REWARD]
	var to_crown: int = maxi(STREAK_GOAL - _progress.best_streak, 0)
	var crown: String = "Corona de fuego: ¡tuya!" if to_crown == 0 else "Corona de fuego en %d días" % to_crown
	_streak_label.text = "RACHA: %d %s\nmañana: +%d◆\n%s" % [_progress.streak,
			"día" if _progress.streak == 1 else "días", _progress.next_streak_reward(), crown]


func _label(text: String, size: int, color: Color) -> Label:
	var label: Label = NeonTheme.title_label(text, size, color, Color.BLACK, 4)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
