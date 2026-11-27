extends Node
## Escena raíz: conecta juego, HUD y menú (solo cableado de señales) y aplica preferencias.

const DIFFICULTIES: Array[DifficultyConfig] = [
	preload("res://resources/difficulty_easy.tres"),
	preload("res://resources/difficulty_config.tres"),
	preload("res://resources/difficulty_hard.tres"),
]

const ARG_STAGE: String = "--stage="

var _settings: SettingsStore
var _progress: PlayerProgress
## Nivel estándar en juego (-1 = nivel del día).
var _stage_index: int = -1

@onready var _game: GameManager = $Game
@onready var _hud: Hud = $Hud
@onready var _menu: MainMenu = $MenuLayer/MainMenu


func _ready() -> void:
	_settings = SettingsStore.load_or_default()
	_progress = PlayerProgress.load_from()
	_apply_settings()
	_game.run_started.connect(_hud.on_run_started)
	_game.score_changed.connect(_hud.on_score_changed)
	_game.run_ended.connect(_hud.on_run_ended)
	_game.gems_changed.connect(_hud.on_gems_changed)
	_game.goal_progress_changed.connect(_hud.on_goal_progress_changed)
	_game.debug_stats_changed.connect(_hud.on_debug_stats_changed)
	_game.debug_toggled.connect(_hud.on_debug_toggled)
	_game.speed_changed.connect(_hud.on_speed_changed)
	_game.boss_enabled.connect(_hud.on_boss_enabled)
	_game.boss_hp_changed.connect(_hud.on_boss_hp_changed)
	_game.mirror_changed.connect(_hud.on_mirror_changed)
	_game.run_ended.connect(_on_run_ended)
	_game.run_finished.connect(_on_run_finished)
	_menu.cosmetics_changed.connect(_on_cosmetics_changed)
	_hud.retry_requested.connect(_game.retry)
	_hud.menu_requested.connect(_on_menu_requested)
	_menu.play_requested.connect(_on_play_requested)
	_menu.settings_changed.connect(_on_settings_changed)
	_menu.setup(_settings, DIFFICULTIES, _progress)
	_apply_cosmetics()
	_welcome_back()
	_autostart_from_args()


## Depuración: `-- --stage=N` arranca directo el nivel estándar N (1 = el primero).
func _autostart_from_args() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with(ARG_STAGE):
			continue
		var index: int = arg.substr(ARG_STAGE.length()).to_int() - 1
		var stages: Array[LevelCatalog.Stage] = LevelCatalog.stages()
		if index < 0 or index >= stages.size():
			push_warning("main: %s no es un nivel válido (1..%d)." % [arg, stages.size()])
			return
		_menu.visible = false
		_on_play_requested(stages[index].seed_value, stages[index].difficulty, stages[index].goal_beats())


func _on_play_requested(seed_value: int, difficulty: DifficultyConfig, goal_beats: int) -> void:
	_hud.set_in_game(true)
	_hud.set_goal_enabled(goal_beats > 0)
	_stage_index = LevelCatalog.index_of_seed(seed_value) if goal_beats > 0 else -1
	_game.begin(seed_value, difficulty, goal_beats)


## Guarda el progreso al superar un nivel estándar.
func _on_run_ended(_score: int, _best: int, reason: int) -> void:
	if reason == GameManager.EndReason.CLEARED and _stage_index >= 0:
		_settings.mark_cleared(LevelCatalog.stages()[_stage_index].title)
		_settings.save()


## Premio de racha al abrir el juego en un día nuevo.
func _welcome_back() -> void:
	var reward: int = _progress.register_day(PlayerProgress.today_index())
	_progress.save_to()
	if reward > 0:
		_menu.show_notice("RACHA: %d %s" % [_progress.streak, "DÍA" if _progress.streak == 1 else "DÍAS"],
				"+%d◆ por volver\nmañana: +%d◆" % [reward, _progress.next_streak_reward()])
	_menu.show_menu()


## Gemas, misiones, récord y logros de la partida que terminó.
func _on_run_finished(summary: Dictionary) -> void:
	var stage: LevelCatalog.Stage = LevelCatalog.stages()[_stage_index] if _stage_index >= 0 else null
	summary[&"stage"] = _stage_index
	summary[&"boss"] = stage != null and stage.has_boss()
	summary[&"stage_title"] = stage.title if stage != null else ""
	summary[&"is_today"] = stage == null and int(summary[&"seed"]) == DailySeed.current_seed()
	summary[&"stages_cleared"] = _settings.cleared_stages.size()
	var key: String = PlayerProgress.record_key(stage.title if stage != null else "", int(summary[&"seed"]))
	var result: Dictionary = _progress.apply_run(summary, PlayerProgress.today_index(), key)
	_progress.save_to()
	_hud.show_rewards(result, int(summary[&"distance"]))
	for id: String in result[&"unlocked"]:
		var item: Cosmetics.Item = Cosmetics.find(id)
		if item != null:
			_menu.show_notice("¡DESBLOQUEADO!", "%s\nya está en tu armario" % item.title)


func _on_cosmetics_changed() -> void:
	_progress.save_to()
	_apply_cosmetics()


func _apply_cosmetics() -> void:
	_game.set_cosmetics(_progress.equipped_item(Cosmetics.Slot.HAT),
			_progress.equipped_item(Cosmetics.Slot.SKIN), _progress.equipped_item(Cosmetics.Slot.TRAIL))


func _on_menu_requested() -> void:
	_game.go_to_menu()
	_hud.set_in_game(false)
	_menu.show_menu()


func _on_settings_changed() -> void:
	_apply_settings()
	_settings.save()


func _apply_settings() -> void:
	_settings.apply_audio()
	_hud.set_debug_visible(_settings.show_debug)
