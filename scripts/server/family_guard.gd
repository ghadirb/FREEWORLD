extends RefCounted
## محافظت از خانواده (پروتکل ۶۳، دنبالهٔ docs/FAMILY.md و docs/WILD.md). فقط روی سرور و آفلاین.
## همسر و فرزندان بازیکن (NPC عادی، نه شخصیت مستقل) هدف دشمن شبانه و هجوم بیگانگان‌اند؛ بازیکن باید از آن‌ها دفاع کند.
## هر عضو «جان خانواده» (fhp، ۰ تا ۱۰۰) دارد؛ با تمام شدنش «بیهوش» می‌شود (نمی‌میرد): به در خانه می‌رود، دیگر هدف نیست
## و تا صبح هیچ سودی ندارد (سهم روزانهٔ همسر پرداخت نمی‌شود). صبح خودبه‌خود به هوش می‌آید. همهٔ این وضعیت‌ها موقت‌اند و ذخیره نمی‌شوند.
## رویدادها (cs.family_events): attacked | fainted | recovered ← سرور برای صاحب «family_<kind>» می‌فرستد.

const FWConst = preload("res://scripts/core/const.gd")
const Wild = preload("res://scripts/server/wild.gd")

const HP_MAX := 100.0
const REGEN := 2.0            # در ثانیه، پس از چند ثانیه بدون ضربه
const REGEN_DELAY := 6.0
const WARN_EVERY := 12.0      # حداکثر یک هشدار «حمله به خانواده» در هر این‌قدر ثانیه برای هر عضو
const TARGET_PREFIX := "fam:"


static func owner_of(npc: Dictionary) -> String:
	var sp: String = str(npc.get("spouse_of", ""))
	return sp if sp != "" else str(npc.get("parent", ""))


static func is_family(npc: Dictionary) -> bool:
	return not (npc.get("ai", null) is Dictionary) and owner_of(npc) != ""


static func hp_of(npc: Dictionary) -> float:
	return float(npc.get("fhp", HP_MAX))


static func _pos(npc: Dictionary) -> Vector2:
	return Vector2(float(npc["x"]), float(npc["z"]))


static func _find(cs, npc_id: int) -> Dictionary:
	for n in cs.npcs:
		if int(n["id"]) == npc_id:
			return n
	return {}


## هدف‌های دشمن: اعضای خانوادهٔ بیرون از میدان امن که بیهوش نیستند. قالب هم‌شکل با فهرست شخصیت‌های wild.step، با «fam».
static func targets(cs) -> Array:
	var out: Array = []
	if cs.wild.mobs.is_empty():
		return out
	var sp: Vector3 = cs.spawn_position()
	var center := Vector2(sp.x, sp.z)
	for npc in cs.npcs:
		if not is_family(npc) or bool(npc.get("fainted", false)):
			continue
		var p: Vector2 = _pos(npc)
		if p.distance_to(center) <= FWConst.WILD_SAFE_RADIUS * 0.5:
			continue   # دشمن وارد میدان امن نمی‌شود
		out.append({"name": TARGET_PREFIX + str(npc["id"]), "pos": p, "armor": 0.0, "fam": true, "dmg": 0})
	return out


## ضربه‌های دشمن به خانواده (خروجی wild.step: hurt_fam).
static func apply(cs, hurt: Array) -> void:
	for h in hurt:
		var name: String = str(h["name"])
		if not name.begins_with(TARGET_PREFIX):
			continue
		var npc: Dictionary = _find(cs, int(name.substr(TARGET_PREFIX.length())))
		if npc.is_empty() or bool(npc.get("fainted", false)):
			continue
		npc["fhp"] = maxf(hp_of(npc) - float(h["amount"]), 0.0)
		npc["fhp_t"] = 0.0
		if float(npc.get("fwarn", 0.0)) <= 0.0 and hp_of(npc) > 0.0:
			npc["fwarn"] = WARN_EVERY
			cs.family_events.append({"kind": "attacked", "player": owner_of(npc), "npc": str(npc["name"])})
		if hp_of(npc) <= 0.0:
			_faint(cs, npc)


static func _faint(cs, npc: Dictionary) -> void:
	npc["fainted"] = true
	npc["fhp"] = 0.0
	var hb: int = int(npc.get("home_b", -1))
	if cs.buildings.has(hb):
		var d: Vector2 = cs.door_point(cs.buildings[hb]) + Vector2(1.5, 1.5)
		npc["x"] = d.x
		npc["z"] = d.y
	cs._log(owner_of(npc), "family_faint", {"npc": int(npc["id"])})
	cs.family_events.append({"kind": "fainted", "player": owner_of(npc), "npc": str(npc["name"])})


## هر گام: زمان‌ها، بهبود جان و به هوش آمدن در روز.
static func step(cs, dt: float) -> void:
	var day: bool = not Wild.is_night(cs.world_time) and str(cs.disaster.get("kind", "")) != "invasion"
	for npc in cs.npcs:
		if not is_family(npc):
			continue
		npc["fwarn"] = maxf(float(npc.get("fwarn", 0.0)) - dt, 0.0)
		npc["fhp_t"] = float(npc.get("fhp_t", REGEN_DELAY)) + dt
		if bool(npc.get("fainted", false)):
			if day:
				npc["fainted"] = false
				npc["fhp"] = HP_MAX
				cs.family_events.append({"kind": "recovered", "player": owner_of(npc), "npc": str(npc["name"])})
			continue
		if hp_of(npc) < HP_MAX and float(npc["fhp_t"]) >= REGEN_DELAY:
			npc["fhp"] = minf(HP_MAX, hp_of(npc) + REGEN * dt)
