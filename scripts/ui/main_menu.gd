class_name MainMenu
extends Control
## Menú principal Y2K: JUGAR, selector de nivel (hoy, ayer y los niveles estándar),
## dificultad y opciones (volumen, efectos, depuración). Por código.
## Solo emite señales; main.gd las conecta con el juego.

## `goal_beats` > 0 = nivel fijo con meta; 0 = partida sin fin.
signal play_requested(seed_value: int, difficulty: DifficultyConfig, goal_beats: int)
signal settings_changed
## Se compró o equipó un cosmético (main guarda y viste al cubo).
signal cosmetics_changed

## Cuántos días hacia atrás se pueden jugar: solo hoy (0) y ayer (1).
const MAX_DAYS_BACK: int = 1
## Primer índice del selector que es un nivel estándar (después de hoy y ayer).
const FIRST_STAGE_CHOICE: int = MAX_DAYS_BACK + 1
const CLEARED_MARK: String = "  ✓"
const STAR_ON: String = "★"
const STAR_OFF: String = "☆"
const MONTHS: Array[String] = ["ENE", "FEB", "MAR", "ABR", "MAY", "JUN", "JUL", "AGO", "SEP", "OCT", "NOV", "DIC"]
const SCREEN_MARGIN: int = 70
const SPACING: int = 28
const PLAY_HEIGHT: float = 170.0
const BUTTON_HEIGHT: float = 120.0
const ARROW_WIDTH: float = 120.0
const TITLE_SIZE: int = 150
const GIF_SIDE: float = 110.0
const SUBTITLE_SIZE: int = 36
const OPTIONS_TITLE_SIZE: int = 80
const PLAY_FONT_SIZE: int = 80
const CAPTION_SIZE: int = 30
const INFO_SIZE: int = 26
const DIM_COLOR: Color = Color(0.0, 0.0, 0.05, 0.45)
## Pulso del título al tempo del nivel seleccionado (solo cosmético).
const TITLE_PULSE: float = 0.06
const PULSE_DECAY: float = 5.0
const MSEC_PER_MIN: float = 60000.0
const WALLET_SIZE: int = 40
const NOTICE_TITLE_SIZE: int = 56
const NOTICE_TEXT_SIZE: int = 34
const NOTICE_WIDTH: float = 820.0

var _settings: SettingsStore
var _difficulties: Array[DifficultyConfig] = []
var _level_choice: int = 0
var _selected_bpm: float = 120.0

var _main_page: VBoxContainer
var _options_page: VBoxContainer
var _title: Label
var _play_button: Button
var _level_label: Label
var _difficulty_label: Label
var _info_label: Label
var _volume_slider: HSlider
var _sfx_slider: HSlider
var _debug_check: CheckButton
var _stages: Array[LevelCatalog.Stage] = []
var _progress: PlayerProgress
var _wallet_label: Label
var _missions_page: MissionsPage
var _locker_page: LockerPage
var _notice: RetroWindow
var _notice_title: Label
var _notice_text: Label
## Avisos pendientes (título, texto): se muestran de a uno.
var _notices: Array[PackedStringArray] = []


func setup(settings: SettingsStore, difficulties: Array[DifficultyConfig], progress: PlayerProgress) -> void:
	_settings = settings
	_progress = progress
	_difficulties = difficulties
	_stages = LevelCatalog.stages()
	_settings.difficulty_index = clampi(_settings.difficulty_index, 0, _difficulties.size() - 1)
	theme = NeonTheme.build()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_refresh()
	show_menu()


func show_menu() -> void:
	visible = true
	_main_page.visible = true
	_options_page.visible = false
	_missions_page.visible = false
	_locker_page.visible = false
	_refresh()  # Puede haber un nivel recién superado o gemas nuevas.
	_play_button.grab_focus()


func _process(_delta: float) -> void:
	if not visible or _title == null:
		return
	# Late al tempo del nivel elegido usando el reloj absoluto (no gameplay).
	var beats: float = float(Time.get_ticks_msec()) * _selected_bpm / MSEC_PER_MIN
	var pulse: float = exp(-fposmod(beats, 1.0) * PULSE_DECAY)
	_title.scale = Vector2.ONE * (1.0 + pulse * TITLE_PULSE)


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = DIM_COLOR
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	_main_page = _page()
	add_child(_main_page)
	_options_page = _page()
	add_child(_options_page)

	# --- Página principal ---
	_title = NeonTheme.title_label("BEATLINE", TITLE_SIZE, NeonPalette.PINK, NeonPalette.CYAN, 20)
	_title.resized.connect(func() -> void: _title.pivot_offset = _title.size * 0.5)
	_main_page.add_child(_title)
	_main_page.add_child(NeonTheme.title_label("✦ un nivel nuevo cada día ✦", SUBTITLE_SIZE,
			NeonPalette.CYAN, NeonPalette.PURPLE, 6))
	_wallet_label = NeonTheme.title_label("", WALLET_SIZE, Color(1.0, 0.9, 0.2), Color.BLACK, 6)
	_main_page.add_child(_wallet_label)
	_main_page.add_child(_gif_row())
	_main_page.add_child(_spacer())

	# Los controles viven dentro de una ventana retro.
	var window: RetroWindow = RetroWindow.create("beatline.exe", NeonPalette.PINK)
	window.mouse_filter = Control.MOUSE_FILTER_PASS
	_main_page.add_child(window)
	var panel: VBoxContainer = window.body
	panel.add_theme_constant_override(&"separation", SPACING)

	_play_button = _button("▶  JUGAR", PLAY_HEIGHT)
	_play_button.add_theme_font_size_override(&"font_size", PLAY_FONT_SIZE)
	_play_button.pressed.connect(_on_play)
	panel.add_child(_play_button)

	panel.add_child(_caption("NIVEL"))
	_level_label = _selector(panel, _on_level_step)
	panel.add_child(_caption("DIFICULTAD"))
	_difficulty_label = _selector(panel, _on_difficulty_step)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override(&"separation", SPACING)
	var missions_button: Button = _button("MISIONES", BUTTON_HEIGHT)
	missions_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	missions_button.pressed.connect(_show_page.bind(1))
	var locker_button: Button = _button("ARMARIO", BUTTON_HEIGHT)
	locker_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	locker_button.pressed.connect(_show_page.bind(2))
	meta_row.add_child(missions_button)
	meta_row.add_child(locker_button)
	panel.add_child(meta_row)
	var options_button: Button = _button("OPCIONES", BUTTON_HEIGHT)
	options_button.pressed.connect(_show_options)
	panel.add_child(options_button)
	_main_page.add_child(_spacer())
	_info_label = NeonTheme.title_label("", INFO_SIZE, NeonPalette.LIME, Color.BLACK, 4)
	_main_page.add_child(_info_label)

	# --- Página de opciones ---
	_options_page.add_child(NeonTheme.title_label("OPCIONES", OPTIONS_TITLE_SIZE, NeonPalette.CYAN, NeonPalette.PINK, 14))
	_options_page.add_child(_spacer())
	_options_page.add_child(_caption("VOLUMEN"))
	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.05
	_volume_slider.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT * 0.6)
	_volume_slider.value = _settings.volume
	_volume_slider.value_changed.connect(_on_volume_changed)
	_options_page.add_child(_volume_slider)
	_options_page.add_child(_caption("EFECTOS"))
	_sfx_slider = HSlider.new()
	_sfx_slider.min_value = 0.0
	_sfx_slider.max_value = 1.0
	_sfx_slider.step = 0.05
	_sfx_slider.custom_minimum_size = Vector2(0.0, BUTTON_HEIGHT * 0.6)
	_sfx_slider.value = _settings.sfx_volume
	_sfx_slider.value_changed.connect(_on_sfx_volume_changed)
	_options_page.add_child(_sfx_slider)
	_debug_check = CheckButton.new()
	_debug_check.text = "Datos de depuración (F3)"
	_debug_check.button_pressed = _settings.show_debug
	_debug_check.toggled.connect(_on_debug_toggled)
	_options_page.add_child(_debug_check)
	_options_page.add_child(_spacer())
	var back: Button = _button("◀  VOLVER", BUTTON_HEIGHT)
	back.pressed.connect(show_menu)
	_options_page.add_child(back)

	# --- Misiones y armario ---
	_missions_page = MissionsPage.new()
	_place_page(_missions_page)
	_missions_page.setup(_progress)
	_missions_page.back_requested.connect(show_menu)
	_locker_page = LockerPage.new()
	_place_page(_locker_page)
	_locker_page.setup(_progress)
	_locker_page.back_requested.connect(show_menu)
	_locker_page.cosmetics_changed.connect(cosmetics_changed.emit)
	_build_notice()


func _place_page(page: VBoxContainer) -> void:
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = SCREEN_MARGIN
	page.offset_right = -SCREEN_MARGIN
	page.offset_top = SCREEN_MARGIN
	page.offset_bottom = -SCREEN_MARGIN
	page.visible = false
	add_child(page)


## 1 = misiones, 2 = armario.
func _show_page(which: int) -> void:
	_main_page.visible = false
	_missions_page.visible = which == 1
	_locker_page.visible = which == 2
	if which == 1:
		_missions_page.refresh()
	else:
		_locker_page.refresh()


## Aviso emergente (racha, desbloqueos). Si ya hay uno abierto, espera su turno.
func show_notice(title: String, text: String) -> void:
	_notices.append(PackedStringArray([title, text]))
	if not _notice.visible:
		_next_notice()


func _next_notice() -> void:
	if _notices.is_empty():
		_notice.visible = false
		return
	var n: PackedStringArray = _notices.pop_front()
	_notice_title.text = n[0]
	_notice_text.text = n[1]
	_notice.visible = true


func _build_notice() -> void:
	_notice = RetroWindow.create("premio.exe", NeonPalette.ORANGE)
	_notice.custom_minimum_size.x = NOTICE_WIDTH
	_notice.set_anchors_preset(Control.PRESET_CENTER)
	_notice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_notice.grow_vertical = Control.GROW_DIRECTION_BOTH
	_notice_title = NeonTheme.title_label("", NOTICE_TITLE_SIZE, NeonPalette.ORANGE, Color.BLACK, 8)
	_notice_text = NeonTheme.title_label("", NOTICE_TEXT_SIZE, Color(1.0, 0.9, 0.2), Color.BLACK, 4)
	_notice_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notice.body.add_child(_notice_title)
	_notice.body.add_child(_notice_text)
	var ok: Button = _button("¡GENIAL!", BUTTON_HEIGHT)
	ok.pressed.connect(_next_notice)
	_notice.body.add_child(ok)
	_notice.visible = false
	add_child(_notice)


func _page() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.offset_left = SCREEN_MARGIN
	page.offset_right = -SCREEN_MARGIN
	page.offset_top = SCREEN_MARGIN
	page.offset_bottom = -SCREEN_MARGIN
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_theme_constant_override(&"separation", SPACING)
	return page


## Fila decorativa de "GIFs" Y2K. Cada uno se reemplaza con assets/sprites/menu_gif_N.png.
func _gif_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override(&"separation", SPACING * 2)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kinds: Array[RetroGif.Kind] = [RetroGif.Kind.STAR, RetroGif.Kind.GLOBE, RetroGif.Kind.EQUALIZER]
	var colors: Array[Color] = [NeonPalette.LIME, NeonPalette.CYAN, NeonPalette.PINK]
	for i: int in kinds.size():
		row.add_child(RetroGif.from_asset("menu_gif_%d" % (i + 1), kinds[i], GIF_SIDE,
				colors[i], NeonPalette.PURPLE))
	return row


func _spacer() -> Control:
	var c := Control.new()
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


func _caption(text: String) -> Label:
	return NeonTheme.title_label(text, CAPTION_SIZE, NeonPalette.PINK, Color.BLACK, 6)


func _button(text: String, height: float) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0.0, height)
	return b


## Fila [◀] etiqueta [▶]. Devuelve la etiqueta; `on_step` recibe -1 o +1.
func _selector(parent: Container, on_step: Callable) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override(&"separation", SPACING)
	var left: Button = _button("◀", BUTTON_HEIGHT)
	left.custom_minimum_size.x = ARROW_WIDTH
	left.pressed.connect(on_step.bind(-1))
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.add_theme_color_override(&"font_color", NeonPalette.CYAN)
	var right: Button = _button("▶", BUTTON_HEIGHT)
	right.custom_minimum_size.x = ARROW_WIDTH
	right.pressed.connect(on_step.bind(1))
	row.add_child(left)
	row.add_child(label)
	row.add_child(right)
	parent.add_child(row)
	return label


## Opciones del selector: 0 = hoy, 1 = ayer, luego los niveles estándar en orden.
func _choice_count() -> int:
	return FIRST_STAGE_CHOICE + _stages.size()


func _selected_stage() -> LevelCatalog.Stage:
	if _level_choice < FIRST_STAGE_CHOICE:
		return null
	return _stages[_level_choice - FIRST_STAGE_CHOICE]


func _selected_seed() -> int:
	var stage: LevelCatalog.Stage = _selected_stage()
	if stage != null:
		return stage.seed_value
	if _level_choice == 0:
		return DailySeed.current_seed()
	return DailySeed.seed_for_days_ago(_level_choice)


func _level_text() -> String:
	var stage: LevelCatalog.Stage = _selected_stage()
	if stage != null:
		var mark: String = CLEARED_MARK if _settings.is_cleared(stage.title) else ""
		return "%d · %s%s" % [_level_choice - FIRST_STAGE_CHOICE + 1, stage.title, mark]
	var d: Dictionary = DailySeed.utc_date_days_ago(_level_choice)
	var date: String = "%02d %s" % [int(d["day"]), MONTHS[int(d["month"]) - 1]]
	return ("HOY · " if _level_choice == 0 else "AYER · ") + date


## Estrellas de dificultad de un nivel estándar (su posición en la lista).
func _stars(index: int) -> String:
	return STAR_ON.repeat(index + 1) + STAR_OFF.repeat(maxi(_stages.size() - index - 1, 0))


func _refresh() -> void:
	if _level_label == null:
		return
	_wallet_label.text = "◆ %d     RACHA %d" % [_progress.gems, _progress.streak]
	_level_label.text = _level_text()
	var stage: LevelCatalog.Stage = _selected_stage()
	var seed_value: int = _selected_seed()
	_selected_bpm = GameManager.bpm_for_seed(seed_value, load("res://resources/music_config.tres") as MusicConfig)
	if stage != null:
		_difficulty_label.text = "FIJA  " + _stars(_level_choice - FIRST_STAGE_CHOICE)
		_info_label.text = "%s\n♪ %d BPM  ·  meta: %d compases" % [stage.tagline, _selected_bpm, stage.goal_bars]
	else:
		_difficulty_label.text = _difficulties[_settings.difficulty_index].display_name.to_upper()
		_info_label.text = "♪ %d BPM  ·  semilla %d" % [_selected_bpm, seed_value]


func _on_level_step(direction: int) -> void:
	# ▶ avanza por la lista (hoy, ayer, nivel 1, 2...) y ◀ retrocede; da la vuelta.
	_level_choice = posmod(_level_choice + direction, _choice_count())
	_refresh()


func _on_difficulty_step(direction: int) -> void:
	if _selected_stage() != null:
		return  # Los niveles estándar traen su propia dificultad.
	_settings.difficulty_index = posmod(_settings.difficulty_index + direction, _difficulties.size())
	settings_changed.emit()
	_refresh()


func _on_play() -> void:
	visible = false
	var stage: LevelCatalog.Stage = _selected_stage()
	if stage != null:
		play_requested.emit(stage.seed_value, stage.difficulty, stage.goal_beats())
	else:
		play_requested.emit(_selected_seed(), _difficulties[_settings.difficulty_index], 0)


func _show_options() -> void:
	_main_page.visible = false
	_options_page.visible = true
	_volume_slider.grab_focus()


func _on_volume_changed(value: float) -> void:
	_settings.volume = value
	settings_changed.emit()


func _on_sfx_volume_changed(value: float) -> void:
	_settings.sfx_volume = value
	settings_changed.emit()


func _on_debug_toggled(on: bool) -> void:
	_settings.show_debug = on
	settings_changed.emit()
