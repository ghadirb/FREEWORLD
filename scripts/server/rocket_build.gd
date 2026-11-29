extends RefCounted
## موشک ساختنی (docs/ROCKET_BUILD.md): مدیر جهان در هر جهانی (هر سیاره، جهان آماده یا جهان ساختهٔ خودش)
## با مواد و کمی پول یک موشک روی سکوی کوچک می‌سازد. موشک ثبت می‌شود (cs.rockets) و مثل موشک پایگاه فضایی
## با لمس باز می‌شود و به همهٔ مقصدهای سفر (docs/VOYAGE.md) می‌رود. کاملاً آفلاین؛ همه‌چیز را سرور بررسی می‌کند.

const FWConst = preload("res://scripts/core/const.gd")
const Scenarios = preload("res://scripts/shared/scenarios.gd")
const ScenarioApply = preload("res://scripts/server/scenario_apply.gd")

const HALF := 3            # نیم‌عرض جای ساخت (سکوی ۷×۷)
const MAX_SLOPE := 3       # بیشترین اختلاف ارتفاع زمین زیر سکو
const MIN_PLACED := 40     # کمتر از این بلوک نشست یعنی جا مناسب نبود


## رشتهٔ خالی = جا مناسب است؛ وگرنه کد خطا.
static func site_error(cs, role: String, cx: int, cz: int) -> String:
	var lo := 1000000
	var hi := -1000000
	for dx in range(-HALF, HALF + 1):
		for dz in range(-HALF, HALF + 1):
			var x := cx + dx
			var z := cz + dz
			var h: float = cs.world.height_at(float(x) + 0.5, float(z) + 0.5)
			if h < 0.2:
				return "rocket_bad_ground"
			var lv := maxi(0, int(floor(h)))
			lo = mini(lo, lv)
			hi = maxi(hi, lv)
			if cs.check_block(role, x, lv, z, "stone") != "":
				return "rocket_bad_ground"
	if hi - lo > MAX_SLOPE:
		return "rocket_bad_ground"
	return ""


## ساخت موشک به مرکز سلول (cx, cz). خروجی: {ok, rocket: [x, z], blocks: [[Vector3i, نوع‌اندیس, رنگ]]} یا {ok: false, error}.
static func build(cs, actor: String, cx: int, cz: int) -> Dictionary:
	if not cs.accounts.has(actor):
		return {"ok": false, "error": "bad_request"}
	var acc: Dictionary = cs.accounts[actor]
	if not FWConst.is_admin(str(acc["role"])):
		return {"ok": false, "error": "forbidden"}
	if cs.rockets.size() >= FWConst.ROCKET_MAX:
		return {"ok": false, "error": "rocket_limit"}
	for r in cs.rockets:
		if Vector2(float(r[0]), float(r[1])).distance_to(Vector2(float(cx), float(cz))) < FWConst.ROCKET_GAP:
			return {"ok": false, "error": "rocket_too_close"}
	if cs.blocks.size() + FWConst.ROCKET_BUILD_BLOCKS > cs.cap(FWConst.MAX_BLOCKS_TOTAL):
		return {"ok": false, "error": "limit"}
	var err := site_error(cs, str(acc["role"]), cx, cz)
	if err != "":
		return {"ok": false, "error": err}
	if not cs.creative:
		if not cs.has_items(acc["inv"], FWConst.ROCKET_BUILD_COST):
			return {"ok": false, "error": "no_items"}
		if int(acc["money"]) < FWConst.ROCKET_BUILD_FEE:
			return {"ok": false, "error": "no_money"}
	var placed: int = ScenarioApply._place_columns(cs, Scenarios.rocket_columns(cx, cz, HALF, true))
	if placed < MIN_PLACED:
		return {"ok": false, "error": "rocket_bad_ground"}
	if not cs.creative:
		for item in FWConst.ROCKET_BUILD_COST:
			acc["inv"][item] = int(acc["inv"][item]) - int(FWConst.ROCKET_BUILD_COST[item])
		acc["money"] = int(acc["money"]) - FWConst.ROCKET_BUILD_FEE
	cs.rockets.append([cx, cz])
	cs._log(actor, "rocket_build", {"x": cx, "z": cz})
	return {"ok": true, "rocket": [cx, cz], "blocks": touched_blocks(cs, cx, cz)}


## همهٔ بلوک‌های داخل جعبهٔ سکوی موشک (برای ارسال به کلاینت‌ها؛ بلوک تکراری بی‌ضرر است).
static func touched_blocks(cs, cx: int, cz: int) -> Array:
	var out: Array = []
	var top := 0
	for dx in range(-HALF, HALF + 1):
		for dz in range(-HALF, HALF + 1):
			top = maxi(top, maxi(0, int(floor(cs.world.height_at(float(cx + dx) + 0.5, float(cz + dz) + 0.5)))))
	for dx in range(-HALF, HALF + 1):
		for dz in range(-HALF, HALF + 1):
			for y in range(0, top + 14):
				var v := Vector3i(cx + dx, y, cz + dz)
				if cs.blocks.has(v):
					var b: Array = cs.blocks[v]
					out.append([v, FWConst.BLOCK_ORDER.find(str(b[0])), int(b[1])])
	return out
