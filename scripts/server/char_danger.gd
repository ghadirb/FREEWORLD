extends RefCounted
## واکنش شخصیت‌های مستقل به دشمن شبانه (دنبالهٔ پروتکل ۴۷ و ۵۴؛ بدون پیام شبکهٔ تازه). فقط روی سرور.
## دشمن شبانه (wild.gd) حالا شخصیت‌ها را هم هدف می‌گیرد، مگر شخصیتی که «پناه گرفته» باشد.
## شخصیت خطر را می‌بیند و بر پایهٔ ویژگی‌هایش تصمیم می‌گیرد: بجنگد (شجاع و پرخاشگر، یا با متحد نزدیک)،
## یا به نزدیک‌ترین پناهگاه (خانهٔ خودش یا میدان امن شهر) بگریزد. برنامهٔ جاری کنار می‌رود و پس از آرام شدن
## شخصیت دوباره فکر می‌کند. هیچ شخصیتی نمی‌میرد: با تمام‌شدن جان، زخمی به پناهگاه برمی‌گردد.
##
## ساختار (`ai["danger"]`):
##   "hp":    جان شبانه ۰ تا ۱۰۰ (آرام‌آرام بازمی‌گردد؛ در پناهگاه سریع‌تر)
##   "mode":  "" | "fight" | "flee" | "shelter"   (ذخیره نمی‌شود؛ پس از بارگذاری دوباره تصمیم گرفته می‌شود)
##   "alert": ثانیه‌های باقی‌ماندهٔ هشدار متحد (دیدِ بزرگ‌تر)
##   "calm":  ثانیه‌های بدون تهدید
##   "st":    {fled, fought, sheltered, hurt, knocked, helped, kills}
## تصمیم‌ها قطعی‌اند (بدون عدد تصادفی) و قابل توضیح: امتیاز نبرد از ویژگی‌ها، جان و متحدها.

const FWConst = preload("res://scripts/core/const.gd")
const Memory = preload("res://scripts/server/char_memory.gd")
const Personality = preload("res://scripts/server/char_personality.gd")
const War = preload("res://scripts/server/char_war.gd")
const Fortify = preload("res://scripts/server/char_fortify.gd")
const Wild = preload("res://scripts/server/wild.gd")

const SENSE := 22.0               # دیدن دشمن در این فاصله
const ALERT_SENSE := 45.0         # فاصلهٔ دید پس از هشدار متحد
const ALERT_SECONDS := 15.0
const ALERT_RANGE := 40.0         # متحدهای این‌قدر نزدیک خبردار می‌شوند
const HP_MAX := 100.0
const HP_REGEN := 1.0             # در ثانیه، بیرون
const HP_REGEN_SHELTER := 5.0     # در ثانیه، در پناهگاه
const KNOCK_HP := 40.0            # پس از زخمی شدن با این جان برمی‌گردد
const FIGHT_MIN_HP := 45.0
const FLEE_BELOW := 30.0          # در نبرد زیر این جان می‌گریزد
const FIGHT_THRESHOLD := 0.4
const ALLY_FIGHT_BONUS := 0.1
const ALLY_FIGHT_MAX := 2
const HOME_REACH := 4.0
const PLAZA_REACH := 16.0
const CALM_SECONDS := 8.0
const HIT_MEMORY_EVERY := 40.0    # حداکثر یک بار یادگیری از «ضربه خوردن» در هر این‌قدر ثانیه
const ENGAGE_RANGE := 2.2
const LOG_MAX := 12
const ST_KEYS := ["fled", "fought", "sheltered", "hurt", "knocked", "helped", "kills"]


static func fresh() -> Dictionary:
	var st := {}
	for k in ST_KEYS:
		st[k] = 0
	return {"hp": HP_MAX, "mode": "", "alert": 0.0, "calm": 0.0, "learn_t": 0.0, "st": st}


## بازیابی ایمن از ذخیره؛ حالت گذرا ذخیره نمی‌شود.
static func load_danger(raw: Variant) -> Dictionary:
	var d := fresh()
	if raw is Dictionary:
		d["hp"] = clampf(float(raw.get("hp", HP_MAX)), 0.0, HP_MAX)
		var rs: Variant = raw.get("st", {})
		if rs is Dictionary:
			for k in ST_KEYS:
				d["st"][k] = clampi(int(rs.get(k, 0)), 0, 1000000)
	return d


static func _d(npc: Dictionary) -> Dictionary:
	if not (npc["ai"] as Dictionary).has("danger"):
		npc["ai"]["danger"] = fresh()
	return npc["ai"]["danger"]


static func _pos(npc: Dictionary) -> Vector2:
	return Vector2(float(npc["x"]), float(npc["z"]))


static func mode_of(npc: Dictionary) -> String:
	if not (npc.get("ai", null) is Dictionary) or not (npc["ai"] as Dictionary).has("danger"):
		return ""
	return str(npc["ai"]["danger"].get("mode", ""))


static func hp_of(npc: Dictionary) -> float:
	return float(_d(npc)["hp"])


static func is_sheltered(npc: Dictionary) -> bool:
	return mode_of(npc) == "shelter"


## نزدیک‌ترین پناهگاه: {"p": Vector2, "reach": float, "home": bool}. خانه فقط اگر واقعاً ساخته شده باشد.
static func shelter_of(cs, npc: Dictionary) -> Dictionary:
	var sp: Vector3 = cs.spawn_position()
	var plaza := Vector2(sp.x, sp.z)
	var best := {"p": plaza, "reach": PLAZA_REACH, "home": false}
	var home: Vector2 = War.home_of(cs, npc)
	var has_house: bool = not Fortify.house_of(cs, str(npc["acct"])).is_empty()
	if has_house and _pos(npc).distance_to(home) <= _pos(npc).distance_to(plaza) + 25.0:
		best = {"p": home, "reach": HOME_REACH, "home": true}
	return best


## نزدیک‌ترین دشمن شبانه در فاصلهٔ داده‌شده؛ خالی اگر نبود.
static func nearest_mob(cs, p: Vector2, within: float) -> Dictionary:
	var best := {}
	var bd := within
	for m in cs.wild.mobs:
		var d: float = (m["p"] as Vector2).distance_to(p)
		if d <= bd:
			bd = d
			best = m
	return best


## امتیاز نبرد؛ قطعی. بالاتر از FIGHT_THRESHOLD و با جان کافی ← می‌جنگد.
static func fight_score(cs, npc: Dictionary) -> float:
	var t: Dictionary = npc["ai"]["traits"]
	var allies := 0
	for k in npc["ai"]["allies"]:
		var a: Dictionary = _find_acct(cs, str(k))
		if not a.is_empty() and _pos(a).distance_to(_pos(npc)) <= ALERT_RANGE:
			allies += 1
	var s: float = 0.5 * float(t["bravery"]) + 0.35 * float(t["aggression"]) - 0.4 * float(t["caution"])
	s += ALLY_FIGHT_BONUS * float(mini(allies, ALLY_FIGHT_MAX))
	return s


static func _find_acct(cs, acct: String) -> Dictionary:
	for n in cs.npcs:
		if n.get("ai", null) is Dictionary and str(n.get("acct", "")) == acct:
			return n
	return {}


static func _log(ai: Dictionary, what: String) -> void:
	(ai["log"] as Array).push_front(what)
	while (ai["log"] as Array).size() > LOG_MAX:
		(ai["log"] as Array).pop_back()


## فهرست شخصیت‌های در معرض دشمن برای wild.step؛ پناه‌گرفته‌ها نیستند.
## هر ورودی: {name (حساب)، pos، armor، ai: true، dmg/range/cd (فقط اگر می‌جنگد)}.
static func exposed(cs) -> Array:
	var out: Array = []
	if cs.wild.mobs.is_empty() and not Wild.is_night(cs.world_time):
		return out
	for npc in cs.npcs:
		if not (npc.get("ai", null) is Dictionary) or not bool(cs.ai_settings["on"]) or not cs.accounts.has(str(npc.get("acct", ""))):
			continue
		if is_sheltered(npc):
			continue
		var e := {"name": str(npc["acct"]), "pos": _pos(npc), "armor": 1.0 - War.damage_taken_factor(cs, npc), "ai": true, "dmg": 0}
		if mode_of(npc) == "fight":
			var g: Dictionary = cs.gear_of(cs.accounts[str(npc["acct"])])
			e["dmg"] = int(FWConst.GEAR_WEAPON_DAMAGE[int(g["weapon"])])
			e["range"] = float(FWConst.GEAR_WEAPON_RANGE[int(g["weapon"])])
			e["cd"] = float(FWConst.GEAR_WEAPON_CD[int(g["weapon"])])
		out.append(e)
	return out


## ضربه‌های دشمن به شخصیت‌ها و کشته‌شدن دشمن‌ها توسط شخصیت‌ها را اعمال می‌کند (خروجی wild.step).
static func apply(cs, hurt: Array, kills: Array) -> void:
	for h in hurt:
		var npc: Dictionary = _find_acct(cs, str(h["name"]))
		if npc.is_empty():
			continue
		var d: Dictionary = _d(npc)
		d["hp"] = maxf(float(d["hp"]) - float(h["amount"]), 0.0)
		d["st"]["hurt"] = int(d["st"]["hurt"]) + 1
		if float(d["learn_t"]) <= 0.0:
			d["learn_t"] = HIT_MEMORY_EVERY
			Memory.learn(npc["ai"], false, Personality.base_of(npc["ai"], int(npc["id"])))   # ضربه خوردن محتاط‌ترش می‌کند (محدود)
		if float(d["hp"]) <= 0.0:
			_knock_out(cs, npc)
	for k in kills:
		var kn: Dictionary = _find_acct(cs, str(k["name"]))
		if kn.is_empty():
			continue
		var kd: Dictionary = _d(kn)
		kd["st"]["kills"] = int(kd["st"]["kills"]) + 1
		_log(kn["ai"], "night_kill:%s" % str(k["kind"]))
		Memory.learn(kn["ai"], true, Personality.base_of(kn["ai"], int(kn["id"])))


## جان تمام شد: شخصیت نمی‌میرد؛ زخمی می‌شود و به پناهگاه می‌رود.
static func _knock_out(cs, npc: Dictionary) -> void:
	var d: Dictionary = _d(npc)
	d["hp"] = KNOCK_HP
	d["st"]["knocked"] = int(d["st"]["knocked"]) + 1
	_enter_flee(cs, npc, false)
	_log(npc["ai"], "knocked")
	cs.ai_events.append({"kind": "night_knocked", "a": str(npc["name"]), "b": ""})


static func _enter_flee(cs, npc: Dictionary, announce: bool) -> void:
	var d: Dictionary = _d(npc)
	if str(d["mode"]) != "flee":
		d["st"]["fled"] = int(d["st"]["fled"]) + 1
		npc["ai"]["plan"] = []
		npc["ai"]["active"] = {}
		npc["ai"]["w"] = 0.0
		_log(npc["ai"], "flee")
		if announce:
			cs.ai_events.append({"kind": "night_flee", "a": str(npc["name"]), "b": ""})
	d["mode"] = "flee"


static func _enter_fight(cs, npc: Dictionary) -> void:
	var d: Dictionary = _d(npc)
	if str(d["mode"]) != "fight":
		d["st"]["fought"] = int(d["st"]["fought"]) + 1
		npc["ai"]["plan"] = []
		npc["ai"]["active"] = {}
		npc["ai"]["w"] = 0.0
		_log(npc["ai"], "fight")
		cs.ai_events.append({"kind": "night_fight", "a": str(npc["name"]), "b": ""})
	d["mode"] = "fight"


## متحدهای نزدیک را خبر می‌کند: دید بزرگ‌تر می‌گیرند و ممکن است کمک کنند.
static func call_allies(cs, npc: Dictionary) -> void:
	for k in npc["ai"]["allies"]:
		var a: Dictionary = _find_acct(cs, str(k))
		if a.is_empty() or _pos(a).distance_to(_pos(npc)) > ALERT_RANGE:
			continue
		var ad: Dictionary = _d(a)
		if float(ad["alert"]) <= 0.0:
			_d(npc)["st"]["helped"] = int(_d(npc)["st"]["helped"]) + 1
		ad["alert"] = ALERT_SECONDS


## یک گام واکنش به خطر برای یک شخصیت. true = شخصیت درگیر خطر است و گام عادی (برنامه) نباید اجرا شود.
## move: Callable(cs, npc, target, reach, dt, advance) → bool (رسید؟)؛ advance: مسیریابی NPC.
static func react(cs, npc: Dictionary, dt: float, advance: Callable, move: Callable) -> bool:
	var d: Dictionary = _d(npc)
	d["alert"] = maxf(float(d["alert"]) - dt, 0.0)
	d["learn_t"] = maxf(float(d["learn_t"]) - dt, 0.0)
	var mode: String = str(d["mode"])
	var sense: float = ALERT_SENSE if float(d["alert"]) > 0.0 else SENSE
	var mob: Dictionary = nearest_mob(cs, _pos(npc), sense)
	if mob.is_empty():
		if mode == "":
			d["hp"] = minf(float(d["hp"]) + HP_REGEN * dt, HP_MAX)
			return false
		# خطر دور شد: در پناهگاه یا همان‌جا چند ثانیه صبر می‌کند، بعد به زندگی برمی‌گردد.
		d["calm"] = float(d["calm"]) + dt
		var sh: Dictionary = shelter_of(cs, npc)
		var in_shelter: bool = _pos(npc).distance_to(sh["p"]) <= float(sh["reach"])
		if mode == "flee" and in_shelter:
			mode = "shelter"   # رسید به پناهگاه (حتی اگر دشمن در این فاصله از بین رفته باشد)
			d["mode"] = "shelter"
			d["st"]["sheltered"] = int(d["st"]["sheltered"]) + 1
			_log(npc["ai"], "shelter")
		d["hp"] = minf(float(d["hp"]) + (HP_REGEN_SHELTER if in_shelter else HP_REGEN) * dt, HP_MAX)
		if mode == "flee" and not in_shelter and float(d["calm"]) < CALM_SECONDS:
			move.call(cs, npc, sh["p"], sh["reach"], dt, advance)
			return true
		if float(d["calm"]) >= CALM_SECONDS and float(d["hp"]) >= FLEE_BELOW + 20.0:
			d["mode"] = ""
			d["calm"] = 0.0
			npc["state"] = "idle"
			return false
		npc["state"] = "idle"
		return true
	d["calm"] = 0.0
	# ---- تصمیم ----
	var hp: float = float(d["hp"])
	if mode == "":
		var wants_fight: bool = fight_score(cs, npc) >= FIGHT_THRESHOLD and hp >= FIGHT_MIN_HP
		call_allies(cs, npc)
		if wants_fight:
			_enter_fight(cs, npc)
		else:
			_enter_flee(cs, npc, true)
		mode = str(d["mode"])
	elif mode == "fight" and hp < FLEE_BELOW:
		_enter_flee(cs, npc, false)
		mode = "flee"
	elif mode == "shelter":
		# دشمن هنوز نزدیک است ولی شخصیت امن است؛ همان‌جا می‌ماند و استراحت می‌کند.
		d["hp"] = minf(hp + HP_REGEN_SHELTER * dt, HP_MAX)
		npc["state"] = "idle"
		return true
	# ---- اجرا ----
	if mode == "fight":
		var mp: Vector2 = mob["p"]
		if _pos(npc).distance_to(mp) > ENGAGE_RANGE:
			move.call(cs, npc, mp, ENGAGE_RANGE, dt, advance)
		else:
			npc["state"] = "work"
		return true
	var sh2: Dictionary = shelter_of(cs, npc)
	if _pos(npc).distance_to(sh2["p"]) <= float(sh2["reach"]):
		d["mode"] = "shelter"
		d["st"]["sheltered"] = int(d["st"]["sheltered"]) + 1
		_log(npc["ai"], "shelter")
		npc["state"] = "idle"
		return true
	move.call(cs, npc, sh2["p"], sh2["reach"], dt, advance)
	return true
