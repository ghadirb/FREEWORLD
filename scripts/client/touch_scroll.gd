extends Node
## اسکرول لمسی برای همهٔ ScrollContainerهای بازی (گوشی).
## مشکل: در گودو انگشتی که روی یک دکمه شروع می‌شود اسکرول نمی‌کند و نوار کنار هم باریک است.
## راه‌حل: کشیدن عمودی از هر جای پنل (حتی روی دکمه) اسکرول می‌کند؛ تا آستانهٔ کشیدن، ضربهٔ ساده همان دکمه را می‌زند؛
## بعد از شروع کشیدن، فشار دکمه لغو می‌شود. اسکرول تو در تو زنجیره‌ای است (داخلی که تمام شد، بیرونی ادامه می‌دهد)
## و بعد از رها کردن، کمی لغزش (اینرسی) دارد.

const START_PX := 14.0
const FRICTION := 5.0      # هرچه بزرگ‌تر، لغزش کوتاه‌تر
const MIN_SPEED := 30.0    # px/s

var _active := false
var _dragging := false
var _press := Vector2.ZERO
var _last_y := 0.0
var _chain: Array = []
var _vel := 0.0
var _last_ms := 0
var _glide_chain: Array = []
var _synth := false


func _input(event: InputEvent) -> void:
	if _synth:
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		if mb.pressed:
			_glide_chain = []
			_vel = 0.0
			_begin(mb.position)
		else:
			if _dragging:
				get_viewport().set_input_as_handled()
				_glide_chain = _chain
			_active = false
			_dragging = false
	elif event is InputEventMouseMotion and _active:
		var mm := event as InputEventMouseMotion
		var p := mm.position
		if not _dragging:
			var d := p - _press
			if absf(d.y) < START_PX or absf(d.y) < absf(d.x) * 1.2:
				return
			_dragging = true
			_last_y = p.y
			_last_ms = Time.get_ticks_msec()
			_cancel_button_press()
		var dy := p.y - _last_y
		_last_y = p.y
		var now := Time.get_ticks_msec()
		var dt := maxf(0.001, float(now - _last_ms) / 1000.0)
		_last_ms = now
		_vel = lerpf(_vel, dy / dt, 0.4)
		_apply(_chain, dy)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _dragging or _glide_chain.is_empty():
		return
	if absf(_vel) < MIN_SPEED:
		_glide_chain = []
		_vel = 0.0
		return
	_apply(_glide_chain, _vel * delta)
	_vel *= exp(-FRICTION * delta)


func _begin(pos: Vector2) -> void:
	_active = false
	_dragging = false
	_chain = []
	var hov := get_viewport().gui_get_hovered_control()
	if hov is Range or hov is LineEdit or hov is TextEdit:
		return   # کشیدن لغزنده/نوار/متن را از آن خود می‌گذاریم
	for n in get_tree().root.find_children("*", "ScrollContainer", true, false):
		var sc := n as ScrollContainer
		if sc.is_visible_in_tree() and sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED \
				and sc.get_global_rect().has_point(pos) and _can_scroll(sc):
			_chain.append(sc)
	if _chain.is_empty():
		return
	_chain.sort_custom(func(a: Node, b: Node) -> bool: return _depth(a) > _depth(b))   # عمیق‌ترین اول
	_press = pos
	_active = true


func _can_scroll(sc: ScrollContainer) -> bool:
	var vb := sc.get_v_scroll_bar()
	return vb.max_value - vb.page > 1.0


func _depth(n: Node) -> int:
	var d := 0
	var p := n.get_parent()
	while p != null:
		d += 1
		p = p.get_parent()
	return d


## دکمه‌ای که فشارش شروع شده بود نباید با رها کردن انگشت «زده» شود:
## یک رهاسازی ساختگی خارج از صفحه می‌فرستیم.
func _cancel_button_press() -> void:
	var far := Vector2(-9999, -9999)
	var m := InputEventMouseMotion.new()   # دکمه با حرکت به بیرون «داخل» بودنش را از دست می‌دهد
	m.position = far
	m.global_position = far
	m.relative = Vector2(0, -1)
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = false
	e.position = far
	e.global_position = far
	_synth = true
	get_viewport().push_input(m)
	get_viewport().push_input(e)
	_synth = false


## dy > 0 یعنی انگشت پایین رفته و محتوا باید پایین بیاید (اسکرول به بالا).
func _apply(chain: Array, dy: float) -> void:
	var rem := dy
	for sc in chain:
		if not is_instance_valid(sc):
			continue
		var vb: ScrollBar = (sc as ScrollContainer).get_v_scroll_bar()
		var before := vb.value
		vb.value = before - rem
		rem -= before - vb.value
		if absf(rem) < 0.5:
			break
