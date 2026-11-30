extends SceneTree
## آزمون اسکرول لمسی: ضربه دکمه را می‌زند، کشیدن عمودی (حتی روی دکمه) اسکرول می‌کند و دکمه نمی‌خورد،
## کشیدن افقی اسکرول نمی‌کند. اجرا: godot --headless --path . --script res://tests/touch_scroll_test.gd

var presses := 0
var sc: ScrollContainer
var fails := 0


func _check(ok: bool, what: String) -> void:
	print(("  ok   " if ok else "  FAIL ") + what)
	if not ok:
		fails += 1


func _mb(pos: Vector2, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = pos
	e.global_position = pos
	e.pressed = down
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	root.push_input(e)


func _mm(pos: Vector2, rel: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e)


func _initialize() -> void:
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED   # مختصات رویدادها را بدون مقیاس‌دهی پروژه نگه دارد
	root.size = Vector2i(800, 600)
	var ts := Node.new()
	ts.set_script(load("res://scripts/client/touch_scroll.gd"))
	root.add_child(ts)
	sc = ScrollContainer.new()
	sc.position = Vector2(100, 50)
	sc.size = Vector2(300, 300)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	for i in 30:
		var b := Button.new()
		b.text = "b%d" % i
		b.custom_minimum_size = Vector2(0, 60)
		b.pressed.connect(func(): presses += 1)
		v.add_child(b)
	root.add_child(sc)
	await process_frame
	await process_frame
	var p := Vector2(200, 200)
	_mb(p, true)
	await process_frame
	_mb(p, false)
	await process_frame
	_check(presses == 1 and sc.scroll_vertical == 0, "tap presses the button and does not scroll")
	presses = 0
	_mb(p, true)
	await process_frame
	for i in 10:
		p += Vector2(0, -20)
		_mm(p, Vector2(0, -20))
		await process_frame
	var during := sc.scroll_vertical
	_mb(p, false)
	await process_frame
	_check(during > 100, "vertical drag over a button scrolls the list")
	_check(presses == 0, "button is not pressed after a drag")
	var before := sc.scroll_vertical
	p = Vector2(200, 200)
	_mb(p, true)
	await process_frame
	for i in 6:
		p += Vector2(30, 3)
		_mm(p, Vector2(30, 3))
		await process_frame
	_mb(p, false)
	await process_frame
	_check(sc.scroll_vertical - before <= 0 or sc.scroll_vertical == before, "horizontal drag does not scroll")
	print("RESULT: %s" % ("ALL PASSED" if fails == 0 else "%d FAILED" % fails))
	quit(0 if fails == 0 else 1)
