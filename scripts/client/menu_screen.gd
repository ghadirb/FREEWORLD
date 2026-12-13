extends Control
## صفحهٔ اصلی: شروع بازی (آفلاین) و بازی گروهی اختیاری روی Wi‑Fi / هات‌اسپات.
## بازی هیچ سرور اینترنتی ندارد؛ آدرس دستی پنهان است و ورودی ناقص هرگز به‌عنوان خطای اتصال نشان داده نمی‌شود.

const Loc = preload("res://scripts/client/loc.gd")
const UiTheme = preload("res://scripts/client/ui_theme.gd")
const Settings = preload("res://scripts/client/settings.gd")
const LanDiscovery = preload("res://scripts/networking/lan_discovery.gd")
const WorldSlots = preload("res://scripts/client/world_slots.gd")
const Scenarios = preload("res://scripts/shared/scenarios.gd")
const Entitlements = preload("res://scripts/client/entitlements.gd")
const WorldGallery = preload("res://scripts/client/world_gallery.gd")
const FWConst = preload("res://scripts/core/const.gd")
const HelpPanel = preload("res://scripts/client/help_panel.gd")

signal connect_requested(host: String, port: int, player_name: String, secret: String)
signal language_toggled
signal solo_requested(player_name: String)
signal creator_requested(player_name: String)   # ورود مستقیم به بازی‌ساز در جهان انتخاب‌شده
signal host_requested(player_name: String)

var _name: LineEdit
var _host: LineEdit
var _port: LineEdit
var _secret: LineEdit
var _status: Label
var _connect: Button
var _manual_box: VBoxContainer
var _manual_toggle: Button
var _games_box: VBoxContainer
var _discovery: Node
var _worlds: Array = []
var _world_idx: int = 0
var _world_label: Label
var _world_name: LineEdit
var _creative_check: CheckBox
var _planet_pick: OptionButton
var _delete_btn: Button
var _delete_armed: bool = false
var _gallery: Control


func _ready() -> void:
	theme = UiTheme.make()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout_direction = Control.LAYOUT_DIRECTION_RTL if Loc.lang == "fa" else Control.LAYOUT_DIRECTION_LTR
	var bg := ColorRect.new()
	bg.color = Color("12303f")
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var glow := ColorRect.new()
	glow.color = Color("1f6f8b", 0.35)
	glow.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	glow.custom_minimum_size = Vector2(0, 260)
	add_child(glow)
	# صفحهٔ افقی موبایل: دو ستون تا همه‌چیز بدون اسکرول دیده شود؛ اسکرول لمسی فقط پشتیبان است.
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 28)
	panel.add_child(cols)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(500, 0)
	left.add_theme_constant_override("separation", 8)
	cols.add_child(left)
	var right := VBoxContainer.new()
	right.custom_minimum_size = Vector2(500, 0)
	right.add_theme_constant_override("separation", 8)
	cols.add_child(right)

	# ---- ستون اول: عنوان، نام، تک‌نفره، میزبان ----
	var icon := TextureRect.new()
	icon.texture = load("res://icon.svg")
	icon.custom_minimum_size = Vector2(64, 64)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left.add_child(icon)
	var title := Label.new()
	title.text = Loc.t("app_title")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", UiTheme.ACCENT)
	left.add_child(title)
	var sub := Label.new()
	sub.text = "FREEWORLD"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(1, 1, 1, 0.6)
	left.add_child(sub)
	_name = _field(left, Loc.t("player_name"), str(Settings.get_value("name", "")))
	var solo := UiTheme.button(Loc.t("solo"), Vector2(0, 66))
	solo.add_theme_font_size_override("font_size", 28)
	solo.pressed.connect(func(): _emit_local(solo_requested))
	left.add_child(solo)
	var creator := UiTheme.button(Loc.t("creator_open"), Vector2(0, 62))
	creator.add_theme_font_size_override("font_size", 24)
	creator.pressed.connect(func(): _emit_local(creator_requested))
	left.add_child(creator)
	_status = Label.new()
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(0, 52)
	left.add_child(_status)
	_build_world_picker(left)

	# ---- ستون دوم: بازی گروهی (اختیاری)، راهنما، زبان ----
	var ft := Label.new()
	ft.text = Loc.t("friends_title")
	ft.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ft.add_theme_font_size_override("font_size", 28)
	right.add_child(ft)
	var note := Label.new()
	note.text = Loc.t("friends_note")
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.modulate = Color(1, 1, 1, 0.6)
	note.add_theme_font_size_override("font_size", 18)
	right.add_child(note)
	var host_btn := UiTheme.button(Loc.t("host"), Vector2(0, 62))
	host_btn.add_theme_font_size_override("font_size", 24)
	host_btn.pressed.connect(func(): _emit_local(host_requested))
	right.add_child(host_btn)
	var gt := Label.new()
	gt.text = Loc.t("join_title")
	gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gt.modulate = Color(1, 1, 1, 0.8)
	right.add_child(gt)
	_games_box = VBoxContainer.new()
	_games_box.add_theme_constant_override("separation", 6)
	right.add_child(_games_box)
	_manual_toggle = UiTheme.button(Loc.t("join_manual"), Vector2(0, 46))
	_manual_toggle.add_theme_font_size_override("font_size", 18)
	_manual_toggle.pressed.connect(func(): show_manual(not _manual_box.visible))
	right.add_child(_manual_toggle)
	_manual_box = VBoxContainer.new()
	_manual_box.add_theme_constant_override("separation", 6)
	_manual_box.visible = false
	right.add_child(_manual_box)
	var saved_host := str(Settings.get_value("host", ""))
	_host = _field(_manual_box, Loc.t("server"), saved_host if is_complete_address(saved_host) else "")
	_port = _field(_manual_box, Loc.t("port"), str(Settings.get_value("port", FWConst.DEFAULT_PORT)))
	_secret = _field(_manual_box, Loc.t("secret"), "")
	_secret.secret = true
	_connect = UiTheme.button(Loc.t("connect"), Vector2(0, 54))
	_connect.add_theme_font_size_override("font_size", 24)
	_connect.pressed.connect(_on_connect)
	_manual_box.add_child(_connect)
	var forget := UiTheme.button(Loc.t("forget_certs"), Vector2(0, 44))
	forget.add_theme_font_size_override("font_size", 18)
	forget.pressed.connect(func():
		Settings.clear_pins()
		set_status(Loc.t("certs_forgotten")))
	_manual_box.add_child(forget)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 8)
	right.add_child(hrow)
	var help_btn := UiTheme.button(Loc.t("help_btn"), Vector2(0, 50))
	help_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	help_btn.pressed.connect(_open_help)
	hrow.add_child(help_btn)
	var tut_btn := UiTheme.button(Loc.t("tutorial_btn"), Vector2(0, 50))
	tut_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut_btn.pressed.connect(_open_tutorial)
	hrow.add_child(tut_btn)
	var lang := UiTheme.button(Loc.t("language"), Vector2(0, 50))
	lang.pressed.connect(func(): language_toggled.emit())
	right.add_child(lang)
	var ver := Label.new()
	ver.text = "%s %s" % [Loc.t("version_label"), Loc.digits(FWConst.APP_VERSION)]
	ver.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ver.modulate = Color(1, 1, 1, 0.45)
	right.add_child(ver)
	_discovery = LanDiscovery.new()
	add_child(_discovery)
	_discovery.games_changed.connect(_refresh_games)
	_discovery.start_listening()
	_refresh_games()
	# بار اول اجرا: آموزش کوتاه (بعداً از دکمهٔ «آموزش» دوباره دیده می‌شود)
	if not bool(Settings.get_value("tutorial_seen", false)):
		_open_tutorial.call_deferred()


# ---- انتخاب و مدیریت جهان‌های آفلاین ----
func _build_world_picker(parent: Control) -> void:
	_worlds = WorldSlots.load_worlds()
	var cur := WorldSlots.current_id(_worlds)
	_world_idx = 0
	for i in _worlds.size():
		if str(_worlds[i]["id"]) == cur:
			_world_idx = i
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	var prev := UiTheme.button("‹", Vector2(56, 50))
	prev.pressed.connect(func(): _select_world(_world_idx - 1))
	row.add_child(prev)
	_world_label = Label.new()
	_world_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_label.clip_text = true
	row.add_child(_world_label)
	var next := UiTheme.button("›", Vector2(56, 50))
	next.pressed.connect(func(): _select_world(_world_idx + 1))
	row.add_child(next)
	_delete_btn = UiTheme.button(Loc.t("world_delete"), Vector2(0, 50))
	_delete_btn.add_theme_font_size_override("font_size", 20)
	_delete_btn.pressed.connect(_on_delete_world)
	row.add_child(_delete_btn)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	parent.add_child(row2)
	_world_name = LineEdit.new()
	_world_name.placeholder_text = Loc.t("world_name_hint")
	_world_name.custom_minimum_size = Vector2(0, 50)
	_world_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_world_name.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_world_name.max_length = WorldSlots.NAME_MAX
	row2.add_child(_world_name)
	var create := UiTheme.button(Loc.t("world_new"), Vector2(0, 50))
	create.add_theme_font_size_override("font_size", 20)
	create.pressed.connect(_on_create_world)
	row2.add_child(create)
	_creative_check = CheckBox.new()
	_creative_check.text = Loc.t("world_creative")
	_creative_check.add_theme_font_size_override("font_size", 18)
	_creative_check.toggled.connect(_on_creative_toggled)
	parent.add_child(_creative_check)
	# سیارهٔ ساختنی: اقلیم جهان تازه (فقط هنگام ساخت؛ ظاهر زمین، منابع، آسمان و جاذبه)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 6)
	parent.add_child(prow)
	var plabel := Label.new()
	plabel.text = Loc.t("world_planet")
	prow.add_child(plabel)
	_planet_pick = OptionButton.new()
	_planet_pick.custom_minimum_size = Vector2(0, 46)
	_planet_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for c in FWConst.CLIMATES:
		_planet_pick.add_item(Loc.t(FWConst.planet_key(str(c))))
	prow.add_child(_planet_pick)
	_build_scenario_picker(parent)
	_refresh_world_label()


# ---- جهان‌های آماده (گالری تصویری) ----
func _build_scenario_picker(parent: Control) -> void:
	var b := UiTheme.button(Loc.t("gallery_open"), Vector2(0, 62))
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(_open_gallery)
	parent.add_child(b)


func _open_gallery() -> void:
	if _gallery != null:
		return
	var have: Array = []
	for w in _worlds:
		if str(w.get("scenario", "")) != "":
			have.append(str(w["scenario"]))
	_gallery = WorldGallery.new()
	_gallery.setup(have)
	add_child(_gallery)
	_gallery.closed.connect(_close_gallery)
	_gallery.picked.connect(_on_gallery_pick)


func _close_gallery() -> void:
	if _gallery != null:
		_gallery.queue_free()
		_gallery = null


## انتخاب کارت: جهان موجود از همان نوع ادامه می‌یابد (یا نسخهٔ تازه) و بازی بلافاصله شروع می‌شود.
func _on_gallery_pick(id: String, fresh: bool) -> void:
	var pname := _name.text.strip_edges()
	if pname.length() < 3 or pname.length() > 16:
		_gallery.set_status(Loc.err("bad_name"), true)
		_close_gallery()
		set_status(Loc.err("bad_name"), true)
		return
	var w: Dictionary = {} if fresh else WorldSlots.find_scenario_world(_worlds, id)
	if w.is_empty():
		var r := WorldSlots.add_world(_worlds, WorldSlots.unique_name(_worlds, Loc.t("scen_" + id)), randi_range(1, 2147483000), _creative_check.button_pressed, id)
		if not r["ok"]:
			_gallery.set_status(Loc.err(str(r["error"])), true)
			return
		WorldSlots.save_worlds(_worlds)
		w = WorldSlots.find(_worlds, str(r["id"]))
	WorldSlots.set_current(str(w["id"]))
	_world_idx = _worlds.find(w)
	_close_gallery()
	_refresh_world_label()
	_emit_local(solo_requested)


func _refresh_world_label() -> void:
	_delete_armed = false
	if _worlds.is_empty():
		_world_label.text = Loc.t("world_none")
		_world_label.add_theme_font_size_override("font_size", 16)
		_delete_btn.disabled = true
		return
	_world_idx = clampi(_world_idx, 0, _worlds.size() - 1)
	_world_label.remove_theme_font_size_override("font_size")
	_world_label.text = "%s %s" % [Loc.t("world_label"), str(_worlds[_world_idx]["name"])]
	if bool(_worlds[_world_idx].get("creative", false)):
		_world_label.text += " (%s)" % Loc.t("world_mode_creative")
	_delete_btn.disabled = false
	WorldSlots.set_current(str(_worlds[_world_idx]["id"]))
	_creative_check.set_pressed_no_signal(bool(_worlds[_world_idx].get("creative", false)))


## تیک «خلاقانه» روی جهان انتخاب‌شده اثر می‌کند (جهان‌های قدیمی هم) و برای جهان تازه همین مقدار استفاده می‌شود.
func _on_creative_toggled(on: bool) -> void:
	if _worlds.is_empty():
		return
	_worlds[_world_idx]["creative"] = on
	WorldSlots.save_worlds(_worlds)
	_refresh_world_label()


func _select_world(i: int) -> void:
	if _worlds.is_empty():
		return
	_world_idx = posmod(i, _worlds.size())
	_refresh_world_label()


func _on_create_world() -> void:
	var r := WorldSlots.add_world(_worlds, _world_name.text, randi_range(1, 2147483000), _creative_check.button_pressed, "", str(FWConst.CLIMATES[_planet_pick.selected]))
	if not r["ok"]:
		set_status(Loc.err(str(r["error"])), true)
		return
	WorldSlots.save_worlds(_worlds)
	_world_idx = _worlds.size() - 1
	_world_name.text = ""
	_refresh_world_label()
	set_status(Loc.t("world_created"))


func _on_delete_world() -> void:
	if _worlds.is_empty():
		return
	if not _delete_armed:
		_delete_armed = true
		set_status(Loc.t("world_delete_confirm"), true)
		return
	var w: Dictionary = _worlds[_world_idx]
	WorldSlots.erase_files(w)
	WorldSlots.remove_world(_worlds, str(w["id"]))
	WorldSlots.save_worlds(_worlds)
	_refresh_world_label()
	set_status(Loc.t("world_deleted"))


func _exit_tree() -> void:
	if _discovery != null:
		_discovery.stop()


func _refresh_games() -> void:
	for c in _games_box.get_children():
		c.queue_free()
	if _discovery == null or _discovery.games.is_empty():
		var l := Label.new()
		l.text = Loc.t("no_games")
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.modulate = Color(1, 1, 1, 0.5)
		_games_box.add_child(l)
		return
	for ip in _discovery.games:
		var g: Dictionary = _discovery.games[ip]
		var txt := "%s  —  %s/%s %s" % [g["name"], Loc.digits(str(g["players"])), Loc.digits(str(g["max"])), Loc.t("players_count")]
		var b := UiTheme.button(txt, Vector2(0, 58))
		var host_ip: String = ip
		var host_port: int = int(g["port"])
		b.pressed.connect(func(): _join_game(host_ip, host_port))
		_games_box.add_child(b)


func _valid_name() -> String:
	var n := _name.text.strip_edges()
	if n.length() < 3 or n.length() > 16:
		set_status(Loc.err("bad_name"), true)
		return ""
	Settings.set_value("name", n)
	return n


func _emit_local(sig: Signal) -> void:
	var n := _valid_name()
	if n != "":
		sig.emit(n)


func _join_game(ip: String, port: int) -> void:
	var n := _valid_name()
	if n == "":
		return
	set_status(Loc.t("connecting"))
	connect_requested.emit(ip, port, n, "")


func _field(parent: Control, hint: String, text: String) -> LineEdit:
	var le := LineEdit.new()
	le.placeholder_text = hint
	le.text = text
	le.custom_minimum_size = Vector2(0, 50)
	le.alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(le)
	return le


func set_status(text: String, is_error: bool = false) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", Color("ff9a8a") if is_error else Color("d6e4ff"))


func set_busy(busy: bool) -> void:
	_connect.disabled = busy


func prefill(player_name: String, host: String, port: int) -> void:
	_name.text = player_name
	_host.text = host
	_port.text = str(port)


## آدرس کامل؟ IPv4 با چهار بخش، یا نام دامنه (برای سرور آینده). «192.168.» ناقص است.
static func is_complete_address(text: String) -> bool:
	var t := text.strip_edges()
	if t == "" or t.contains(" ") or t.begins_with(".") or t.ends_with("."):
		return false
	var parts := t.split(".")
	var numeric := true
	for part in parts:
		if not part.is_valid_int():
			numeric = false
	if not numeric:
		return t.contains(".") or t == "localhost"
	if parts.size() != 4:
		return false
	for part in parts:
		if int(part) < 0 or int(part) > 255:
			return false
	return true


func show_manual(on: bool) -> void:
	_manual_box.visible = on
	_manual_toggle.text = Loc.t("join_manual_hide" if on else "join_manual")


func _on_connect() -> void:
	var n := _name.text.strip_edges()
	var h := _host.text.strip_edges()
	var p := int(_port.text)
	if n.length() < 3 or n.length() > 16:
		set_status(Loc.err("bad_name"), true)
		return
	if not is_complete_address(h) or p <= 0 or p > 65535:
		# بدون آدرس کامل: اگر دقیقاً یک بازی پیدا شده به همان می‌پیوندیم، وگرنه فقط راهنمایی (نه خطای سرور)
		if h == "" and _discovery != null and _discovery.games.size() == 1:
			var ip: String = str(_discovery.games.keys()[0])
			_join_game(ip, int(_discovery.games[ip]["port"]))
			return
		set_status(Loc.t("join_need_address"))
		return
	Settings.set_value("name", n)
	Settings.set_value("host", h)
	Settings.set_value("port", p)
	set_status(Loc.t("connecting"))
	connect_requested.emit(h, p, n, _secret.text)


func _open_help() -> void:
	var h := HelpPanel.make_help()
	h.tutorial_requested.connect(func():
		h.queue_free()
		_open_tutorial())
	add_child(h)


func _open_tutorial() -> void:
	var t := HelpPanel.make_tutorial()
	t.closed.connect(func(): Settings.set_value("tutorial_seen", true))
	add_child(t)
