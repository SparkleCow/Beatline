extends "res://tests/base_test.gd"
## Progresión: misiones diarias, racha, gemas, récords, armario y guardado.

const DAY: int = 20600  # Un día cualquiera (días desde 1970).
const TEST_PATH: String = "user://test_progress.cfg"


func _run(extra: Dictionary = {}) -> Dictionary:
	var s: Dictionary = {
		&"distance": 300, &"gems": 4, &"jumps": 10, &"lane_changes": 12, &"ramps": 0, &"bars": 6,
		&"cleared": false, &"stage": -1, &"is_today": true, &"invincible": false, &"seed": 1,
	}
	s.merge(extra, true)
	return s


func test_missions_are_daily_deterministic_and_distinct() -> void:
	var a: Array[DailyMissions.Mission] = DailyMissions.for_day("2026-11-26")
	var b: Array[DailyMissions.Mission] = DailyMissions.for_day("2026-11-26")
	assert_eq(a.size(), DailyMissions.PER_DAY, "3 misiones")
	var kinds: Dictionary = {}
	for i: int in a.size():
		assert_eq(a[i].text, b[i].text, "mismo día, mismas misiones")
		assert_true(a[i].reward > 0 and a[i].target > 0, "meta y premio")
		kinds[a[i].kind] = true
	assert_eq(kinds.size(), a.size(), "tipos distintos")
	var differs: bool = false
	for d: int in range(1, 10):
		if DailyMissions.for_day("2026-12-%02d" % d)[0].text != a[0].text:
			differs = true
	assert_true(differs, "cambian con los días")


func test_mission_progress_sums_or_keeps_best_run() -> void:
	var total := DailyMissions.Mission.new(DailyMissions.Kind.JUMPS, 25, 10, "")
	var v: int = DailyMissions.advance(total, 0, _run())
	v = DailyMissions.advance(total, v, _run())
	assert_eq(v, 20, "acumulada suma")
	v = DailyMissions.advance(total, v, _run())
	assert_eq(v, 25, "no pasa de la meta")
	var single := DailyMissions.Mission.new(DailyMissions.Kind.DISTANCE_ONE_RUN, 900, 10, "")
	var w: int = DailyMissions.advance(single, 0, _run({&"distance": 500}))
	w = DailyMissions.advance(single, w, _run({&"distance": 200}))
	assert_eq(w, 500, "de una partida: cuenta el mejor intento")


func test_streak_grows_resets_and_pays_once_a_day() -> void:
	var p := PlayerProgress.new()
	assert_eq(p.register_day(DAY), PlayerProgress.STREAK_REWARDS[0], "día 1")
	assert_eq(p.register_day(DAY), 0, "mismo día no paga dos veces")
	for i: int in range(1, 7):
		p.register_day(DAY + i)
	assert_eq(p.streak, 7, "7 días seguidos")
	assert_true(p.is_owned(Cosmetics.find("hat_flame_crown")), "corona de fuego desbloqueada")
	p.register_day(DAY + 9)
	assert_eq(p.streak, 1, "saltarse un día reinicia la racha")
	assert_eq(p.best_streak, 7, "la mejor racha se recuerda")


func test_run_pays_gems_records_missions_and_chest() -> void:
	var p := PlayerProgress.new()
	var key: String = PlayerProgress.record_key("", 1)
	var first: Dictionary = p.apply_run(_run(), DAY, key)
	assert_eq(int(first[&"gems"]), 4, "gemas de la partida")
	assert_false(bool(first[&"record"]), "la primera partida no presume récord")
	var better: Dictionary = p.apply_run(_run({&"distance": 500}), DAY, key)
	assert_true(bool(better[&"record"]), "superar el mejor = récord")
	var worse: Dictionary = p.apply_run(_run({&"distance": 100}), DAY, key)
	assert_eq(int(worse[&"best"]), 500, "a X m de tu récord")
	# Forzar las 3 misiones con una partida enorme.
	var huge: Dictionary = _run({&"distance": 99999, &"gems": 999, &"jumps": 999, &"lane_changes": 999,
			&"ramps": 99, &"bars": 99, &"cleared": true, &"stage": 0})
	var paid_before: int = p.missions_completed
	var r: Dictionary = p.apply_run(huge, DAY, key)
	for _i: int in DailyMissions.PER_DAY * 20:
		r = p.apply_run(huge, DAY, key) if p.missions_completed - paid_before < DailyMissions.PER_DAY else r
	assert_eq(p.missions_completed - paid_before, DailyMissions.PER_DAY, "cada misión paga una sola vez")
	assert_true(p.chest_paid, "cofre al completar las 3")
	var gems_now: int = p.gems
	p.apply_run(_run({&"gems": 0}), DAY, key)
	assert_eq(p.gems, gems_now, "sin pagos repetidos")


func test_invincible_runs_give_nothing() -> void:
	var p := PlayerProgress.new()
	var r: Dictionary = p.apply_run(_run({&"invincible": true, &"gems": 50}), DAY, "k")
	assert_eq(p.gems, 0, "modo depuración no da gemas")
	assert_eq(int(r[&"gems"]), 0, "ni las muestra")


func test_locker_buy_equip_and_locks() -> void:
	var p := PlayerProgress.new()
	var cone: Cosmetics.Item = Cosmetics.find("hat_party")
	assert_false(p.buy(cone), "sin gemas no se compra")
	p.gems = cone.price + 5
	assert_true(p.buy(cone), "compra con gemas")
	assert_eq(p.gems, 5, "descuenta el precio")
	assert_eq(p.equipped_item(Cosmetics.Slot.HAT).id, "hat_party", "queda equipado")
	assert_false(p.buy(cone), "no se compra dos veces")
	var kernel: Cosmetics.Item = Cosmetics.find("hat_kernel")
	assert_false(p.equip(kernel), "bloqueado hasta vencer al jefe")
	p.apply_run(_run({&"cleared": true, &"stage": 3, &"boss": true, &"stage_title": "NEON_SIGIL.EXE"}), DAY, "k")
	assert_false(p.equip(kernel), "vencer a GEMINI no desbloquea lo de KERNEL")
	assert_true(p.equip(Cosmetics.find("hat_gemini")), "pero sí lo de GEMINI")
	p.apply_run(_run({&"cleared": true, &"stage": 2, &"boss": true, &"stage_title": "BLACK_SIGNAL.DLL"}), DAY, "k")
	assert_true(p.equip(kernel), "vencer a KERNEL lo desbloquea")
	assert_eq(p.equipped_item(Cosmetics.Slot.SKIN).id, Cosmetics.DEFAULTS[Cosmetics.Slot.SKIN], "skin por defecto")


func test_progress_survives_save_and_load() -> void:
	var p := PlayerProgress.new()
	p.gems = 321
	p.register_day(DAY)
	p.apply_run(_run({&"distance": 777}), DAY, "seed:9")
	p.gems = 500
	p.buy(Cosmetics.find("hat_crown"))
	p.save_to(TEST_PATH)
	var q: PlayerProgress = PlayerProgress.load_from(TEST_PATH)
	assert_eq(q.gems, p.gems, "gemas")
	assert_eq(int(q.best.get("seed:9", 0)), 777, "récord")
	assert_eq(q.streak, 1, "racha")
	assert_eq(q.equipped_item(Cosmetics.Slot.HAT).id, "hat_crown", "gorro equipado")
	assert_eq(q.mission_progress, p.mission_progress, "avance de misiones")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func test_every_hat_builds() -> void:
	var ids: Dictionary = {}
	for item: Cosmetics.Item in Cosmetics.items():
		assert_false(ids.has(item.id), "id repetido %s" % item.id)
		ids[item.id] = true
		if item.slot != Cosmetics.Slot.HAT:
			continue
		var hat: Node3D = HatBuilder.build(item, Vector3.ONE)
		if item.id == "no_hat":
			assert_true(hat == null, "sin gorro = nada")
		else:
			assert_true(hat != null and hat.get_child_count() > 0, "el gorro %s tiene forma" % item.id)
			hat.free()
	for slot: int in Cosmetics.DEFAULTS:
		assert_true(Cosmetics.find(Cosmetics.DEFAULTS[slot]) != null, "el cosmético por defecto existe")
