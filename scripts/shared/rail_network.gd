extends RefCounted
## شبکهٔ ریل و مسیر قطار خودکار. ریل‌های بلوکی که کنار هم (چهارجهته) باشند یک «خط» می‌سازند.
## مسیر قطار تابعی قطعی از چیدمان ریل‌ها و یک ساعت مشترک است؛ پس سرور و همهٔ کلاینت‌ها بدون ارسال
## موقعیت قطار، آن را در یک نقطه می‌بینند. خط ساده: قطار رفت‌وبرگشت می‌کند؛ حلقهٔ بسته: بی‌نهایت می‌چرخد؛
## خط منشعب: طولانی‌ترین مسیر اصلی انتخاب می‌شود.

const FWConst = preload("res://scripts/core/const.gd")
const DIRS: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
const MIN_LINE_CELLS := 2
const MIN_LOOP_CELLS := 4


## سلول‌های ریل را از دیکشنری بلوک‌ها (Vector3i -> [نوع، رنگ، مالک]) بیرون می‌کشد؛ خروجی مرتب و بدون تکرار.
## بلوک «ایستگاه» هم بخشی از ریل است (قطار از رویش می‌گذرد و می‌ایستد).
static func rail_cells(blocks: Dictionary) -> Array:
	var seen: Dictionary = {}
	for v in blocks:
		var t := str(blocks[v][0])
		if t == "rail" or t == "station":
			seen[Vector2i(v.x, v.z)] = true
	var out: Array = seen.keys()
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	return out


## سلول‌های ایستگاه (بلوک «ایستگاه»)، مرتب و بدون تکرار.
static func station_cells(blocks: Dictionary) -> Array:
	var seen: Dictionary = {}
	for v in blocks:
		if str(blocks[v][0]) == "station":
			seen[Vector2i(v.x, v.z)] = true
	var out: Array = seen.keys()
	out.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x < b.x or (a.x == b.x and a.y < b.y))
	return out


## خروجی: فهرست {path: Array[Vector2] (مرکز سلول‌ها)، loop: bool، length: float، stops: Array[int]}، مرتب بر اساس کوچک‌ترین سلول.
## stops = شمارهٔ سلول‌های ایستگاه روی مسیر اصلی خط (مرتب)؛ اگر خالی باشد قطار بی‌توقف می‌رود (رفتار قدیمی).
static func build_lines(cells: Array, stations: Array = []) -> Array:
	var station_set: Dictionary = {}
	for sc in stations:
		station_set[sc] = true
	var set: Dictionary = {}
	for c in cells:
		set[c] = true
	var visited: Dictionary = {}
	var lines: Array = []
	for start in cells:
		if visited.has(start):
			continue
		var comp: Array = _component(set, start, visited)
		if comp.size() < MIN_LINE_CELLS:
			continue
		var all_two := true
		for c in comp:
			if _degree(set, c) != 2:
				all_two = false
				break
		var ordered: Array
		var is_loop := false
		if all_two and comp.size() >= MIN_LOOP_CELLS:
			ordered = _walk_loop(set, start)
			is_loop = true
		else:
			ordered = _longest_path(set, comp)
		var pts: Array = []
		var stops: Array = []
		for i in range(ordered.size()):
			var c: Vector2i = ordered[i]
			pts.append(Vector2(c.x + 0.5, c.y + 0.5))
			if station_set.has(c):
				stops.append(i)
		var seg_count := float(pts.size() if is_loop else pts.size() - 1)
		lines.append({"path": pts, "loop": is_loop, "length": seg_count, "stops": stops})
	return lines


## موقعیت و جهت قطار روی یک خط: Vector3(x, z, yaw). dist مسافت پیموده‌شدهٔ کل است (سرعت × ساعت).
static func position_on(line: Dictionary, dist: float) -> Vector3:
	var pts: Array = line["path"]
	var total: float = float(line["length"])
	if pts.size() < 2 or total <= 0.0:
		return Vector3(0.0, 0.0, 0.0)
	var s: float
	var forward := true
	if bool(line["loop"]):
		s = fposmod(dist, total)
	else:
		s = fposmod(dist, total * 2.0)
		if s > total:
			s = total * 2.0 - s
			forward = false
	var i := int(floor(s))
	if not bool(line["loop"]):
		i = mini(i, pts.size() - 2)
	i = mini(i, pts.size() - 1)
	var a: Vector2 = pts[i]
	var b: Vector2 = pts[(i + 1) % pts.size()]
	var p: Vector2 = a.lerp(b, s - float(i))
	var dir: Vector2 = (b - a) if forward else (a - b)
	return Vector3(p.x, p.y, atan2(dir.x, dir.y))


## مسافت لوکوموتیو روی خط در ساعت داده‌شده. خط بی‌ایستگاه: همان سرعت × ساعت؛ خط ایستگاه‌دار: سرعت ثابت
## ولی در هر ایستگاه TRAIN_STOP_SECONDS ثانیه می‌ایستد. خط رفت‌وبرگشتی در هر ایستگاه میانی دو بار (رفت و برگشت)
## و در دو سر یک بار می‌ایستد. تابعی قطعی از ساعت است؛ پس سرور و کلاینت‌ها بدون ارسال موقعیت هم‌نظرند.
static func loco_dist(line: Dictionary, clock: float) -> float:
	var sch: Dictionary = _schedule(line)
	if sch.is_empty():
		return clock * FWConst.TRAIN_SPEED
	var positions: Array = sch["positions"]
	var dwell: float = FWConst.TRAIN_STOP_SECONDS
	var t: float = fposmod(clock, float(sch["time"]))
	for j in range(positions.size()):
		var arrive: float = float(positions[j]) / FWConst.TRAIN_SPEED + float(j) * dwell
		if t < arrive:
			return (t - float(j) * dwell) * FWConst.TRAIN_SPEED
		if t < arrive + dwell:
			return float(positions[j])
	return (t - float(positions.size()) * dwell) * FWConst.TRAIN_SPEED


## اگر لوکوموتیو الان در ایستگاه ایستاده، مسافت آن ایستگاه روی چرخهٔ خط (همان عدد برای هر بار توقف یکتاست)؛ وگرنه -1.
static func dwelling_at(line: Dictionary, clock: float) -> int:
	var sch: Dictionary = _schedule(line)
	if sch.is_empty():
		return -1
	var positions: Array = sch["positions"]
	var dwell: float = FWConst.TRAIN_STOP_SECONDS
	var t: float = fposmod(clock, float(sch["time"]))
	for j in range(positions.size()):
		var arrive: float = float(positions[j]) / FWConst.TRAIN_SPEED + float(j) * dwell
		if t >= arrive and t < arrive + dwell:
			return int(positions[j])
	return -1


## موقعیت ایستگاه‌ها (سلول‌های مرکز) برای نمایش تابلو؛ Array[Vector2].
static func station_points(line: Dictionary) -> Array:
	var out: Array = []
	var pts: Array = line["path"]
	for i in line.get("stops", []):
		out.append(pts[int(i)])
	return out


## برنامهٔ توقف یک خط: {positions: مسافت‌های توقف روی چرخه (مرتب)، time: زمان کل چرخه}؛ خالی اگر ایستگاهی نیست.
static func _schedule(line: Dictionary) -> Dictionary:
	var stops: Array = line.get("stops", [])
	if stops.is_empty():
		return {}
	var total: int = int(round(float(line["length"])))
	if total <= 0:
		return {}
	var looped: bool = bool(line["loop"])
	var cycle: int = total if looped else total * 2
	var seen: Dictionary = {}
	for s in stops:
		var i: int = int(s)
		seen[i % cycle] = true
		if not looped:
			seen[(cycle - i) % cycle] = true
	var positions: Array = seen.keys()
	positions.sort()
	var time: float = float(cycle) / FWConst.TRAIN_SPEED + float(positions.size()) * FWConst.TRAIN_STOP_SECONDS
	return {"positions": positions, "time": time}


## جای واگن شمارهٔ car (۰ = لوکوموتیو) روی خط در ساعت داده‌شده: Vector3(x, z, yaw)؛ همان فرمولی که کلاینت برای کشیدن قطار می‌برد.
static func car_pose(line: Dictionary, clock: float, car: int) -> Vector3:
	return position_on(line, loco_dist(line, clock) - float(car) * FWConst.TRAIN_CAR_GAP)


## نزدیک‌ترین واگن (لوکوموتیو و واگن‌ها) به نقطهٔ (x, z) تا فاصلهٔ max_dist؛ اگر نبود line = -1.
static func nearest_car(lines: Array, clock: float, x: float, z: float, max_dist: float) -> Dictionary:
	var best: Dictionary = {"line": -1, "car": -1, "dist": INF}
	for i in range(lines.size()):
		for k in range(1 + FWConst.TRAIN_WAGONS):
			var pose: Vector3 = car_pose(lines[i], clock, k)
			var d: float = Vector2(pose.x, pose.y).distance_to(Vector2(x, z))
			if d <= max_dist and d < float(best["dist"]):
				best = {"line": i, "car": k, "dist": d}
	return best


static func _degree(set: Dictionary, c: Vector2i) -> int:
	var n := 0
	for d in DIRS:
		if set.has(c + d):
			n += 1
	return n


static func _component(set: Dictionary, start: Vector2i, visited: Dictionary) -> Array:
	var comp: Array = []
	var queue: Array = [start]
	visited[start] = true
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		comp.append(c)
		for d in DIRS:
			var n: Vector2i = c + d
			if set.has(n) and not visited.has(n):
				visited[n] = true
				queue.append(n)
	return comp


static func _bfs(set: Dictionary, from: Vector2i) -> Dictionary:
	var parent: Dictionary = {from: from}
	var order: Array = []
	var queue: Array = [from]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_front()
		order.append(c)
		for d in DIRS:
			var n: Vector2i = c + d
			if set.has(n) and not parent.has(n):
				parent[n] = c
				queue.append(n)
	return {"parent": parent, "last": order[order.size() - 1]}


static func _longest_path(set: Dictionary, comp: Array) -> Array:
	var a: Vector2i = _bfs(set, comp[0])["last"]
	var r: Dictionary = _bfs(set, a)
	var parent: Dictionary = r["parent"]
	var path: Array = []
	var c: Vector2i = r["last"]
	while c != a:
		path.append(c)
		c = parent[c]
	path.append(a)
	path.reverse()
	# جهت ثابت: همیشه از سلول «کوچک‌تر» شروع شود تا نتیجه به نقطهٔ شروع جست‌وجو وابسته نباشد.
	var f: Vector2i = path[0]
	var l: Vector2i = path[path.size() - 1]
	if f.x > l.x or (f.x == l.x and f.y > l.y):
		path.reverse()
	return path


static func _walk_loop(set: Dictionary, start: Vector2i) -> Array:
	var out: Array = [start]
	var prev := start
	var cur := start
	for d in DIRS:
		if set.has(start + d):
			cur = start + d
			break
	while cur != start and out.size() <= set.size():
		out.append(cur)
		var nxt := cur
		for d in DIRS:
			var n: Vector2i = cur + d
			if set.has(n) and n != prev:
				nxt = n
				break
		prev = cur
		cur = nxt
	return out
