extends Control
## پنجرهٔ راهنما (فهرست بخش‌ها + متن) و پنجرهٔ آموزش مرحله‌به‌مرحله.
## از صفحهٔ اصلی و از منوی داخل بازی باز می‌شود. اسکرول لمسی را TouchScroll سراسری می‌دهد.

const Loc = preload("res://scripts/client/loc.gd")
const UiTheme = preload("res://scripts/client/ui_theme.gd")
const HelpContent = preload("res://scripts/client/help_content.gd")

signal closed
signal tutorial_requested

var _body: Label
var _title: Label
var _topic_btns: Array = []
var _tour_idx := 0
var _tour_title: Label
var _tour_body: Label
var _tour_dots: Label
var _tour_prev: Button
var _tour_next: Button


## حالت راهنما: فهرست بخش‌ها
static func make_help() -> Control:
	var h = (load("res://scripts/client/help_panel.gd") as GDScript).new()
	h._build_help()
	return h


## حالت آموزش: صفحه‌های پشت‌سرهم
static func make_tutorial() -> Control:
	var h = (load("res://scripts/client/help_panel.gd") as GDScript).new()
	h._build_tour()
	return h


func _shell() -> VBoxContainer:
	theme = UiTheme.make()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_RTL if Loc.lang == "fa" else Control.LAYOUT_DIRECTION_LTR
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.07, 0.12, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	margin.add_child(v)
	return v


func _build_help() -> void:
	var v := _shell()
	var head := Label.new()
	head.text = Loc.t("help_title")
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 32)
	head.add_theme_color_override("font_color", UiTheme.ACCENT)
	v.add_child(head)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	v.add_child(cols)
	# ستون فهرست
	var ls := ScrollContainer.new()
	ls.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ls.custom_minimum_size = Vector2(300, 0)
	cols.add_child(ls)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	ls.add_child(list)
	# ستون متن
	var bs := ScrollContainer.new()
	bs.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(bs)
	var bv := VBoxContainer.new()
	bv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bv.add_theme_constant_override("separation", 10)
	bs.add_child(bv)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 28)
	_title.add_theme_color_override("font_color", Color("9be3a0"))
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bv.add_child(_title)
	_body = Label.new()
	_body.add_theme_font_size_override("font_size", 22)
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bv.add_child(_body)
	var topics := HelpContent.topics()
	for i in topics.size():
		var b := UiTheme.button(str(topics[i][1]), Vector2(0, 54))
		b.add_theme_font_size_override("font_size", 20)
		b.pressed.connect(_show_topic.bind(i))
		list.add_child(b)
		_topic_btns.append(b)
	_show_topic(0)
	# ردیف پایین
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	var tut := UiTheme.button(Loc.t("tutorial_btn"), Vector2(0, 56))
	tut.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut.pressed.connect(func(): tutorial_requested.emit())
	row.add_child(tut)
	var back := UiTheme.button(Loc.t("back"), Vector2(0, 56))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(_close)
	row.add_child(back)


func _show_topic(i: int) -> void:
	var topics := HelpContent.topics()
	i = clampi(i, 0, topics.size() - 1)
	_title.text = str(topics[i][1])
	_body.text = str(topics[i][2])
	for j in _topic_btns.size():
		(_topic_btns[j] as Button).modulate = Color(1, 1, 0.6) if j == i else Color.WHITE


func _build_tour() -> void:
	var v := _shell()
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 260)
	v.add_child(panel)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 12)
	panel.add_child(pv)
	_tour_title = Label.new()
	_tour_title.add_theme_font_size_override("font_size", 32)
	_tour_title.add_theme_color_override("font_color", UiTheme.ACCENT)
	_tour_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_tour_title)
	_tour_body = Label.new()
	_tour_body.add_theme_font_size_override("font_size", 24)
	_tour_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tour_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tour_body.custom_minimum_size = Vector2(0, 110)
	pv.add_child(_tour_body)
	_tour_dots = Label.new()
	_tour_dots.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_tour_dots)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	_tour_prev = UiTheme.button(Loc.t("tut_prev"), Vector2(0, 60))
	_tour_prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tour_prev.pressed.connect(func(): _tour_go(_tour_idx - 1))
	row.add_child(_tour_prev)
	var skip := UiTheme.button(Loc.t("tut_skip"), Vector2(0, 60))
	skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip.pressed.connect(_close)
	row.add_child(skip)
	_tour_next = UiTheme.button(Loc.t("tut_next"), Vector2(0, 60))
	_tour_next.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tour_next.pressed.connect(func(): _tour_go(_tour_idx + 1))
	row.add_child(_tour_next)
	_tour_go(0)


func _tour_go(i: int) -> void:
	var steps := HelpContent.tutorial()
	if i >= steps.size():
		_close()
		return
	_tour_idx = maxi(i, 0)
	_tour_title.text = str(steps[_tour_idx][0])
	_tour_body.text = str(steps[_tour_idx][1])
	var dots := ""
	for j in steps.size():
		dots += "●" if j == _tour_idx else "○"
		dots += " "
	_tour_dots.text = dots.strip_edges()
	_tour_prev.disabled = _tour_idx == 0
	_tour_next.text = Loc.t("tut_done") if _tour_idx == steps.size() - 1 else Loc.t("tut_next")


func _close() -> void:
	closed.emit()
	queue_free()
