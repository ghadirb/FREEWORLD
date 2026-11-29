extends RefCounted
## دشمنان وحشی در جهان آزاد (پروتکل ۴۷، سمت سرور).
## شب‌ها نزدیک بازیکن‌ها پیدا می‌شوند، به سمتشان می‌دوند و حمله می‌کنند؛ بازیکن خودکار (مناسب لمسی)
## به نزدیک‌ترین دشمن در برد می‌زند. آسیب و پاداش را این ماژول حساب می‌کند و رویداد برمی‌گرداند؛
## اعمال سلامت/پول روی حساب کار city_state است. وضعیت دشمنان ذخیره نمی‌شود.

const FWConst = preload("res://scripts/core/const.gd")

var mobs: Array = []                 # [{id, kind, p: Vector2, hp, cd}]
var _next_id := 1
var _spawn_acc := 0.0
var _send_acc := 0.0
var _atk_cd: Dictionary = {}         # نام بازیکن → ثانیهٔ باقی‌ماندهٔ استراحت ضربه
var rng := RandomNumberGenerator.new()
var invasion := false                # حادثهٔ «هجوم بیگانگان»: شب و روز، سریع‌تر و بیشتر (docs/SPACE_WAR.md)
var space := false                   # اقلیم فضایی (ماه، مریخ): شب‌ها بیگانگان می‌آیند


static func is_night(world_time: float) -> bool:
	var h: float = fposmod(world_time, 86400.0) / 3600.0
	return h >= FWConst.WILD_NIGHT_START or h < FWConst.WILD_NIGHT_END


## players: [{name, pos: Vector2, dmg: int, armor: float (کاهش ۰..۱)}] فقط بازیکنانی که در معرض دشمن‌اند (بیرون، بی‌بازی).
## land: Callable(x, z) → bool. center: نقطهٔ امن. enabled: false یعنی جهان بدون دشمن (خلاقانه).
## chars (اختیاری): شخصیت‌های مستقل در معرض دشمن [{name, pos, armor, ai: true, dmg, range, cd}]؛ دشمن آن‌ها را هم هدف می‌گیرد
## (نزدیک‌ترین هدف)، ولی وجودشان زایش را نگه نمی‌دارد و پاداش پولی و غنیمت ندارند. شخصیتی که می‌جنگد (dmg > 0) می‌زند.
## خروجی: {"hurt": [{name, amount}], "kills": [{name, kind, money, drop}], "hurt_chars": [...], "char_kills": [{name, kind}], "changed": bool, "send": bool}
func step(dt: float, players: Array, night: bool, land: Callable, center: Vector2, enabled: bool, chars: Array = []) -> Dictionary:
	var out := {"hurt": [], "kills": [], "hurt_chars": [], "hurt_fam": [], "char_kills": [], "changed": false, "send": false}
	night = night or invasion   # هجوم بیگانگان مستقل از ساعت است
	if not enabled or players.is_empty():
		if not mobs.is_empty():
			mobs.clear()
			out["changed"] = true
			out["send"] = true
		return out
	# پایان شب یا دور شدن از همهٔ بازیکن‌ها: دشمن محو می‌شود.
	var i := mobs.size() - 1
	while i >= 0:
		var m: Dictionary = mobs[i]
		var near := false
		for pl in players:
			if (pl["pos"] as Vector2).distance_to(m["p"]) <= FWConst.WILD_DESPAWN_DIST:
				near = true
				break
		if not night or not near:
			mobs.remove_at(i)
			out["changed"] = true
		i -= 1
	# زایش
	_spawn_acc += dt
	if night and _spawn_acc >= (FWConst.INVASION_SPAWN_EVERY if invasion else FWConst.WILD_SPAWN_EVERY):
		_spawn_acc = 0.0
		if _try_spawn(players, land, center):
			out["changed"] = true
	# حرکت و حمله‌ی دشمن‌ها
	var dropped: Array = []   # بیگانه‌هایی که کشتی‌ها در این گام پایین می‌اندازند
	for m in mobs:
		var spec: Dictionary = FWConst.WILD_KINDS[str(m["kind"])]
		m["cd"] = maxf(float(m["cd"]) - dt, 0.0)
		var target := _nearest_player(players, m["p"]) if chars.is_empty() else _nearest_target(players, chars, m["p"])
		if target.is_empty():
			continue
		var tp: Vector2 = target["pos"]
		var d: float = (m["p"] as Vector2).distance_to(tp)
		if d > FWConst.WILD_AGGRO:
			continue
		if str(m["kind"]) == "ufo":   # کشتی بالای سر بازیکن بیگانه پایین می‌اندازد
			m["drop_t"] = float(m.get("drop_t", FWConst.UFO_DROP_EVERY)) - dt
			if float(m["drop_t"]) <= 0.0:
				m["drop_t"] = FWConst.UFO_DROP_EVERY
				dropped.append(m["p"])
		if d > float(spec["reach"]) * 0.8:
			var np: Vector2 = (m["p"] as Vector2).move_toward(tp, float(spec["speed"]) * dt)
			if land.call(np.x, np.y) and np.distance_to(center) > FWConst.WILD_SAFE_RADIUS * 0.5:
				m["p"] = np
		elif float(m["cd"]) <= 0.0:
			m["cd"] = float(spec["cd"])
			var amount: float = float(spec["dmg"]) * (1.0 - float(target["armor"]))
			if bool(target.get("ai", false)):
				out["hurt_chars"].append({"name": str(target["name"]), "amount": amount})
			elif bool(target.get("fam", false)):
				out["hurt_fam"].append({"name": str(target["name"]), "amount": amount})   # خانوادهٔ بازیکن (family_guard.gd)
			else:
				out["hurt"].append({"name": str(target["name"]), "amount": amount})
	for dp in dropped:
		if mobs.size() < FWConst.INVASION_GLOBAL_MAX + FWConst.UFO_MAX:
			mobs.append({"id": _next_id, "kind": "alien", "p": dp, "hp": int(FWConst.WILD_KINDS["alien"]["hp"]), "cd": 1.0})
			_next_id += 1
			out["changed"] = true
			out["send"] = true
	# ضربهٔ بازیکن‌ها و شخصیت‌های مدافع
	var strikers: Array = players
	if not chars.is_empty():
		strikers = players.duplicate()
		for c in chars:
			if int(c.get("dmg", 0)) > 0:
				strikers.append(c)
	for pl in strikers:
		var pname: String = str(pl["name"])
		_atk_cd[pname] = maxf(float(_atk_cd.get(pname, 0.0)) - dt, 0.0)
		if float(_atk_cd[pname]) > 0.0:
			continue
		var idx := -1
		var best: float = float(pl.get("range", FWConst.PLAYER_ATTACK_RANGE))
		for j in mobs.size():
			if bool(FWConst.WILD_KINDS[str(mobs[j]["kind"])].get("air", false)):
				continue   # کشتی در آسمان است؛ فقط موشک
			var dd: float = (mobs[j]["p"] as Vector2).distance_to(pl["pos"])
			if dd < best:
				best = dd
				idx = j
		if idx < 0:
			continue
		_atk_cd[pname] = float(pl.get("cd", FWConst.PLAYER_ATTACK_CD))
		var tm: Dictionary = mobs[idx]
		tm["hp"] = int(tm["hp"]) - int(pl["dmg"])
		var away: Vector2 = (tm["p"] as Vector2) - (pl["pos"] as Vector2)
		if away.length() > 0.01:
			var kp: Vector2 = (tm["p"] as Vector2) + away.normalized() * 0.7
			if land.call(kp.x, kp.y):
				tm["p"] = kp
		out["changed"] = true
		if int(tm["hp"]) <= 0 and bool(pl.get("ai", false)):
			out["char_kills"].append({"name": pname, "kind": str(tm["kind"])})   # شخصیت: بدون پول و غنیمت
			mobs.remove_at(idx)
		elif int(tm["hp"]) <= 0:
			var spec2: Dictionary = FWConst.WILD_KINDS[str(tm["kind"])]
			var drop := ""
			if str(spec2["drop"]) != "" and rng.randf() < float(spec2["drop_chance"]):
				drop = str(spec2["drop"])
			out["kills"].append({"name": pname, "kind": str(tm["kind"]), "money": int(spec2["money"]), "drop": drop})
			mobs.remove_at(idx)
	_send_acc += dt
	if _send_acc >= FWConst.WILD_SEND_EVERY and not mobs.is_empty():
		_send_acc = 0.0
		out["send"] = true
	if out["changed"] and mobs.is_empty():
		out["send"] = true
	return out


func _nearest_target(players: Array, chars: Array, p: Vector2) -> Dictionary:
	var a := _nearest_player(players, p)
	var b := _nearest_player(chars, p)
	if a.is_empty():
		return b
	if b.is_empty():
		return a
	return b if (b["pos"] as Vector2).distance_to(p) < (a["pos"] as Vector2).distance_to(p) else a


func _nearest_player(players: Array, p: Vector2) -> Dictionary:
	var best := INF
	var res := {}
	for pl in players:
		var d: float = (pl["pos"] as Vector2).distance_to(p)
		if d < best:
			best = d
			res = pl
	return res


func _try_spawn(players: Array, land: Callable, center: Vector2) -> bool:
	if mobs.size() >= (FWConst.INVASION_GLOBAL_MAX if invasion else FWConst.WILD_GLOBAL_MAX):
		return false
	var pl: Dictionary = players[rng.randi() % players.size()]
	var around := 0
	for m in mobs:
		if (m["p"] as Vector2).distance_to(pl["pos"]) <= FWConst.WILD_DESPAWN_DIST:
			around += 1
	if around >= (FWConst.INVASION_PER_PLAYER if invasion else FWConst.WILD_PER_PLAYER):
		return false
	var ang: float = rng.randf() * TAU
	var dist: float = rng.randf_range(FWConst.WILD_SPAWN_MIN, FWConst.WILD_SPAWN_MAX)
	var sp: Vector2 = (pl["pos"] as Vector2) + Vector2.from_angle(ang) * dist
	if sp.distance_to(center) < FWConst.WILD_SAFE_RADIUS or not land.call(sp.x, sp.y):
		return false
	var kind := _pick_kind()
	if kind == "ufo" and count_kind("ufo") >= FWConst.UFO_MAX:
		kind = "alien"
	var spec: Dictionary = FWConst.WILD_KINDS[kind]
	mobs.append({"id": _next_id, "kind": kind, "p": sp, "hp": int(spec["hp"]), "cd": 1.0})
	_next_id += 1
	return true


## نوع دشمن زایش: هجوم = فقط بیگانه (گاهی غول)؛ اقلیم فضایی = بیگانه یا غول (گرگ نیست)؛ جاهای دیگر گرگ و غول.
func _pick_kind() -> String:
	if invasion:
		var r: float = rng.randf()
		if r < FWConst.UFO_CHANCE:
			return "ufo"
		return "alien" if r < 0.85 else "ghoul"
	if space:
		return "alien" if rng.randf() < FWConst.SPACE_NIGHT_ALIEN_CHANCE else "ghoul"
	return "ghoul" if rng.randf() < 0.35 else "wolf"


func count_kind(kind: String) -> int:
	var n := 0
	for m in mobs:
		if str(m["kind"]) == kind:
			n += 1
	return n


## موشک (پروتکل ۶۴): نزدیک‌ترین کشتی در برد را می‌زند. {hit: bool, killed: bool, hp: int, money, drop}.
func missile(pos: Vector2, max_range: float, dmg: int) -> Dictionary:
	var best := -1
	var bd := INF
	for i in mobs.size():
		if str(mobs[i]["kind"]) != "ufo":
			continue
		var d: float = (mobs[i]["p"] as Vector2).distance_to(pos)
		if d <= max_range and d < bd:
			bd = d
			best = i
	if best < 0:
		return {"hit": false}
	var m: Dictionary = mobs[best]
	m["hp"] = int(m["hp"]) - dmg
	if int(m["hp"]) > 0:
		return {"hit": true, "killed": false, "hp": int(m["hp"])}
	var spec: Dictionary = FWConst.WILD_KINDS["ufo"]
	mobs.remove_at(best)
	return {"hit": true, "killed": true, "hp": 0, "money": int(spec["money"]), "drop": str(spec["drop"])}


## قالب فشرده برای کلاینت: [[id, نوع، x، z، hp]]
func public() -> Array:
	var out: Array = []
	for m in mobs:
		var p: Vector2 = m["p"]
		out.append([int(m["id"]), str(m["kind"]), snappedf(p.x, 0.05), snappedf(p.y, 0.05), int(m["hp"])])
	return out
