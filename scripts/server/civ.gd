extends RefCounted
## تمدن‌سازی (پروتکل ۴۵، حس WorldBox): کشورها، مرزها، رشد جمعیت، جنگ و صلح و اتحاد، قحطی و طاعون.
## همهٔ منطق قطعی و سمت سرور است؛ مدیر فقط «فرمان» می‌دهد و شبیه‌سازی خودش جلو می‌رود.
## این کلاس به بقیهٔ سرور وابسته نیست؛ چیزهای بیرونی (خشکی، مزرعه) با Callable داده می‌شود تا تست‌پذیر بماند.

const MAX_KINGDOMS := 6
const MAX_SETTLEMENTS := 8
const NAME_COUNT := 12
const COLOR_COUNT := 6
const STEP_SECONDS := 5.0           # هر گام شبیه‌سازی (ضرب در سرعت زمان جهان)
const MAX_STEPS_PER_TICK := 6
const START_POP := 12
const POP_PER_SETTLEMENT := 30
const POP_PER_FARM := 12
const MAX_FARM_BONUS := 20          # سقف شمار مزرعه‌هایی که به ظرفیت کمک می‌کنند
const EXPAND_POP := 25              # جمعیت لازم برای هر سکونتگاه برای ساخت سکونتگاه تازه
const SETTLE_RADIUS := 22.0         # شعاع مرز هر سکونتگاه (متر)
const MIN_CAPITAL_GAP := 80.0       # کمترین فاصلهٔ پایتخت تازه تا سکونتگاه‌های دیگر
const SETTLE_SELF_GAP := 15.0
const SETTLE_OTHER_GAP := 40.0
const NEIGHBOR_CELLS := 2           # دو کشور وقتی هم‌مرزند که سلول‌های قلمروشان حداکثر این‌قدر فاصله داشته باشد
const WAR_RANGE := 120.0            # جنگ فقط وقتی جریان دارد که مرزها این‌قدر به هم نزدیک باشند
const WAR_LOSS := 0.05              # بخشی از جمعیت دشمن که هر گام کشته می‌شود
const COLLAPSE_POP := 3
## ارتش جدا از جمعیت (پروتکل ۶۶): با شروع جنگ بخشی از مردم سرباز می‌شوند و با پایان جنگ برمی‌گردند.
## تلفات جنگ اول از ارتش کم می‌شود؛ فقط وقتی ارتش ضربه را نگیرد مردم عادی آسیب می‌بینند.
const ARMY_WAR_SHARE := 0.35        # سهم سربازان از جمعیت کشورِ درگیر جنگ
const ARMY_RECRUIT := 0.15          # بخشی از جمعیت که هر گام سرباز می‌شود
const ARMY_DEMOBILIZE := 0.25       # بخشی از ارتش که هر گام در صلح به شهر برمی‌گردد
const ARMY_STRIKE := 0.12           # بخشی از ارتش که هر گام به ارتش دشمن تلفات می‌دهد
const EVENT_SECONDS := 40.0         # طول قحطی و طاعون
const PLAGUE_LOSS := 0.12
const FAMINE_LOSS := 0.06
const GROWTH := 0.08
const STARVE_LOSS := 0.10
const LOG_MAX := 20
const PICK_RANGE := SETTLE_RADIUS + 6.0   # فاصلهٔ انتخاب کشور با لمس زمین
var _land_cb: Callable = Callable()   # آخرین نقشهٔ خشکی گام شبیه‌سازی (برای تشخیص هم‌مرزی)
const CELL := 6.0                   # اندازهٔ هر سلول مرزی (متر)
const MAX_BORDER_CELLS := 1200      # سقف خانه‌های مرزی در هر کشور در پیام شبکه

const PEACE := 0
const WAR := 1
const ALLY := 2

var items: Dictionary = {}      # id -> {id, n, c, pop, cap, s: [[x, z], ...], plague, famine, starving}
var rel: Dictionary = {}        # "کوچک,بزرگ" -> WAR | ALLY (نبودن کلید = صلح)
var history: Array = []         # [روز، کد، الف، ب] — جدیدترین آخر
var next_id: int = 1
var _acc: float = 0.0
var _terr_sig: String = ""      # امضای سکونتگاه‌ها؛ قلمرو فقط وقتی دوباره حساب می‌شود که عوض شود
var _terr: Dictionary = {}      # Vector2i(سلول) -> شناسهٔ کشور مالک


static func pair_key(a: int, b: int) -> String:
	return "%d,%d" % [mini(a, b), maxi(a, b)]


func relation(a: int, b: int) -> int:
	return int(rel.get(pair_key(a, b), PEACE))


## عدد قطعی در [0,1) از سه عدد صحیح (بدون تصادفی).
static func _h(a: int, b: int, c: int) -> float:
	var v: int = absi((a * 73856093) ^ (b * 19349663) ^ (c * 83492791))
	return float(v % 1000) / 1000.0


## رویداد با «شمارهٔ نام» کشورها ثبت می‌شود (نه شناسه) تا بعد از حذف کشور هم نامش در تاریخچه بماند.
func _nm(id: int) -> int:
	return int(items[id]["n"]) if items.has(id) else 0


func _note(day: int, code: String, a: int, b: int = 0) -> void:
	history.append([day, code, _nm(a), _nm(b)])
	if history.size() > LOG_MAX:
		history = history.slice(history.size() - LOG_MAX)


func _land_ok(land: Callable, x: float, z: float) -> bool:
	return bool(land.call(x, z))


## کمترین فاصلهٔ x,z تا سکونتگاه‌های همهٔ کشورها به‌جز except_id.
func _nearest_other(x: float, z: float, except_id: int) -> float:
	var best := 1.0e9
	for id in items:
		if int(id) == except_id:
			continue
		for s in items[id]["s"]:
			best = minf(best, Vector2(float(s[0]), float(s[1])).distance_to(Vector2(x, z)))
	return best


func found(x: float, z: float, land: Callable, day: int) -> Dictionary:
	if not (is_finite(x) and is_finite(z)):
		return {"ok": false, "error": "bad_request"}
	if items.size() >= MAX_KINGDOMS:
		return {"ok": false, "error": "civ_full"}
	if not _land_ok(land, x, z):
		return {"ok": false, "error": "bad_place"}
	if _nearest_other(x, z, 0) < MIN_CAPITAL_GAP:
		return {"ok": false, "error": "civ_too_close"}
	var used := {}
	for id in items:
		used[int(items[id]["n"])] = true
	var nm := next_id % NAME_COUNT
	for i in range(NAME_COUNT):
		if not used.has(i):
			nm = i
			break
	var id := next_id
	next_id += 1
	items[id] = {"id": id, "n": nm, "c": id % COLOR_COUNT, "pop": START_POP, "cap": POP_PER_SETTLEMENT, "army": 0,
		"s": [[snappedf(x, 0.1), snappedf(z, 0.1)]], "plague": 0.0, "famine": 0.0, "starving": false}
	_note(day, "founded", id)
	return {"ok": true, "id": id}


## ---------------- قلمرو سلولی ----------------
## هر سلول ۶×۶ متر با مرکزش در شعاع یک سکونتگاه و روی خشکی است؛ اگر چند کشور ادعا کنند، سکونتگاه نزدیک‌تر می‌برد
## (مساوی ← شناسهٔ کوچک‌تر). پس مرز دو کشور هم‌پوشانی ندارد، کنار دریا بریده می‌شود و قطعی است.

static func cell_of(x: float, z: float) -> Vector2i:
	return Vector2i(floori(x / CELL), floori(z / CELL))


static func cell_center(c: Vector2i) -> Vector2:
	return Vector2((float(c.x) + 0.5) * CELL, (float(c.y) + 0.5) * CELL)


func _signature() -> String:
	var ids: Array = items.keys()
	ids.sort()
	var sig := ""
	for id in ids:
		sig += "%d:" % int(id)
		for s in items[id]["s"]:
			sig += "%.1f,%.1f;" % [float(s[0]), float(s[1])]
		sig += "|"
	return sig


## قلمرو همهٔ کشورها: {سلول: مالک}. بدون land معتبر خالی برمی‌گرداند. نتیجه تا تغییر سکونتگاه‌ها نگه داشته می‌شود.
func territory(land: Callable) -> Dictionary:
	if not land.is_valid():
		return {}
	var sig := _signature()
	if sig == _terr_sig:
		return _terr
	var best_d: Dictionary = {}
	var owner: Dictionary = {}
	var ids: Array = items.keys()
	ids.sort()
	for id in ids:
		for s in items[id]["s"]:
			var sp := Vector2(float(s[0]), float(s[1]))
			var c0 := cell_of(sp.x - SETTLE_RADIUS, sp.y - SETTLE_RADIUS)
			var c1 := cell_of(sp.x + SETTLE_RADIUS, sp.y + SETTLE_RADIUS)
			for cx in range(c0.x, c1.x + 1):
				for cz in range(c0.y, c1.y + 1):
					var key := Vector2i(cx, cz)
					var d: float = cell_center(key).distance_to(sp)
					if d > SETTLE_RADIUS:
						continue
					if not best_d.has(key) or d < float(best_d[key]) - 0.001:
						best_d[key] = d
						owner[key] = int(id)
	for key in owner.keys():
		var ctr: Vector2 = cell_center(key)
		if not _land_ok(land, ctr.x, ctr.y):
			owner.erase(key)
	_terr = owner
	_terr_sig = sig
	return _terr


## خانه‌های مرزی یک کشور: سلولی که دست‌کم یکی از چهار همسایه‌اش مال این کشور نیست.
static func border_of(terr: Dictionary, id: int) -> Array:
	var out: Array = []
	for key in terr:
		if int(terr[key]) != id:
			continue
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if int(terr.get(key + n, 0)) != id:
				out.append(key)
				break
	return out


func area_of(id: int, land: Callable) -> int:
	var n := 0
	var t: Dictionary = territory(land)
	for key in t:
		if int(t[key]) == id:
			n += 1
	return n


## دو کشور مرز مشترک دارند (سلول‌هایشان کنار هم است).
func share_border(a: int, b: int, land: Callable) -> bool:
	var t: Dictionary = territory(land)
	for key in t:
		if int(t[key]) != a:
			continue
		for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if int(t.get(key + n, 0)) == b:
				return true
	return false


## هم‌مرزی واقعی: سلول‌های قلمرو دو کشور به هم چسبیده یا حداکثر NEIGHBOR_CELLS سلول فاصله دارند.
## بدون نقشهٔ خشکی (آزمون‌ها) فقط فاصلهٔ سکونتگاه‌ها سنجیده می‌شود.
func are_neighbors(a: int, b: int, land: Callable = Callable()) -> bool:
	if a == b or not items.has(a) or not items.has(b):
		return false
	var lc: Callable = land if land.is_valid() else _land_cb
	if not lc.is_valid():
		return min_distance(a, b) <= 2.0 * SETTLE_RADIUS + float(NEIGHBOR_CELLS) * CELL
	var t: Dictionary = territory(lc)
	for key in t:
		if int(t[key]) != a:
			continue
		for dx in range(-NEIGHBOR_CELLS, NEIGHBOR_CELLS + 1):
			for dz in range(-NEIGHBOR_CELLS, NEIGHBOR_CELLS + 1):
				if int(t.get(key + Vector2i(dx, dz), 0)) == b:
					return true
	return false


## جنگ فقط بین کشورهای هم‌مرز جریان دارد (پروتکل ۶۹).
func can_fight(a: int, b: int) -> bool:
	return are_neighbors(a, b)


## کشوری که مرزش روی نقطهٔ لمس‌شده است: اگر land بدهید اول مالک سلول؛ وگرنه (یا بیرون از قلمرو) نزدیک‌ترین سکونتگاه.
func kingdom_at(x: float, z: float, land: Callable = Callable()) -> int:
	if land.is_valid():
		var o := int(territory(land).get(cell_of(x, z), 0))
		if o > 0:
			return o
	var best := 0
	var best_d := PICK_RANGE
	for id in items:
		for s in items[id]["s"]:
			var d := Vector2(float(s[0]), float(s[1])).distance_to(Vector2(x, z))
			if d <= best_d:
				best_d = d
				best = int(id)
	return best


func set_relation(a: int, b: int, r: int, day: int, land: Callable = Callable()) -> String:
	if a == b or not items.has(a) or not items.has(b):
		return "civ_no_target"
	if r != PEACE and r != WAR and r != ALLY:
		return "bad_request"
	var cur := relation(a, b)
	if cur == r:
		return "civ_same"
	# جنگ و اتحاد مستقیم به هم تبدیل نمی‌شوند؛ ابتدا صلح.
	if cur != PEACE and r != PEACE:
		return "civ_need_peace"
	if r == PEACE:
		rel.erase(pair_key(a, b))
		_note(day, "peace", a, b)
		return ""
	if r == WAR and land.is_valid() and not are_neighbors(a, b, land):
		return "civ_not_neighbors"   # فقط هم‌مرزها می‌توانند به هم اعلان جنگ بدهند
	rel[pair_key(a, b)] = r
	if r == WAR:
		_note(day, "war", a, b)
		# متحدها وارد جنگ می‌شوند (مگر با دشمن هم متحد باشند).
		_allies_join(a, b, day)
		_allies_join(b, a, day)
	else:
		_note(day, "alliance", a, b)
	return ""


func _allies_join(side: int, enemy: int, day: int) -> void:
	for id in items.keys():
		var k := int(id)
		if k == side or k == enemy:
			continue
		if relation(k, side) == ALLY and relation(k, enemy) == PEACE:
			rel[pair_key(k, enemy)] = WAR
			_note(day, "ally_joined", k, enemy)


func trigger(id: int, kind: String, day: int) -> String:
	if not items.has(id):
		return "civ_no_target"
	if kind == "plague":
		items[id]["plague"] = EVENT_SECONDS
	elif kind == "famine":
		items[id]["famine"] = EVENT_SECONDS
	else:
		return "bad_request"
	_note(day, kind, id)
	return ""


func remove(id: int, day: int) -> bool:
	if not items.has(id):
		return false
	_note(day, "removed", id)
	items.erase(id)
	for key in rel.keys():
		var parts: PackedStringArray = str(key).split(",")
		if int(parts[0]) == id or int(parts[1]) == id:
			rel.erase(key)
	return true


## ظرفیت: هر سکونتگاه جا برای ۳۰ نفر دارد و هر مزرعه داخل مرز ۱۲ نفر دیگر را سیر می‌کند.
func capacity_of(k: Dictionary, farms: Callable) -> int:
	var f := 0
	for s in k["s"]:
		f += int(farms.call(float(s[0]), float(s[1]), SETTLE_RADIUS))
	return k["s"].size() * POP_PER_SETTLEMENT + mini(f, MAX_FARM_BONUS) * POP_PER_FARM


## با سرعت زمان جهان جلو می‌رود (سرعت صفر = توقف). برمی‌گرداند: آیا چیزی تغییر کرد.
func step(delta: float, time_speed: float, land: Callable, farms: Callable, day: int) -> bool:
	if items.is_empty() or time_speed <= 0.0:
		return false
	_acc += delta * time_speed
	var changed := false
	var n := 0
	while _acc >= STEP_SECONDS and n < MAX_STEPS_PER_TICK:
		_acc -= STEP_SECONDS
		n += 1
		step_once(land, farms, day)
		changed = true
	if _acc > STEP_SECONDS * MAX_STEPS_PER_TICK:
		_acc = 0.0
	return changed


func step_once(land: Callable, farms: Callable, day: int) -> void:
	_land_cb = land
	var ids: Array = items.keys()
	ids.sort()
	for id in ids:
		var k: Dictionary = items[id]
		var pop: int = int(k["pop"])
		var cap: int = capacity_of(k, farms)
		k["cap"] = cap
		if float(k["plague"]) > 0.0:
			pop -= maxi(1, int(pop * PLAGUE_LOSS))
			k["plague"] = maxf(0.0, float(k["plague"]) - STEP_SECONDS)
		if float(k["famine"]) > 0.0:
			pop -= maxi(1, int(pop * FAMINE_LOSS))
			k["famine"] = maxf(0.0, float(k["famine"]) - STEP_SECONDS)
		elif pop < cap:
			pop = mini(cap, pop + maxi(1, int(pop * GROWTH)))
		elif pop > int(cap * 1.2):
			pop -= maxi(1, int(pop * STARVE_LOSS))
		pop = maxi(pop, 0)
		var starving: bool = pop > cap and cap > 0
		if starving and not bool(k["starving"]):
			_note(day, "starving", int(id))
		k["starving"] = starving
		k["pop"] = pop
		_muster(k)
		_expand(k, land, day)
	_wars(day)
	_collapse(day)


## کشور در جنگ است (با هر کشوری، حتی دور)؟
func at_war(id: int) -> bool:
	for key in rel:
		if int(rel[key]) != WAR:
			continue
		var parts: PackedStringArray = str(key).split(",")
		if int(parts[0]) == id or int(parts[1]) == id:
			return true
	return false


## سرباززدن در جنگ و برگشتن سربازها به شهر در صلح؛ جمعیت کم‌تر از COLLAPSE_POP×۳ سرباز نمی‌دهد.
func _muster(k: Dictionary) -> void:
	var pop: int = int(k["pop"])
	var army: int = int(k.get("army", 0))
	if at_war(int(k["id"])):
		var target := int(float(pop + army) * ARMY_WAR_SHARE)
		var room: int = pop - COLLAPSE_POP * 3
		if army < target and room > 0:
			var n: int = mini(mini(target - army, maxi(1, int(pop * ARMY_RECRUIT))), room)
			army += n
			pop -= n
	elif army > 0:
		var back: int = mini(army, maxi(1, int(army * ARMY_DEMOBILIZE)))
		army -= back
		pop += back
	k["pop"] = pop
	k["army"] = army


func _expand(k: Dictionary, land: Callable, day: int) -> void:
	var count: int = k["s"].size()
	if count >= MAX_SETTLEMENTS or int(k["pop"]) < EXPAND_POP * count:
		return
	var base: Array = k["s"][count - 1]
	for t in range(8):
		var ang := TAU * _h(int(k["id"]), count, t)
		var dist := 18.0 + 12.0 * _h(int(k["id"]), count + 31, t)
		var x := float(base[0]) + cos(ang) * dist
		var z := float(base[1]) + sin(ang) * dist
		if not _land_ok(land, x, z):
			continue
		var near_own := false
		for s in k["s"]:
			if Vector2(float(s[0]), float(s[1])).distance_to(Vector2(x, z)) < SETTLE_SELF_GAP:
				near_own = true
				break
		if near_own or _nearest_other(x, z, int(k["id"])) < SETTLE_OTHER_GAP:
			continue
		k["s"].append([snappedf(x, 0.1), snappedf(z, 0.1)])
		_note(day, "grew", int(k["id"]))
		return


func min_distance(a: int, b: int) -> float:
	var best := 1.0e9
	for sa in items[a]["s"]:
		for sb in items[b]["s"]:
			best = minf(best, Vector2(float(sa[0]), float(sa[1])).distance_to(Vector2(float(sb[0]), float(sb[1]))))
	return best


func _wars(_day: int) -> void:
	var hit := {}       # ضربه‌ای که هر کشور می‌خورد (ارتش اول، بعد مردم)
	var legacy := {}    # جنگ بدون هیچ ارتشی: مردم مستقیم تلفات می‌دهند
	for key in rel:
		if int(rel[key]) != WAR:
			continue
		var parts: PackedStringArray = str(key).split(",")
		var a := int(parts[0])
		var b := int(parts[1])
		if not items.has(a) or not items.has(b) or not can_fight(a, b):
			continue
		var aa: int = int(items[a].get("army", 0))
		var ab: int = int(items[b].get("army", 0))
		if aa == 0 and ab == 0:
			legacy[a] = int(legacy.get(a, 0)) + maxi(1, int(int(items[b]["pop"]) * WAR_LOSS))
			legacy[b] = int(legacy.get(b, 0)) + maxi(1, int(int(items[a]["pop"]) * WAR_LOSS))
			continue
		if aa > 0:
			hit[b] = int(hit.get(b, 0)) + maxi(1, int(aa * ARMY_STRIKE))
		if ab > 0:
			hit[a] = int(hit.get(a, 0)) + maxi(1, int(ab * ARMY_STRIKE))
	for id in legacy:
		items[id]["pop"] = maxi(0, int(items[id]["pop"]) - int(legacy[id]))
	for id in hit:
		var k: Dictionary = items[id]
		var army: int = int(k.get("army", 0))
		var absorbed: int = mini(army, int(hit[id]))
		k["army"] = army - absorbed
		if absorbed < int(hit[id]):   # ارتش نماند یا کم آمد: مردم عادی آسیب می‌بینند
			k["pop"] = maxi(0, int(k["pop"]) - maxi(1, int(int(k["pop"]) * WAR_LOSS)))


## کشور تقریباً نابودشده: اگر دشمنی نزدیک باشد فتح می‌شود، وگرنه از بین می‌رود.
func _collapse(day: int) -> void:
	var ids: Array = items.keys()
	ids.sort()
	for id in ids:
		if not items.has(id):
			continue
		var k: Dictionary = items[id]
		if int(k["pop"]) > COLLAPSE_POP or int(k.get("army", 0)) > 0:
			continue
		var winner := 0
		var best_pop := -1
		for other in items:
			if int(other) == int(id) or relation(int(id), int(other)) != WAR or not can_fight(int(id), int(other)):
				continue
			if int(items[other]["pop"]) > best_pop:
				best_pop = int(items[other]["pop"])
				winner = int(other)
		if winner > 0:
			var w: Dictionary = items[winner]
			for s in k["s"]:
				if w["s"].size() < MAX_SETTLEMENTS:
					w["s"].append(s)
			w["pop"] = int(w["pop"]) + 5
			_note(day, "conquered", winner, int(id))
			remove(int(id), day)
			history.pop_back()   # «حذف» در فهرست رویدادها تکراری است
		elif int(k["pop"]) <= 0:
			_note(day, "extinct", int(id))
			remove(int(id), day)
			history.pop_back()


func public(land: Callable = Callable()) -> Dictionary:
	var kl: Array = []
	var ids: Array = items.keys()
	ids.sort()
	for id in ids:
		var k: Dictionary = items[id]
		kl.append([int(id), int(k["n"]), int(k["c"]), int(k["pop"]), int(k["cap"]),
			1 if float(k["plague"]) > 0.0 else 0, 1 if float(k["famine"]) > 0.0 else 0, k["s"].duplicate(true), int(k.get("army", 0))])
	var rl: Array = []
	for key in rel:
		var parts: PackedStringArray = str(key).split(",")
		rl.append([int(parts[0]), int(parts[1]), int(rel[key])])
	var tl: Array = []
	if land.is_valid():
		var terr: Dictionary = territory(land)
		var area: Dictionary = {}
		for key in terr:
			area[int(terr[key])] = int(area.get(int(terr[key]), 0)) + 1
		for id in ids:
			var flat: Array = []
			for c in border_of(terr, int(id)):
				if flat.size() >= MAX_BORDER_CELLS * 2:
					break
				flat.append(c.x)
				flat.append(c.y)
			tl.append([int(id), int(area.get(int(id), 0)), flat])
	var nb: Array = []
	if land.is_valid():
		for i in range(ids.size()):
			for j in range(i + 1, ids.size()):
				if are_neighbors(int(ids[i]), int(ids[j]), land):
					nb.append([int(ids[i]), int(ids[j])])
	return {"k": kl, "rel": rl, "log": history.duplicate(true), "terr": tl, "nb": nb}


func to_dict() -> Dictionary:
	var out := {}
	for id in items:
		var k: Dictionary = items[id]
		out[str(id)] = {"n": int(k["n"]), "c": int(k["c"]), "pop": int(k["pop"]), "army": int(k.get("army", 0)), "s": k["s"].duplicate(true),
			"plague": snappedf(float(k["plague"]), 0.1), "famine": snappedf(float(k["famine"]), 0.1)}
	return {"next": next_id, "items": out, "rel": rel.duplicate(), "log": history.duplicate(true)}


func load_dict(d: Variant) -> void:
	items.clear()
	rel.clear()
	history.clear()
	next_id = 1
	_acc = 0.0
	if not (d is Dictionary):
		return
	next_id = maxi(1, int(d.get("next", 1)))
	var src: Variant = d.get("items", {})
	if src is Dictionary:
		for key in src:
			var v: Variant = src[key]
			var id := int(key)
			if not (v is Dictionary) or id <= 0 or items.size() >= MAX_KINGDOMS:
				continue
			var sl: Array = []
			for s in v.get("s", []):
				if s is Array and s.size() >= 2 and is_finite(float(s[0])) and is_finite(float(s[1])) and sl.size() < MAX_SETTLEMENTS:
					sl.append([float(s[0]), float(s[1])])
			if sl.is_empty():
				continue
			items[id] = {"id": id, "n": clampi(int(v.get("n", 0)), 0, NAME_COUNT - 1), "c": clampi(int(v.get("c", 0)), 0, COLOR_COUNT - 1),
				"pop": clampi(int(v.get("pop", START_POP)), 0, 100000), "cap": POP_PER_SETTLEMENT, "army": clampi(int(v.get("army", 0)), 0, 100000), "s": sl,
				"plague": clampf(float(v.get("plague", 0.0)), 0.0, EVENT_SECONDS), "famine": clampf(float(v.get("famine", 0.0)), 0.0, EVENT_SECONDS),
				"starving": false}
			next_id = maxi(next_id, id + 1)
	var rs: Variant = d.get("rel", {})
	if rs is Dictionary:
		for key in rs:
			var parts: PackedStringArray = str(key).split(",")
			if parts.size() != 2:
				continue
			var a := int(parts[0])
			var b := int(parts[1])
			var r := int(rs[key])
			if a < b and items.has(a) and items.has(b) and (r == WAR or r == ALLY):
				rel[pair_key(a, b)] = r
	var hl: Variant = d.get("log", [])
	if hl is Array:
		for e in hl:
			if e is Array and e.size() >= 4 and history.size() < LOG_MAX:
				history.append([int(e[0]), str(e[1]).substr(0, 16), int(e[2]), int(e[3])])
