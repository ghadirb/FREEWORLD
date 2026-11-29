extends RefCounted
## شبیه‌سازی جهان در غیاب بازیکن (جهان بسته بوده یا بازیکن در سیارهٔ دیگری بوده).
## سه سطح: ۱) شخصیت نزدیک به محل بازیکن ← دورهای کامل تصمیم‌گیری با اقدام واقعی؛
## ۲) شخصیت دور ← دورهای کم (یک‌چهارم)؛ ۳) اقتصاد و رشد جهان ← گام‌های درشت CityState.tick (مزرعه، کارگاه، قیمت، روز و مهاجرت).
## همه چیز از همان APIهای واقعی بازی می‌گذرد؛ جنگ و مبارزه در غیاب اجرا نمی‌شود.

const FWConst = preload("res://scripts/core/const.gd")
const CharAI = preload("res://scripts/server/char_ai.gd")


## ثانیه‌های بازی که باید جبران شوند (۰ = لازم نیست).
static func away_world_seconds(cs, now_unix: int) -> float:
	if int(cs.saved_unix) <= 0 or float(cs.time_speed) <= 0.0:
		return 0.0
	var real: float = float(now_unix - int(cs.saved_unix))
	if real < FWConst.ABSENCE_MIN_REAL:
		return 0.0
	return minf(real * FWConst.TIME_SCALE * float(cs.time_speed), float(FWConst.ABSENCE_MAX_WORLD_DAYS) * 86400.0)


static func _is_near(cs, npc: Dictionary) -> bool:
	var p := Vector2(float(npc["x"]), float(npc["z"]))
	var spots: Array = [CharAI.plaza()]
	for name in cs.accounts:
		var pos: Variant = cs.accounts[name].get("pos", null)
		if pos is Array and (pos as Array).size() >= 3 and not str(name).begins_with("ai:"):
			spots.append(Vector2(float(pos[0]), float(pos[2])))
	for sp in spots:
		if (sp as Vector2).distance_to(p) <= FWConst.AI_FAR_RADIUS:
			return true
	return false


static func _totals(cs) -> Dictionary:
	var t := {"built": 0, "gathered": 0, "sold": 0, "thoughts": 0}
	for npc in cs.npcs:
		if CharAI.is_ai(npc):
			var st: Dictionary = npc["ai"]["stats"]
			for k in t:
				t[k] = int(t[k]) + int(st.get(k, 0))
	return t


## جبران غیاب. نتیجه: {world_s, days, cycles, chars, built, gathered, sold}؛ گزارش در cs.absence هم می‌ماند.
static func catch_up(cs, away_world_s: float) -> Dictionary:
	var rep := {"world_s": 0.0, "days": 0.0, "cycles": 0, "chars": 0, "built": 0, "gathered": 0, "sold": 0}
	if away_world_s < FWConst.ABSENCE_CYCLE_WORLD * 0.5 or float(cs.time_speed) <= 0.0:
		return rep
	var total: int = clampi(int(ceil(away_world_s / FWConst.ABSENCE_CYCLE_WORLD)), 1, FWConst.ABSENCE_MAX_WORLD_DAYS * 24)
	var near_cap: int = int(FWConst.ABSENCE_CYCLES_NEAR.get(str(cs.ai_settings["level"]), 16))
	var chars: Array = []
	for npc in cs.npcs:
		if CharAI.is_ai(npc):
			var quota: int = mini(total, near_cap)
			if not _is_near(cs, npc):
				quota = maxi(1, int(float(quota) / float(FWConst.ABSENCE_FAR_DIV)))
			chars.append({"npc": npc, "stride": maxi(1, int(ceil(float(total) / float(quota))))})
	var before: Dictionary = _totals(cs)
	var delta: float = FWConst.ABSENCE_CYCLE_WORLD / (FWConst.TIME_SCALE * float(cs.time_speed))
	var cycles := 0
	for c in total:
		cs.tick(delta)
		for ch in chars:
			if c % int(ch["stride"]) == 0:
				CharAI.absence_cycle(cs, ch["npc"], FWConst.ABSENCE_STEP_LIMIT)
				cycles += 1
	for ch2 in chars:
		CharAI._log(ch2["npc"]["ai"], "away:%dh" % int(away_world_s / 3600.0), cs)
	cs.ai_events.clear()   # جهان هنوز به کسی اعلام نمی‌شود؛ گزارش یک‌جا می‌رسد
	var after: Dictionary = _totals(cs)
	rep["world_s"] = away_world_s
	rep["days"] = snappedf(away_world_s / 86400.0, 0.1)
	rep["cycles"] = cycles
	rep["chars"] = chars.size()
	rep["built"] = int(after["built"]) - int(before["built"])
	rep["gathered"] = int(after["gathered"]) - int(before["gathered"])
	rep["sold"] = int(after["sold"]) - int(before["sold"])
	cs.absence = rep
	return rep
