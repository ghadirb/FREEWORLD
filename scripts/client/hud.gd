extends CanvasLayer
## رابط درون‌بازی: نوار بالا، دکمه‌ها، پالت ساخت، پنل ساختمان، چت، پنل مدیر، منو و جوی‌استیک.

const Story = preload("res://scripts/shared/story.gd")
const HelpPanel = preload("res://scripts/client/help_panel.gd")
const Entitlements = preload("res://scripts/client/entitlements.gd")
const Cosmetics = preload("res://scripts/shared/cosmetics.gd")
const VehicleSkins = preload("res://scripts/shared/vehicle_skins.gd")
const Purchases = preload("res://scripts/client/purchases.gd")
const StoreInfo = preload("res://scripts/client/store_info.gd")
const StoreBridge = preload("res://scripts/client/store_bridge.gd")
const Packs = preload("res://scripts/shared/blueprint_packs.gd")
const FWConst = preload("res://scripts/core/const.gd")
const Arenas = preload("res://scripts/server/arenas.gd")
const Loc = preload("res://scripts/client/loc.gd")
const Sfx = preload("res://scripts/client/sfx.gd")
const BlockView = preload("res://scripts/client/block_view.gd")
const UiTheme = preload("res://scripts/client/ui_theme.gd")
const Stepper = preload("res://scripts/client/stepper.gd")

signal disconnect_requested
signal quality_changed(q: int)
signal language_changed

const TYPES := ["house", "shop", "farm", "coop", "barn", "mill", "dairy", "bakery", "zoo", "park", "road", "well"]

var client
var view
var root: Control
var _interactive: Array = []

var _money: Label
var _clock: Label
var _price: Label
var _online: Label
var _role: Label
var _mode_btn: Button
var _build_btn: Button
var _admin_btn: Button
var _palette: PanelContainer
var _hint: Label
var _type_btns: Dictionary = {}
var _confirm_btn: Button
var _palette_grid: GridContainer
var _palette_more: Button
var _info: PanelContainer
var _info_title: Label
var _info_body: Label
var _info_collect: Button
var _info_upgrade: Button
var _info_enter: Button
var _leave_btn: Button
var _mine_btn: Button
var _mine_acc: float = 0.0
var _info_demolish: Button
var _info_job: Button
var _info_id: int = -1
var _toasts: VBoxContainer
var _chat_log: RichTextLabel
var _chat_row: PanelContainer
var _chat_input: LineEdit
var _admin_panel: PanelContainer
var _space_panel: PanelContainer
var _space_btn: Button
var _admin_target: LineEdit
var _admin_log: RichTextLabel
var _menu_panel: PanelContainer
var _wardrobe_panel: PanelContainer
var _wardrobe_rows: VBoxContainer
var _shop_panel: PanelContainer
var _shop_rows: VBoxContainer
var _tools_btn: Button
var _view_btn: Button
var _inv_btn: Button
var _tools_panel: PanelContainer
var _hint_panel: PanelContainer
var _tool_btns: Dictionary = {}
var _tool_hint: Label
var _block_box: VBoxContainer
var _mode_btns: Dictionary = {}
var _block_btns: Dictionary = {}
var _color_row: HBoxContainer
var _color_btns: Array = []
var _inv_panel: PanelContainer
var _craft_title: Label   # برای پرش مستقیم به بخش ساخت (مثلاً وقتی سلاح کافی نیست)
var _inv_rows: Dictionary = {}
var _god_panel: PanelContainer
# سازندهٔ شخصیت (پروتکل ۵۵)
const Settings = preload("res://scripts/client/settings.gd")
const WorldSlots = preload("res://scripts/client/world_slots.gd")
const CharPersonality = preload("res://scripts/server/char_personality.gd")
var _ai_panel: PanelContainer
# مشاهدهٔ شخصیت‌های مستقل (پروتکل ۵۶)
var _aw_panel: PanelContainer
var _aw_list: VBoxContainer
var _aw_detail: VBoxContainer
var _aw_text: Label
var _aw_follow_btn: Button
var _aw_roster: Array = []
var _aw_sel: int = -1
var _aw_timer: Timer
var _aw_feed: Array = []          # آخرین رویدادهای شخصیت‌ها (جدیدترین اول)
var _aw_feed_label: Label
var _aw_feed_box: VBoxContainer
var _aw_marker_btn: Button
var _aw_make_btn: Button
var _aw_go_btn: Button
var _aw_toast_btn: Button
var _aw_toasts: bool = true
const AW_FEED_MAX := 20
var _ai_name: LineEdit
var _ai_sliders: Dictionary = {}
var _ai_pick: Dictionary = {"arch": "rival", "life": "best_city", "style": "balanced", "rel": "neutral"}
var _ai_pick_btns: Dictionary = {}
var _ai_tpl_box: VBoxContainer
var _ai_templates: Array = []
var _ai_edit_id: int = -1
var _ai_go: Button
var _ai_edit_btn: Button
var _civ_panel: PanelContainer
var _civ_list: VBoxContainer
var _god_btn: Button
var _ai_btn: Button   # ورود مستقیم به سازندهٔ شخصیت در هر دو حالت (برای مدیر)
var _mg_btn: Button
var _arena_btn: Button
var _arena_panel: PanelContainer
var _arena_name: LineEdit
var _arena_code: LineEdit   # کد اشتراک میدان (برون‌بری/درون‌ریزی)
var _arena_spin: Dictionary = {}
var _arena_rows: VBoxContainer
var _arena_create_btn: Button
var _arena_kind: String = "coins"   # coins | parkour | race (پروتکل ۳۶ و ۴۱)
var _arena_kind_btn: Button
var _arena_diff: int = 1   # 0 آسان، 1 متوسط، 2 سخت (پروتکل ۴۶)
var _arena_diff_btn: Button
var _arena_sort_pop: bool = false   # false: جدیدترین، true: محبوب‌ترین
var _arena_sort_btn: Button
var _arena_tip_shown: bool = false
var _arena_edit_id: int = 0   # > 0: دکمهٔ اصلی «ذخیرهٔ تغییرات» همین میدان است
var _mg_panel: PanelContainer
var _mg_status: Label
var _mg_board: Label
var _mg_best: Label
var _mg_bar: Label
var _respawn_btn: Button
var _was_disaster: bool = false
var _race_btn: Button
var _book_btn: Button
var _pack_rows: VBoxContainer
var _book_panel: PanelContainer
var _book_progress: Label
var _book_rows: VBoxContainer
var _sp_panel: PanelContainer      # کتابچهٔ گونه‌ها (پروتکل ۵۷)
var _sp_progress: Label
var _sp_zoo: Label
var _sp_rows: VBoxContainer
var _fly_btn: Button
var _jump_btn: Button
var _boat_btn: Button
var _fish_btn: Button
var _hunt_btn: Button
var _horse_btn: Button
var _train_btn: Button
var _missile_btn: Button
var _car_btn: Button
var _shop_btn: Button
var _side_scroll: ScrollContainer
var _drawers: Array = []
var _race_title: Label
var _race_start_btn: Button
var _forest_btn: Button
var _cap_btns: Dictionary = {}
var _region_btns: Dictionary = {}
var _fly_pad: HBoxContainer
var _race_panel: PanelContainer
var _race_best: Label
var _race_board: Label
var _race_bar: Label
var _god_btns: Dictionary = {}
var _npc_panel: PanelContainer
var _npc_title: Label
var _npc_body: Label
var _npc_speech: Label
var _quest_label: Label
var _quest_btn: Button
var _npc_item: OptionButton
var _fam_label: Label
var _fam_btns: Dictionary = {}
var _npc_id: int = -1
var _offer_panel: PanelContainer
var _offer_label: Label
var _offer_queue: Array = []
var _offer_player: OptionButton
var _offer_item: OptionButton
var _offer_count: SpinBox
var _offer_price: SpinBox
var host_info: String = ""  # آدرس میزبان برای نمایش به بازیکنان دیگر
var _stat_acc: float = 0.0
var _chat_lines: Array = []
var _joy_draw: Control


class JoystickDraw extends Control:
	var view

	func _process(_d: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if view == null or view.mode != "life":
			return
		var base: Vector2 = view.joy_origin if view.joy_active else Vector2(size.x * 0.14, size.y * 0.8)
		var a := 0.5 if view.joy_active else 0.18
		draw_circle(base, 70.0, Color(1, 1, 1, a * 0.35))
		draw_arc(base, 70.0, 0.0, TAU, 40, Color(1, 1, 1, a), 3.0)
		var knob: Vector2 = base + view.joy * 60.0
		draw_circle(knob, 30.0, Color(1, 1, 1, a + 0.15))


func setup(game_client, game_view) -> void:
	client = game_client
	view = game_view
	layer = 10
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.make()
	add_child(root)
	_joy_draw = JoystickDraw.new()
	_joy_draw.view = view
	_joy_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_joy_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_joy_draw)
	_build_top_bar()
	_build_side_buttons()
	_build_palette()
	_build_tools_panel()
	_build_inventory_panel()
	_build_offer_panel()
	_build_info_panel()
	_build_npc_panel()
	_build_furn_panel()
	_build_bp_panel()
	_build_book_panel()
	_build_species_panel()
	_build_arena_panel()
	_build_god_panel()
	_build_civ_panel()
	_build_ai_creator_panel()
	_build_ai_watch_panel()
	_build_minigame()
	_build_race()
	_build_leave_button()
	_build_toasts()
	_build_chat()
	_build_admin_panel()
	_build_space_panel()
	_build_wardrobe_panel()
	_build_shop_panel()
	_build_menu_panel()
	for dp in [_palette, _tools_panel, _inv_panel, _offer_panel, _npc_panel, _furn_panel, _bp_panel, _book_panel, _sp_panel, _arena_panel, _god_panel, _civ_panel, _ai_panel, _aw_panel, _mg_panel, _race_panel, _admin_panel, _space_panel, _wardrobe_panel, _shop_panel, _menu_panel]:
		_dock(dp)
	view.is_over_ui = Callable(self, "is_over_ui")
	view.building_tapped.connect(_on_building_tapped)
	view.npc_tapped.connect(_on_npc_tapped)
	view.rocket_tapped.connect(func():
		if _space_btn.visible:
			_space_panel.visible = true
		else:
			Sfx.play(self, "error")
			toast(Loc.t("msg_rocket_locked"), Color("ff9a8a")))
	view.rocket_far.connect(func(): toast(Loc.t("msg_rocket_far"), Color("e8c870")))
	client.inventory_changed.connect(_fill_npc)
	view.ghost_changed.connect(_on_ghost_changed)
	view.mode_changed.connect(_on_mode_changed)
	view.tool_changed.connect(_refresh_tools)
	view.perspective_changed.connect(_update_view_btn)
	_update_view_btn()
	client.offer_received.connect(_on_offer)
	client.inventory_changed.connect(func():
		_refresh_inventory()
		_refresh_tools())
	client.money_changed.connect(func(_m): _refresh_stats())
	client.notice.connect(_on_notice)
	client.blueprints_changed.connect(_fill_bp_list)
	client.book_changed.connect(_fill_book)
	client.species_changed.connect(_fill_species)
	client.book_changed.connect(_fill_npc)
	client.arenas_changed.connect(_fill_arena_list)
	client.arenas_changed.connect(func():
		if not _arena_tip_shown:
			_arena_tip_shown = true
			toast(Loc.t("arena_tip"), Color("ffd24a")))
	client.blueprint_loaded.connect(_on_bp_loaded)
	client.inside_changed.connect(_on_inside_changed)
	client.mine_changed.connect(_on_mine_changed)
	client.energy_changed.connect(_refresh_stats)
	client.vitals_changed.connect(_refresh_stats)
	client.job_changed.connect(func(): if _info.visible and _info_id >= 0: _fill_info(_info_id))
	client.chat_received.connect(_on_chat)
	client.role_changed.connect(func(_r): _refresh_role())
	client.player_joined.connect(func(n): toast(Loc.fmt("msg_joined", [n])); Sfx.play(self, "notify"))
	client.player_left.connect(func(n): toast(Loc.fmt("msg_left", [n])))
	client.audit_received.connect(_on_audit)
	root.resized.connect(_layout)
	_layout()
	_refresh_stats()
	_refresh_role()
	_refresh_inventory()
	_refresh_tools()


func _layout() -> void:
	var s: Vector2 = root.size
	view.joy_zone = Rect2(0, s.y * 0.4, s.x * 0.45, s.y * 0.6)
	_refit_drawers()


## پنل بزرگ را کنار ستون دکمه‌ها (سمت راست، زیر نوار بالا) می‌چسباند و در صورت بلند بودن اسکرول می‌دهد؛
## وسط صفحه و جوی‌استیک آزاد می‌مانند.
func _dock(p: PanelContainer) -> void:
	var kids := p.get_children()
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var wrap := VBoxContainer.new()
	wrap.layout_direction = Control.LAYOUT_DIRECTION_RTL if Loc.lang == "fa" else Control.LAYOUT_DIRECTION_LTR
	for k in kids:
		p.remove_child(k)
		wrap.add_child(k)
	sc.add_child(wrap)
	p.add_child(sc)
	p.layout_direction = Control.LAYOUT_DIRECTION_LTR
	p.anchor_left = 1.0
	p.anchor_right = 1.0
	p.anchor_top = 0.0
	p.anchor_bottom = 0.0
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_END
	p.offset_right = -(SIDE_W + 24.0)
	p.offset_left = p.offset_right
	p.offset_top = TOP_H
	p.offset_bottom = TOP_H
	_drawers.append({"panel": p, "scroll": sc, "wrap": wrap})
	wrap.minimum_size_changed.connect(_refit_drawers)
	p.visibility_changed.connect(_refit_drawers)


func _refit_drawers() -> void:
	if root == null:
		return
	var avail: float = maxf(160.0, root.size.y - TOP_H - 12.0)
	var max_w: float = maxf(200.0, root.size.x - SIDE_W - 48.0)
	for d in _drawers:
		var sc: ScrollContainer = d["scroll"]
		var wrap: Control = d["wrap"]
		if not is_instance_valid(sc) or not is_instance_valid(wrap):
			continue
		var m: Vector2 = wrap.get_combined_minimum_size()
		sc.custom_minimum_size = Vector2(minf(minf(m.x + 14.0, max_w), 440.0), minf(m.y, avail))


func is_over_ui(p: Vector2) -> bool:
	for c in _interactive:
		if is_instance_valid(c) and c.is_visible_in_tree() and c.get_global_rect().has_point(p):
			return true
	return false


func _place(c: Control, ax: float, ay: float, mx: float = 12.0, my: float = 12.0) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.grow_horizontal = Control.GROW_DIRECTION_END if ax < 0.25 else (Control.GROW_DIRECTION_BEGIN if ax > 0.75 else Control.GROW_DIRECTION_BOTH)
	c.grow_vertical = Control.GROW_DIRECTION_END if ay < 0.25 else (Control.GROW_DIRECTION_BEGIN if ay > 0.75 else Control.GROW_DIRECTION_BOTH)
	var ox := mx if ax < 0.25 else (-mx if ax > 0.75 else 0.0)
	var oy := my if ay < 0.25 else (-my if ay > 0.75 else 0.0)
	c.offset_left = ox
	c.offset_right = ox
	c.offset_top = oy
	c.offset_bottom = oy


func _panel(ax: float, ay: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.layout_direction = Control.LAYOUT_DIRECTION_RTL if Loc.lang == "fa" else Control.LAYOUT_DIRECTION_LTR
	root.add_child(p)
	# در حالت راست‌به‌چپ (فارسی) Godot مستطیل پنل را آینه می‌کند؛ لنگر را برعکس می‌دهیم تا جای دیداری درست بماند.
	_place(p, (1.0 - ax) if Loc.lang == "fa" else ax, ay)
	_interactive.append(p)
	return p


func _label(text: String, size: int = 24, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


# ---------------- ساخت اجزا ----------------

func _build_top_bar() -> void:
	var p := _panel(0.0, 0.0)
	p.anchor_left = 0.0
	p.anchor_right = 1.0
	p.offset_left = 12
	p.offset_right = -12
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 28)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(h)
	_money = _label("", 26, Color("ffd24a"))
	_clock = _label("", 24)
	_price = _label("", 22, Color("c8f08a"))
	_online = _label("", 22)
	_role = _label("", 20, Color("9ad0ff"))
	for l in [_money, _clock, _price, _online, _role]:
		h.add_child(l)


const SIDE_BTN := Vector2(150, 50)
const SIDE_W := 2.0 * 150.0 + 8.0 + 14.0   # دو ستون + فاصله + نوار اسکرول
const TOP_H := 84.0


func _build_side_buttons() -> void:
	# دکمه‌ها دو ستونه زیر نوار بالا و قابل اسکرول‌اند تا هیچ‌وقت از صفحه بیرون نزنند یا روی هم نیفتند.
	_side_scroll = ScrollContainer.new()
	_side_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_side_scroll.layout_direction = Control.LAYOUT_DIRECTION_LTR
	root.add_child(_side_scroll)
	_side_scroll.anchor_left = 1.0
	_side_scroll.anchor_right = 1.0
	_side_scroll.anchor_top = 0.0
	_side_scroll.anchor_bottom = 1.0
	_side_scroll.offset_left = -(SIDE_W + 12.0)
	_side_scroll.offset_right = -12.0
	_side_scroll.offset_top = TOP_H
	_side_scroll.offset_bottom = -12.0
	_interactive.append(_side_scroll)
	var v := GridContainer.new()
	v.columns = 2
	v.add_theme_constant_override("h_separation", 8)
	v.add_theme_constant_override("v_separation", 8)
	_side_scroll.add_child(v)
	_mode_btn = UiTheme.button("", SIDE_BTN)
	_mode_btn.pressed.connect(func(): Sfx.play(self, "click"); view.toggle_mode())
	_build_btn = UiTheme.button(Loc.t("build"), SIDE_BTN)
	_build_btn.pressed.connect(_toggle_build)
	_view_btn = UiTheme.button("", SIDE_BTN)
	_view_btn.pressed.connect(func():
		Sfx.play(self, "click")
		view.set_first_person(not view.first_person))
	_tools_btn = UiTheme.button(Loc.t("tools"), SIDE_BTN)
	_tools_btn.pressed.connect(_toggle_tools)
	_inv_btn = UiTheme.button(Loc.t("inventory"), SIDE_BTN)
	_inv_btn.pressed.connect(func():
		Sfx.play(self, "click")
		_inv_panel.visible = not _inv_panel.visible
		_refresh_offer_players())
	var chat_btn := UiTheme.button(Loc.t("chat"), SIDE_BTN)
	chat_btn.pressed.connect(_toggle_chat)
	_admin_btn = UiTheme.button(Loc.t("admin"), SIDE_BTN)
	_admin_btn.pressed.connect(func():
		_admin_panel.visible = not _admin_panel.visible
		if _forest_btn != null:
			_forest_btn.button_pressed = client.forest_growth)
	_space_btn = UiTheme.button(Loc.t("space_btn"), SIDE_BTN)
	_space_btn.pressed.connect(func():
		Sfx.play(self, "click")
		_space_panel.visible = not _space_panel.visible)
	var menu_btn := UiTheme.button(Loc.t("menu"), SIDE_BTN)
	menu_btn.pressed.connect(func(): _menu_panel.visible = not _menu_panel.visible)
	_god_btn = UiTheme.button(Loc.t("god_tools"), SIDE_BTN)
	_god_btn.pressed.connect(_toggle_god)
	_ai_btn = UiTheme.button(Loc.t("ai_chars_btn"), SIDE_BTN)
	_ai_btn.pressed.connect(_toggle_ai_watch)
	_mg_btn = UiTheme.button(Loc.t("minigame"), SIDE_BTN)
	_mg_btn.pressed.connect(func(): Sfx.play(self, "click"); _mg_panel.visible = not _mg_panel.visible; _refresh_minigame())
	_arena_btn = UiTheme.button(Loc.t("arenas"), SIDE_BTN)
	_arena_btn.pressed.connect(func():
		Sfx.play(self, "click")
		_arena_panel.visible = not _arena_panel.visible
		if _arena_panel.visible:
			client.arena_op("list"))
	_race_btn = UiTheme.button(Loc.t("race"), SIDE_BTN)
	_race_btn.pressed.connect(func(): Sfx.play(self, "click"); _race_panel.visible = not _race_panel.visible; _refresh_race())
	_fly_btn = UiTheme.button(Loc.t("fly"), SIDE_BTN)
	_fly_btn.pressed.connect(func():
		Sfx.play(self, "click")
		if not view.flying and not view.can_fly():
			toast(Loc.t("msg_fly_creative_only") if not client.creative else Loc.t("msg_fly_busy"))
			return
		view.toggle_flight())
	_boat_btn = UiTheme.button(Loc.t("boat"), SIDE_BTN)
	_boat_btn.pressed.connect(func(): Sfx.play(self, "click"); client.toggle_boat())
	_horse_btn = UiTheme.button(Loc.t("horse"), SIDE_BTN)
	_horse_btn.pressed.connect(func(): Sfx.play(self, "click"); client.toggle_horse())
	client.horse_changed.connect(_on_horse_changed)
	_train_btn = UiTheme.button(Loc.t("train"), SIDE_BTN)
	_train_btn.pressed.connect(func(): Sfx.play(self, "click"); client.toggle_train())
	client.train_changed.connect(_on_train_changed)
	_missile_btn = UiTheme.button(Loc.t("missile"), SIDE_BTN)
	_missile_btn.pressed.connect(func(): Sfx.play(self, "click"); client.fire_missile())
	_missile_btn.visible = false
	client.wild_changed.connect(_refresh_missile_btn)
	_car_btn = UiTheme.button(Loc.t("car"), SIDE_BTN)
	_car_btn.pressed.connect(func(): Sfx.play(self, "click"); client.toggle_car())
	client.car_changed.connect(_on_car_changed)
	_book_btn = UiTheme.button(Loc.t("book"), SIDE_BTN)
	_book_btn.pressed.connect(func():
		Sfx.play(self, "click")
		_book_panel.visible = not _book_panel.visible
		if _book_panel.visible:
			client.request_book())
	_fish_btn = UiTheme.button(Loc.t("fish"), SIDE_BTN)
	_fish_btn.pressed.connect(func(): client.fish())
	_hunt_btn = UiTheme.button(Loc.t("hunt"), SIDE_BTN)
	_hunt_btn.pressed.connect(func(): client.hunt())
	client.boat_changed.connect(_on_boat_changed)
	_fly_pad = HBoxContainer.new()
	_fly_pad.add_theme_constant_override("separation", 12)
	_fly_pad.visible = false
	root.add_child(_fly_pad)
	_place(_fly_pad, 1.0, 1.0, SIDE_W + 28.0, 40.0)   # کنار ستون دکمه‌ها، نه روی آن
	for dirn in [1.0, -1.0]:
		var ab := UiTheme.button("▲" if dirn > 0.0 else "▼", Vector2(96, 96))
		ab.button_down.connect(func(): view.fly_vert = dirn)
		ab.button_up.connect(func(): view.fly_vert = 0.0)
		_fly_pad.add_child(ab)
		_interactive.append(ab)
	_jump_btn = UiTheme.button(Loc.t("jump"), Vector2(120, 96))
	_jump_btn.add_theme_font_size_override("font_size", 22)
	_jump_btn.visible = false
	_jump_btn.button_down.connect(func(): view.try_hop())
	root.add_child(_jump_btn)
	_place(_jump_btn, 1.0, 1.0, SIDE_W + 28.0, 40.0)   # پرش روی دکمهٔ «پرواز» می‌افتاد؛ حالا کنار ستون است
	_interactive.append(_jump_btn)
	view.fly_changed.connect(func(on: bool): _fly_btn.text = Loc.t("land") if on else Loc.t("fly"); _fly_pad.visible = on)
	for b in [_mode_btn, _view_btn, _build_btn, _tools_btn, _inv_btn, chat_btn, _admin_btn, _space_btn, _god_btn, _ai_btn, _mg_btn, _arena_btn, _race_btn, _book_btn, _boat_btn, _horse_btn, _train_btn, _missile_btn, _car_btn, _fish_btn, _hunt_btn, _fly_btn, menu_btn]:
		b.add_theme_font_size_override("font_size", 19)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(b)
		_interactive.append(b)
	_update_mode_btn()


func _build_palette() -> void:
	_palette = _panel(0.5, 1.0)
	_palette.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_palette.add_child(v)
	_hint = _label(Loc.t("tap_to_place"), 20, Color("d6e4ff"))
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.custom_minimum_size = Vector2(340, 0)
	v.add_child(_hint)
	# بعد از انتخاب یک نوع، شبکهٔ انتخاب جمع می‌شود تا ساختمان پیش‌نمایش در صحنه پشت پنجره نماند.
	_palette_more = UiTheme.button("▾ " + Loc.t("build_other_type"), Vector2(0, 52))
	_palette_more.visible = false
	_palette_more.pressed.connect(func():
		_palette_grid.visible = true
		_palette_more.visible = false)
	v.add_child(_palette_more)
	var row := GridContainer.new()
	_palette_grid = row
	row.columns = 3
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	v.add_child(row)
	for t in TYPES:
		var cost := int(FWConst.BUILDING_TYPES[t]["cost"])
		var b := UiTheme.button("%s\n%s" % [Loc.t("type_" + t), Loc.digits(str(cost))], Vector2(108, 66))
		b.add_theme_font_size_override("font_size", 20)
		b.toggle_mode = true
		b.pressed.connect(func(): _select_type(t, true))
		row.add_child(b)
		_type_btns[t] = b
	# جابه‌جایی دقیق پیش‌نمایش با لمس‌های مطمئن: چهار جهت (نسبت به دوربین) و «جلوی من».
	var nrow := HBoxContainer.new()
	nrow.add_theme_constant_override("separation", 6)
	v.add_child(nrow)
	for nd in [["◀", Vector2(-1, 0)], ["▲", Vector2(0, 1)], ["▼", Vector2(0, -1)], ["▶", Vector2(1, 0)]]:
		var nb := UiTheme.button(str(nd[0]), Vector2(0, 56))
		nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nv: Vector2 = nd[1]
		nb.pressed.connect(func():
			Sfx.play(self, "click")
			view.nudge_ghost(nv))
		nrow.add_child(nb)
	var here := UiTheme.button("📍 " + Loc.t("build_here"), Vector2(0, 52))
	here.pressed.connect(func():
		Sfx.play(self, "click")
		view.ghost_to_front())
	v.add_child(here)
	var hold := _label(Loc.t("build_hold_hint"), 15, Color("aab6c8"))
	hold.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hold.custom_minimum_size = Vector2(340, 0)
	v.add_child(hold)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	v.add_child(row2)
	_confirm_btn = UiTheme.button("✓ " + Loc.t("confirm"), Vector2(0, 64))
	_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_btn.pressed.connect(func(): view.confirm_build())
	var cancel := UiTheme.button("✕ " + Loc.t("cancel"), Vector2(0, 64))
	cancel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel.pressed.connect(_toggle_build)
	row2.add_child(_confirm_btn)
	row2.add_child(cancel)


func _build_tools_panel() -> void:
	# ستون کوچک ابزارها و رنگ‌ها در لبهٔ چپ (زمین بازی دیده می‌شود)
	_tools_panel = _panel(0.0, 0.34)
	_tools_panel.visible = false
	_tools_panel.modulate = Color(1, 1, 1, 0.94)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	_tools_panel.add_child(hb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	hb.add_child(col)
	for t in FWConst.TOOLS:
		var tb := UiTheme.button(Loc.t("tool_" + t), Vector2(92, 46))
		tb.add_theme_font_size_override("font_size", 19)
		tb.toggle_mode = true
		tb.pressed.connect(func():
			Sfx.play(self, "click")
			view.set_tool(t))
		col.add_child(tb)
		_tool_btns[t] = tb
	var close := UiTheme.button("✕", Vector2(92, 40))
	close.pressed.connect(_toggle_tools)
	col.add_child(close)
	_color_row = HBoxContainer.new()
	hb.add_child(_color_row)
	var cg := GridContainer.new()
	cg.columns = 2
	cg.add_theme_constant_override("h_separation", 4)
	cg.add_theme_constant_override("v_separation", 4)
	_color_row.add_child(cg)
	for i in range(FWConst.COLOR_COUNT):
		var cb := Button.new()
		cb.custom_minimum_size = Vector2(40, 34)
		cb.focus_mode = Control.FOCUS_NONE
		cb.toggle_mode = true
		var c: Color = BlockView.TINTS[i]
		if i == 0:
			cb.text = "∅"
			c = Color(0.35, 0.38, 0.45)
		for st in ["normal", "hover", "disabled", "focus"]:
			cb.add_theme_stylebox_override(st, UiTheme.box(c, 8, Color(1, 1, 1, 0.25), 2))
		cb.add_theme_stylebox_override("pressed", UiTheme.box(c, 8, UiTheme.ACCENT, 4))
		cb.pressed.connect(func():
			Sfx.play(self, "click")
			view.set_paint_color(i))
		cg.add_child(cb)
		_color_btns.append(cb)

	# نوار کوچک پایین: راهنما + انتخاب بلوک (قابل اسکرول افقی)
	_hint_panel = _panel(0.5, 1.0)
	_hint_panel.visible = false
	_hint_panel.modulate = Color(1, 1, 1, 0.94)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_hint_panel.add_child(v)
	_tool_hint = _label("", 17, Color("d6e4ff"))
	_tool_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tool_hint.custom_minimum_size = Vector2(620, 0)
	v.add_child(_tool_hint)
	_block_box = VBoxContainer.new()
	v.add_child(_block_box)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(620, 66)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_block_box.add_child(sc)
	var msc := ScrollContainer.new()
	msc.custom_minimum_size = Vector2(620, 50)
	msc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_block_box.add_child(msc)
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 5)
	msc.add_child(mrow)
	for m in FWConst.BUILD_MODES:
		var mb := UiTheme.button(Loc.t("mode_" + m), Vector2(96, 44))
		mb.add_theme_font_size_override("font_size", 16)
		mb.toggle_mode = true
		mb.pressed.connect(func():
			Sfx.play(self, "click")
			view.set_build_mode(m))
		mrow.add_child(mb)
		_mode_btns[m] = mb
	var ub := UiTheme.button(Loc.t("btn_undo"), Vector2(96, 44))
	ub.add_theme_font_size_override("font_size", 16)
	ub.pressed.connect(func():
		Sfx.play(self, "click")
		view.undo_build())
	mrow.add_child(ub)
	var rb := UiTheme.button(Loc.t("btn_rotate"), Vector2(96, 44))
	rb.add_theme_font_size_override("font_size", 16)
	rb.pressed.connect(func():
		Sfx.play(self, "click")
		view.rotate_clipboard())
	mrow.add_child(rb)
	var lb := UiTheme.button(Loc.t("btn_library"), Vector2(110, 44))
	lb.add_theme_font_size_override("font_size", 16)
	lb.pressed.connect(func():
		Sfx.play(self, "click")
		_bp_panel.visible = not _bp_panel.visible
		if _bp_panel.visible:
			client.bp_op("list"))
	mrow.add_child(lb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	sc.add_child(row)
	for t in FWConst.BLOCK_ORDER:
		var b := UiTheme.button("", Vector2(86, 56))
		b.add_theme_font_size_override("font_size", 16)
		b.toggle_mode = true
		b.pressed.connect(func():
			Sfx.play(self, "click")
			view.set_block_type(t))
		row.add_child(b)
		_block_btns[t] = b


func _set_tools_visible(on: bool) -> void:
	_tools_panel.visible = on
	_hint_panel.visible = on


func _affordable(type: String) -> int:
	var cost: Dictionary = FWConst.BLOCK_TYPES[type]["cost"]
	if client.creative:
		return 999
	var n := 1 << 30
	for item in cost:
		n = mini(n, client.item_count(str(item)) / int(cost[item]))
	return n


func _refresh_tools() -> void:
	if _tools_panel == null:
		return
	for t in _tool_btns:
		_tool_btns[t].button_pressed = (t == view.tool)
	var hint := Loc.t("hint_" + view.tool)
	if view.tool == "hammer":
		var parts: Array = []
		var cost: Dictionary = FWConst.BLOCK_TYPES[view.block_type]["cost"]
		for item in cost:
			parts.append("%s %s" % [Loc.digits(str(cost[item])), Loc.t("item_" + str(item))])
		hint = "%s: %s  |  %s" % [Loc.t("block_" + view.block_type), " + ".join(parts), Loc.t("hold_remove")]
		if view.build_mode != "single":
			hint = Loc.t("hint_mode_" + view.build_mode)
			if view.region_has_a:
				hint += "  ←  " + Loc.t("msg_corner_set")
	_tool_hint.text = hint
	_hint_panel.visible = _tools_panel.visible
	_block_box.visible = view.tool == "hammer"
	_color_row.visible = view.tool == "hammer" or view.tool == "brush"
	for m in _mode_btns:
		_mode_btns[m].button_pressed = (m == view.build_mode)
	for t in _block_btns:
		var b: Button = _block_btns[t]
		b.text = "%s\n×%s" % [Loc.t("block_" + t), Loc.digits(str(_affordable(t)))]
		b.button_pressed = (t == view.block_type)
	for i in range(_color_btns.size()):
		_color_btns[i].button_pressed = (i == view.paint_color)


## آزمایشی (--panel tools|inv|menu|race|mg): پنل را برای عکس باز می‌کند.
func debug_open_panel(name: String) -> void:
	match name:
		"tools": _toggle_tools()
		"inv": _inv_panel.visible = true
		"menu": _menu_panel.visible = true
		"race": _race_panel.visible = true
		"mg": _mg_panel.visible = true
		"admin": _admin_panel.visible = true
	_refit_drawers()


func _toggle_tools() -> void:
	if view.inside_id > 0 or client.mine_id != "" or view.mode != "life":
		return
	Sfx.play(self, "click")
	var on := not _tools_panel.visible
	_set_tools_visible(on)
	if on:
		_palette.visible = false
		_info.visible = false
		view.set_build_type("")
		view.set_tool("axe")
	else:
		view.set_tool("hand")
	_refresh_tools()


func _build_inventory_panel() -> void:
	_inv_panel = _panel(0.5, 0.5)
	_inv_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(540, 0)
	_inv_panel.add_child(v)
	v.add_child(_label(Loc.t("inv_title"), 28, Color("ffd24a")))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 210)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 6)
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(rows)
	for item in FWConst.ITEM_ORDER:
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 8)
		rows.add_child(r)
		var nm := _label(Loc.t("item_" + item), 22)
		nm.custom_minimum_size = Vector2(70, 0)
		nm.add_theme_font_size_override("font_size", 20)
		var cnt := _label("", 24, Color("ffd24a"))
		cnt.custom_minimum_size = Vector2(52, 0)
		var pr := _label("", 18, Color("c8f08a"))
		pr.custom_minimum_size = Vector2(120, 0)
		pr.add_theme_font_size_override("font_size", 16)
		var s1 := UiTheme.button(Loc.t("sell_one"), Vector2(76, 48))
		s1.pressed.connect(func(): client.trade(item, 1, false))
		var sa := UiTheme.button(Loc.t("sell_all"), Vector2(92, 48))
		sa.pressed.connect(func():
			var n: int = client.item_count(item)
			if n > 0:
				client.trade(item, mini(n, 500), false))
		var by := UiTheme.button(Loc.t("buy_one"), Vector2(76, 48))
		by.pressed.connect(func(): client.trade(item, 1, true))
		for c in [nm, cnt, pr, s1, sa, by]:
			if c is Button:
				c.add_theme_font_size_override("font_size", 18)
			r.add_child(c)
		_inv_rows[item] = {"count": cnt, "price": pr}
	_craft_title = _label(Loc.t("craft_title"), 22, Color("9ad0ff"))
	v.add_child(_craft_title)
	var crow := HFlowContainer.new()
	crow.add_theme_constant_override("h_separation", 8)
	crow.add_theme_constant_override("v_separation", 8)
	v.add_child(crow)
	for recipe in FWConst.RECIPES:
		var cb := UiTheme.button(Loc.t("craft_" + recipe), Vector2(0, 56))
		cb.custom_minimum_size = Vector2(200, 52)
		cb.add_theme_font_size_override("font_size", 17)
		cb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cb.pressed.connect(func(): client.craft(recipe, 1))
		crow.add_child(cb)
	v.add_child(_label(Loc.t("eat_title"), 22, Color("9ad0ff")))
	var erow := HFlowContainer.new()
	erow.add_theme_constant_override("h_separation", 8)
	erow.add_theme_constant_override("v_separation", 8)
	v.add_child(erow)
	for food in FWConst.FOOD_ORDER:
		var eb := UiTheme.button(Loc.t("eat_" + food), Vector2(0, 56))
		eb.custom_minimum_size = Vector2(170, 52)
		eb.add_theme_font_size_override("font_size", 17)
		eb.pressed.connect(func(): client.eat(food))
		erow.add_child(eb)
	v.add_child(_label(Loc.t("offer_title"), 22, Color("9ad0ff")))
	var orow := HFlowContainer.new()
	orow.add_theme_constant_override("h_separation", 6)
	orow.add_theme_constant_override("v_separation", 6)
	v.add_child(orow)
	_offer_player = OptionButton.new()
	_offer_player.custom_minimum_size = Vector2(170, 48)
	_offer_item = OptionButton.new()
	_offer_item.custom_minimum_size = Vector2(110, 48)
	for it in FWConst.ITEM_ORDER:
		_offer_item.add_item(Loc.t("item_" + it))
	_offer_count = SpinBox.new()
	_offer_count.min_value = 1
	_offer_count.max_value = 500
	_offer_count.value = 1
	_offer_count.prefix = Loc.t("offer_count") + " "
	_offer_price = SpinBox.new()
	_offer_price.min_value = 0
	_offer_price.max_value = FWConst.OFFER_MAX_PRICE
	_offer_price.value = 10
	_offer_price.prefix = Loc.t("offer_price") + " "
	var osend := UiTheme.button(Loc.t("offer_send"), Vector2(150, 48))
	osend.pressed.connect(_send_offer)
	for c in [_offer_player, _offer_item, _offer_count, _offer_price, osend]:
		orow.add_child(c)
	var close := UiTheme.button(Loc.t("back"), Vector2(0, 56))
	close.pressed.connect(func(): _inv_panel.visible = false)
	v.add_child(close)


## پنل کوله را باز می‌کند و مستقیم به بخش «ساخت مواد» (سلاح و زره) می‌رود.
func _focus_craft() -> void:
	_inv_panel.visible = true
	_refresh_offer_players()
	await get_tree().process_frame
	await get_tree().process_frame
	for d in _drawers:
		if d["panel"] == _inv_panel and is_instance_valid(d["scroll"]) and is_instance_valid(_craft_title):
			(d["scroll"] as ScrollContainer).ensure_control_visible(_craft_title)


func _refresh_inventory() -> void:
	if _inv_panel == null:
		return
	for item in _inv_rows:
		var buy_p := int(ceil(float(FWConst.ITEMS[item]) * FWConst.BUY_MARKUP))
		_inv_rows[item]["count"].text = Loc.digits(str(client.item_count(item)))
		_inv_rows[item]["price"].text = Loc.fmt("price_fmt", [Loc.digits(str(int(client.sell_prices.get(item, 0)))), Loc.digits(str(buy_p))])


func _refresh_offer_players() -> void:
	var keep: String = _offer_player.get_item_text(_offer_player.selected) if _offer_player.item_count > 0 and _offer_player.selected >= 0 else ""
	_offer_player.clear()
	for n in client.players:
		if n != client.my_name:
			_offer_player.add_item(str(n))
	if _offer_player.item_count == 0:
		_offer_player.add_item(Loc.t("offer_no_players"))
		_offer_player.disabled = true
	else:
		_offer_player.disabled = false
		for i in range(_offer_player.item_count):
			if _offer_player.get_item_text(i) == keep:
				_offer_player.select(i)


func _send_offer() -> void:
	if _offer_player.disabled or _offer_player.item_count == 0:
		return
	Sfx.play(self, "click")
	client.offer(_offer_player.get_item_text(_offer_player.selected), str(FWConst.ITEM_ORDER[_offer_item.selected]), int(_offer_count.value), int(_offer_price.value))


func _build_offer_panel() -> void:
	_offer_panel = _panel(0.5, 0.0)
	_offer_panel.visible = false
	_offer_panel.offset_top = 84
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_offer_panel.add_child(v)
	_offer_label = _label("", 22, Color("ffe9a6"))
	_offer_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_offer_label.custom_minimum_size = Vector2(560, 0)
	v.add_child(_offer_label)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	var yes := UiTheme.button(Loc.t("offer_accept"), Vector2(0, 54))
	yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	yes.pressed.connect(func(): _answer_offer(true))
	var no := UiTheme.button(Loc.t("offer_decline"), Vector2(0, 54))
	no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	no.pressed.connect(func(): _answer_offer(false))
	h.add_child(yes)
	h.add_child(no)


func _on_offer(data: Dictionary) -> void:
	_offer_queue.append(data)
	Sfx.play(self, "notify")
	_show_offer()
	var id: int = int(data["id"])
	get_tree().create_timer(FWConst.OFFER_TTL).timeout.connect(func():
		for i in range(_offer_queue.size()):
			if int(_offer_queue[i]["id"]) == id:
				_offer_queue.remove_at(i)
				break
		_show_offer())


func _show_offer() -> void:
	if _offer_queue.is_empty():
		_offer_panel.visible = false
		return
	var o: Dictionary = _offer_queue[0]
	_offer_label.text = Loc.fmt("offer_incoming", [str(o["from"]), Loc.digits(str(o["n"])), Loc.t("item_" + str(o["item"])), Loc.digits(str(o["price"]))])
	_offer_panel.visible = true


func _answer_offer(accept: bool) -> void:
	if _offer_queue.is_empty():
		return
	Sfx.play(self, "click")
	var o: Dictionary = _offer_queue.pop_front()
	client.answer_offer(int(o["id"]), accept)
	_show_offer()


func _build_info_panel() -> void:
	_info = _panel(0.5, 1.0)
	_info.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_info.add_child(v)
	_info_title = _label("", 28, Color("ffd24a"))
	_info_body = _label("", 22)
	v.add_child(_info_title)
	v.add_child(_info_body)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_info_collect = UiTheme.button(Loc.t("collect"), Vector2(190, 64))
	_info_collect.pressed.connect(func(): client.collect(_info_id))
	_info_demolish = UiTheme.button(Loc.t("demolish"), Vector2(150, 64))
	_info_demolish.pressed.connect(func(): client.remove(_info_id); _info.visible = false)
	var close := UiTheme.button("✕", Vector2(64, 64))
	close.pressed.connect(func(): _info.visible = false)
	row.add_child(_info_collect)
	row.add_child(_info_demolish)
	row.add_child(close)
	_info_enter = UiTheme.button(Loc.t("enter"), Vector2(0, 64))
	_info_enter.pressed.connect(func():
		client.enter_building(_info_id)
		_info.visible = false)
	v.add_child(_info_enter)
	_info_job = UiTheme.button(Loc.t("job_take"), Vector2(0, 64))
	_info_job.pressed.connect(func(): client.set_job(0 if client.job_id == _info_id else _info_id))
	v.add_child(_info_job)
	_info_upgrade = UiTheme.button("", Vector2(0, 64))
	_info_upgrade.pressed.connect(func(): client.ride_upgrade(_info_id))
	v.add_child(_info_upgrade)


func _build_god_panel() -> void:
	_god_panel = _panel(0.5, 1.0)
	_god_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_god_panel.add_child(v)
	v.add_child(_label(Loc.t("god_hint"), 22, Color("d6e4ff")))
	var row := GridContainer.new()
	row.columns = 3
	row.add_theme_constant_override("h_separation", 8)
	row.add_theme_constant_override("v_separation", 8)
	v.add_child(row)
	for k in FWConst.GOD_STATIC + FWConst.GOD_ANIMALS.keys() + [FWConst.GOD_HUMAN] + FWConst.GOD_SHAPES + FWConst.GOD_POWERS + ["remove"]:
		var b := UiTheme.button(Loc.t("god_" + str(k)), Vector2(120, 70))
		b.add_theme_font_size_override("font_size", 22)
		b.toggle_mode = true
		b.pressed.connect(func(): _select_god(str(k)))
		row.add_child(b)
		_god_btns[str(k)] = b
	var civ_open := UiTheme.button(Loc.t("civ_open"), Vector2(0, 60))
	civ_open.pressed.connect(_toggle_civ)
	v.add_child(civ_open)
	# شخصیت‌های هوشمند مستقل (پروتکل ۵۴): پنج تیپ؛ سرور فقط به مدیر یا جهان خلاقانه اجازه می‌دهد.
	v.add_child(_label(Loc.t("ai_spawn_title"), 20, Color("d6e4ff")))
	var arow := GridContainer.new()
	arow.columns = 3
	arow.add_theme_constant_override("h_separation", 8)
	arow.add_theme_constant_override("v_separation", 8)
	v.add_child(arow)
	for arch in ["schemer", "rival", "mystery", "trader", "warlord"]:
		var ab := UiTheme.button(Loc.t("ai_arch_" + arch), Vector2(120, 60))
		ab.add_theme_font_size_override("font_size", 20)
		ab.pressed.connect(func(): client.ai_spawn(arch))
		arow.add_child(ab)
	var ai_open := UiTheme.button(Loc.t("ai_creator_open"), Vector2(0, 60))
	ai_open.pressed.connect(func(): _open_ai_creator(-1))
	v.add_child(ai_open)


# ---------------- مشاهدهٔ شخصیت‌های مستقل (پروتکل ۵۶) ----------------
func _build_ai_watch_panel() -> void:
	_aw_panel = _panel(0.5, 1.0)
	_aw_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_aw_panel.add_child(v)
	v.add_child(_label(Loc.t("ai_watch_title"), 26, Color("ffd36a")))
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	v.add_child(top)
	var mk := UiTheme.button(Loc.t("ai_creator_open"), Vector2(0, 56))
	_aw_make_btn = mk
	mk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mk.pressed.connect(func(): _aw_panel.visible = false; _open_ai_creator(-1))
	top.add_child(mk)
	var cl := UiTheme.button(Loc.t("civ_close"), Vector2(0, 56))
	cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cl.pressed.connect(func(): _aw_panel.visible = false; view.follow_npc_id = -1)
	top.add_child(cl)
	_aw_list = VBoxContainer.new()
	_aw_list.add_theme_constant_override("separation", 6)
	v.add_child(_aw_list)
	_aw_feed_box = VBoxContainer.new()
	_aw_feed_box.add_theme_constant_override("separation", 6)
	v.add_child(_aw_feed_box)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 6)
	_aw_feed_box.add_child(trow)
	_aw_marker_btn = UiTheme.button("", Vector2(0, 52))
	_aw_marker_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aw_marker_btn.pressed.connect(func():
		view.ai_markers = not view.ai_markers
		Settings.set_value("ai_markers", view.ai_markers)
		_aw_refresh_toggles())
	trow.add_child(_aw_marker_btn)
	_aw_toast_btn = UiTheme.button("", Vector2(0, 52))
	_aw_toast_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aw_toast_btn.pressed.connect(func():
		_aw_toasts = not _aw_toasts
		Settings.set_value("ai_toasts", _aw_toasts)
		_aw_refresh_toggles())
	trow.add_child(_aw_toast_btn)
	_aw_feed_box.add_child(_label(Loc.t("ai_feed_title"), 20, Color("d6e4ff")))
	_aw_feed_label = _label("", 16, Color("e6eefc"))
	_aw_feed_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aw_feed_label.custom_minimum_size = Vector2(540, 0)
	_aw_feed_box.add_child(_aw_feed_label)
	_aw_toasts = bool(Settings.get_value("ai_toasts", true))
	_aw_refresh_toggles()   # نشانگرها را _refresh_role برای ناظر روشن می‌کند
	_aw_detail = VBoxContainer.new()
	_aw_detail.add_theme_constant_override("separation", 8)
	_aw_detail.visible = false
	v.add_child(_aw_detail)
	_aw_text = _label("", 17, Color("e6eefc"))
	_aw_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aw_text.custom_minimum_size = Vector2(540, 0)
	_aw_detail.add_child(_aw_text)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	_aw_detail.add_child(brow)
	var go := UiTheme.button(Loc.t("ai_goto"), Vector2(0, 56))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aw_go_btn = go
	go.pressed.connect(func(): client.ai_watch("goto", _aw_sel))
	brow.add_child(go)
	_aw_follow_btn = UiTheme.button(Loc.t("ai_follow"), Vector2(0, 56))
	_aw_follow_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_aw_follow_btn.pressed.connect(_aw_toggle_follow)
	brow.add_child(_aw_follow_btn)
	var brow2 := HBoxContainer.new()
	brow2.add_theme_constant_override("separation", 6)
	_aw_detail.add_child(brow2)
	var ed := UiTheme.button(Loc.t("ai_edit_open"), Vector2(0, 56))
	ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ed.pressed.connect(func(): _aw_panel.visible = false; _open_ai_creator(_aw_sel))
	brow2.add_child(ed)
	var back := UiTheme.button(Loc.t("ai_back"), Vector2(0, 56))
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func():
		_aw_sel = -1
		_aw_detail.visible = false
		_aw_list.visible = true
		_aw_feed_box.visible = true
		client.ai_watch("roster"))
	brow2.add_child(back)
	_aw_timer = Timer.new()
	_aw_timer.wait_time = 1.5
	_aw_timer.timeout.connect(_aw_poll)
	add_child(_aw_timer)
	_aw_timer.start()


func _toggle_ai_watch() -> void:
	Sfx.play(self, "click")
	_aw_panel.visible = not _aw_panel.visible
	if _aw_panel.visible:
		_aw_sel = -1
		_aw_detail.visible = false
		_aw_list.visible = true
		_aw_feed_box.visible = true
		_aw_refresh_toggles()
		client.ai_watch("roster")


func _aw_refresh_toggles() -> void:
	_aw_marker_btn.text = "%s: %s" % [Loc.t("ai_markers"), Loc.t("ai_on") if view.ai_markers else Loc.t("ai_off")]
	_aw_toast_btn.text = "%s: %s" % [Loc.t("ai_toasts"), Loc.t("ai_on") if _aw_toasts else Loc.t("ai_off")]
	var lines: Array = []
	for e in _aw_feed:
		lines.append("• " + str(e))
	_aw_feed_label.text = "\n".join(PackedStringArray(lines)) if not lines.is_empty() else Loc.t("ai_feed_none")


func _aw_add_feed(text: String) -> void:
	_aw_feed.push_front("%s %s: %s" % [Loc.t("ai_day"), Loc.digits(str(int(client.world_time / 86400.0) + 1)), text])
	while _aw_feed.size() > AW_FEED_MAX:
		_aw_feed.pop_back()
	if _aw_panel != null and _aw_panel.visible:
		_aw_refresh_toggles()


func _aw_poll() -> void:
	if not _aw_panel.visible:
		return
	if _aw_sel >= 0:
		client.ai_watch("detail", _aw_sel)
	else:
		client.ai_watch("roster")


func _aw_toggle_follow() -> void:
	view.follow_npc_id = -1 if view.follow_npc_id == _aw_sel else _aw_sel
	_aw_refresh_follow_btn()


func _aw_refresh_follow_btn() -> void:
	if _aw_follow_btn != null:
		_aw_follow_btn.text = Loc.t("ai_unfollow") if view.follow_npc_id == _aw_sel and _aw_sel >= 0 else Loc.t("ai_follow")


func _aw_act_text(act: String, type: String) -> String:
	var t := Loc.t("ai_act_" + act)
	if act == "build" and type != "":
		t += " " + Loc.t("type_" + type)
	return t


func _aw_refresh_roster() -> void:
	for c in _aw_list.get_children():
		c.queue_free()
	if _aw_roster.is_empty():
		_aw_list.add_child(_label(Loc.t("ai_watch_none"), 18, Color("d6e4ff")))
	for r in _aw_roster:
		var dist: float = Vector2(float(r["x"]), float(r["z"])).distance_to(Vector2(view.my_pos.x, view.my_pos.z))
		var txt := "%s (%s)\n%s · %s%s" % [str(r["name"]), Loc.t("ai_arch_" + str(r["arch"])), _aw_act_text(str(r["act"]), str(r["type"])), Loc.digits(str(int(dist))), Loc.t("ai_meter")]
		if bool(r["war"]):
			txt += " ⚔"
		var b := UiTheme.button(txt, Vector2(0, 68))
		b.add_theme_font_size_override("font_size", 18)
		var rid: int = int(r["id"])
		b.pressed.connect(func():
			_aw_sel = rid
			_aw_list.visible = false
			_aw_feed_box.visible = false
			_aw_detail.visible = true
			_aw_text.text = "…"
			_aw_refresh_follow_btn()
			client.ai_watch("detail", rid))
		_aw_list.add_child(b)


func _ai_log_line(e: String) -> String:
	var sp := e.find(" ")
	var day := e.substr(1, sp - 1) if sp > 0 and e.begins_with("d") else ""
	var rest := e.substr(sp + 1) if sp > 0 else e
	var parts := rest.split(":")
	var head := parts[0]
	var out := ""
	match head:
		"build", "built", "fortify":
			var ty: String = parts[1] if parts.size() > 1 else ""
			out = Loc.t("ai_log_" + head) + ((" " + Loc.t("type_" + ty)) if ty != "" and Loc.t("type_" + ty) != "type_" + ty else "")
		"fail":
			out = Loc.t("ai_log_fail") + " " + (Loc.t("ai_act_" + parts[1]) if parts.size() > 1 else "")
		"wall":
			out = Loc.t("ai_log_wall") + " " + (Loc.digits(parts[1]) if parts.size() > 1 else "")
		_:
			out = Loc.t("ai_log_" + head)
			if out == "ai_log_" + head:
				out = rest
	return ("%s %s: %s" % [Loc.t("ai_day"), Loc.digits(day), out]) if day != "" else out


func _aw_show_detail(d: Dictionary) -> void:
	if int(d.get("id", -1)) != _aw_sel:
		return
	var L: Array = []
	L.append("%s — %s%s" % [str(d["name"]), Loc.t("ai_arch_" + str(d["arch"])), (" ★" if bool(d.get("custom", false)) else "")])
	L.append("%s: %s" % [Loc.t("ai_now"), _aw_act_text(str(d["act"]), str(d["type"]))])
	L.append("%s: %s" % [Loc.t("ai_pick_life"), Loc.t("ai_life_" + str(d["life"]))])
	if bool(d.get("pub", false)):
		if bool(d["war"]):
			L.append("⚔ %s (%s%%)" % [Loc.t("ai_war"), Loc.digits(str(int(float(d["hp"]) * 100.0)))])
		for r0 in d["rels"]:
			L.append("%s: %s" % [Loc.t("ai_you"), Loc.t("ai_st_" + str(r0["stance"]))])
		L.append(Loc.t("ai_met_note"))
		_aw_text.text = "\n".join(PackedStringArray(L))
		return
	var st: Dictionary = d["stats"]
	L.append("%s: %s | %s: %s | %s: %s | %s: %s" % [Loc.t("ai_s_money"), Loc.digits(str(d["money"])), Loc.t("ai_s_built"), Loc.digits(str(st["built"])), Loc.t("ai_s_gathered"), Loc.digits(str(st["gathered"])), Loc.t("ai_s_failed"), Loc.digits(str(st["failed"]))])
	if bool(d["war"]):
		L.append("⚔ %s: %s (%s%%)" % [Loc.t("ai_war"), ", ".join(PackedStringArray(d["foes"])), Loc.digits(str(int(float(d["hp"]) * 100.0)))])
	var tr: Dictionary = d["traits"]
	var tt: Array = []
	for k in CharPersonality.TRAIT_KEYS:
		tt.append("%s %s%%" % [Loc.t("ai_t_" + k), Loc.digits(str(int(round(float(tr[k]) * 100.0))))])
	L.append(", ".join(PackedStringArray(tt)))
	var gg: Array = []
	for g in d["goals"]:
		gg.append("%s%s (%s)" % [Loc.t("ai_goal_" + str(g["kind"])), (" " + Loc.t("type_" + str(g["type"]))) if str(g["type"]) != "" else "", Loc.digits(str(snappedf(float(g["prio"]), 0.1)))])
	L.append("%s: %s" % [Loc.t("ai_goals"), (" ، ".join(PackedStringArray(gg)) if not gg.is_empty() else "-")])
	var pp: Array = []
	for step in d["plan"]:
		pp.append(_aw_act_text(str(step["t"]), str(step["type"])))
	L.append("%s: %s" % [Loc.t("ai_plan"), (" ← ".join(PackedStringArray(pp)) if not pp.is_empty() else "-")])
	var rr: Array = []
	for r in d["rels"]:
		rr.append("%s: %s" % [(Loc.t("ai_you") if bool(r["me"]) else str(r["who"])), Loc.t("ai_st_" + str(r["stance"]))])
	L.append("%s: %s" % [Loc.t("ai_rels"), (" ، ".join(PackedStringArray(rr)) if not rr.is_empty() else "-")])
	if not (d["allies"] as Array).is_empty():
		L.append("%s: %s" % [Loc.t("ai_allies"), ", ".join(PackedStringArray(d["allies"]))])
	L.append(Loc.t("ai_log_title") + ":")
	var lg: Array = d["log"]
	for i in range(lg.size() - 1, -1, -1):
		L.append("• " + _ai_log_line(str(lg[i])))
	_aw_text.text = "\n".join(PackedStringArray(L))


# ---------------- سازندهٔ شخصیت (پروتکل ۵۵) ----------------
func _build_ai_creator_panel() -> void:
	_ai_panel = _panel(0.5, 1.0)
	_ai_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_ai_panel.add_child(v)
	v.add_child(_label(Loc.t("ai_creator_title"), 26, Color("ffd36a")))
	var hint := _label(Loc.t("ai_creator_hint"), 17, Color("d6e4ff"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(540, 0)
	v.add_child(hint)
	_ai_name = LineEdit.new()
	_ai_name.placeholder_text = Loc.t("ai_name_hint")
	_ai_name.max_length = CharPersonality.NAME_MAX
	_ai_name.custom_minimum_size = Vector2(0, 56)
	v.add_child(_ai_name)
	# انتخاب‌های گزینه‌ای: با هر لمس گزینهٔ بعدی
	for kind in ["arch", "life", "style", "rel"]:
		var b := UiTheme.button("", Vector2(0, 52))
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(func(): _ai_cycle(kind))
		v.add_child(b)
		_ai_pick_btns[kind] = b
	for k in CharPersonality.TRAIT_KEYS:
		var lab := _label("", 18, Color("e6eefc"))
		v.add_child(lab)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 100.0
		sl.step = 5.0
		sl.custom_minimum_size = Vector2(0, 40)
		sl.value_changed.connect(func(_x): _ai_refresh_labels())
		v.add_child(sl)
		_ai_sliders[k] = {"slider": sl, "label": lab}
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_ai_go = UiTheme.button(Loc.t("ai_create_go"), Vector2(0, 60))
	_ai_go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ai_go.pressed.connect(_ai_submit)
	row.add_child(_ai_go)
	var save := UiTheme.button(Loc.t("ai_tpl_save"), Vector2(0, 60))
	save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save.pressed.connect(func(): client.ai_creator("save", _ai_spec()))
	row.add_child(save)
	v.add_child(_label(Loc.t("ai_tpl_title"), 20, Color("d6e4ff")))
	_ai_tpl_box = VBoxContainer.new()
	_ai_tpl_box.add_theme_constant_override("separation", 6)
	v.add_child(_ai_tpl_box)
	var close := UiTheme.button(Loc.t("civ_close"), Vector2(0, 56))
	close.pressed.connect(func(): _ai_panel.visible = false)
	v.add_child(close)
	_ai_set_arch("rival")


func _open_ai_creator(edit_id: int) -> void:
	Sfx.play(self, "click")
	_ai_edit_id = edit_id
	_npc_panel.visible = false
	_god_panel.visible = false
	if edit_id >= 0:
		var tag := ""
		for n in client.npcs:
			if int(n[0]) == edit_id and n.size() > 6:
				tag = str(n[6])
		if tag.begins_with("c:") and CharPersonality.valid(tag.substr(2)):
			_ai_set_arch(tag.substr(2))
	_ai_go.text = Loc.t("ai_edit_go") if edit_id >= 0 else Loc.t("ai_create_go")
	_ai_panel.visible = true
	client.ai_creator("list")


func _ai_set_arch(arch: String) -> void:
	_ai_pick["arch"] = arch
	_ai_pick["life"] = str(CharPersonality.ARCHETYPES[arch]["life"])
	var tr: Dictionary = CharPersonality.ARCHETYPES[arch]["traits"]
	for k in CharPersonality.TRAIT_KEYS:
		(_ai_sliders[k]["slider"] as HSlider).set_value_no_signal(round(float(tr[k]) * 20.0) * 5.0)
	_ai_refresh_labels()


func _ai_cycle(kind: String) -> void:
	Sfx.play(self, "click")
	var opts: Array = {"arch": CharPersonality.ORDER, "life": CharPersonality.LIFE_GOALS, "style": CharPersonality.STYLES, "rel": CharPersonality.RELATIONS}[kind]
	var i: int = opts.find(str(_ai_pick[kind]))
	var nxt: String = str(opts[(i + 1) % opts.size()])
	if kind == "arch":
		if _ai_edit_id >= 0:
			return   # نقش شخصیت موجود عوض نمی‌شود
		_ai_set_arch(nxt)
	else:
		_ai_pick[kind] = nxt
		_ai_refresh_labels()


func _ai_refresh_labels() -> void:
	for kind in _ai_pick_btns:
		(_ai_pick_btns[kind] as Button).text = "%s: %s" % [Loc.t("ai_pick_" + kind), Loc.t("ai_%s_%s" % [kind, str(_ai_pick[kind])])]
	for k in _ai_sliders:
		var sl: HSlider = _ai_sliders[k]["slider"]
		(_ai_sliders[k]["label"] as Label).text = "%s: %s%%" % [Loc.t("ai_t_" + str(k)), Loc.digits(str(int(sl.value)))]


func _ai_spec() -> Dictionary:
	var traits := {}
	for k in CharPersonality.TRAIT_KEYS:
		traits[k] = float((_ai_sliders[k]["slider"] as HSlider).value) / 100.0
	return {"name": _ai_name.text, "arch": _ai_pick["arch"], "life": _ai_pick["life"], "style": _ai_pick["style"],
		"rel": _ai_pick["rel"], "traits": traits}


func _ai_submit() -> void:
	var spec := _ai_spec()
	if _ai_edit_id >= 0:
		spec["npc_id"] = _ai_edit_id
		client.ai_creator("edit", spec)
	else:
		client.ai_creator("create", spec)


func _ai_refresh_templates() -> void:
	if _ai_tpl_box == null:
		return
	for c in _ai_tpl_box.get_children():
		c.queue_free()
	for i in _ai_templates.size():
		var t: Dictionary = _ai_templates[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var use := UiTheme.button("%s (%s)" % [str(t.get("name", "")), Loc.t("ai_arch_" + str(t.get("arch", "rival")))], Vector2(0, 52))
		use.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		use.pressed.connect(func(): client.ai_creator("spawn", {"idx": i}))
		var del := UiTheme.button("✕", Vector2(64, 52))
		del.pressed.connect(func(): client.ai_creator("delete", {"idx": i}))
		row.add_child(use)
		row.add_child(del)
		_ai_tpl_box.add_child(row)


# ---------------- تمدن‌ها و دیپلماسی (پروتکل ۴۵) ----------------
func _build_civ_panel() -> void:
	_civ_panel = _panel(0.5, 1.0)
	_civ_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_civ_panel.add_child(v)
	v.add_child(_label(Loc.t("civ_title"), 26, Color("ffd36a")))
	_civ_list = VBoxContainer.new()
	_civ_list.add_theme_constant_override("separation", 6)
	v.add_child(_civ_list)
	var close := UiTheme.button(Loc.t("civ_close"), Vector2(0, 56))
	close.pressed.connect(func(): _civ_panel.visible = false)
	v.add_child(close)
	client.civ_changed.connect(_refresh_civ)


func _toggle_civ() -> void:
	Sfx.play(self, "click")
	_civ_panel.visible = not _civ_panel.visible
	if _civ_panel.visible:
		_refresh_civ()


func _civ_name(name_idx: int) -> String:
	return Loc.t("kingdom_%d" % clampi(name_idx, 0, 11))


func _refresh_civ() -> void:
	if _civ_panel == null or not _civ_panel.visible:
		return
	for c in _civ_list.get_children():
		_civ_list.remove_child(c)
		c.queue_free()
	var ks: Array = client.civ.get("k", [])
	if ks.is_empty():
		var l := _label(Loc.t("civ_empty"), 22, Color("d6e4ff"))
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(380, 0)
		_civ_list.add_child(l)
	var rel_of := {}
	for r in client.civ.get("rel", []):
		rel_of["%d,%d" % [int(r[0]), int(r[1])]] = int(r[2])
	var nb_of := {}
	for pr in client.civ.get("nb", []):
		nb_of["%d,%d" % [mini(int(pr[0]), int(pr[1])), maxi(int(pr[0]), int(pr[1]))]] = true
	for k in ks:
		var row := HBoxContainer.new()
		var tag := ""
		if int(k[5]) == 1:
			tag += " ☠"
		if int(k[6]) == 1:
			tag += " 🌾✗"
		if k.size() > 8 and int(k[8]) > 0:
			tag += "  ⚔ " + Loc.digits(str(k[8]))
		var area_n := 0
		for t in client.civ.get("terr", []):
			if int(t[0]) == int(k[0]):
				area_n = int(t[1])
		if area_n > 0:
			tag += "  ▦ " + Loc.digits(str(area_n))
		var text := "■ %s  👥 %s/%s%s" % [_civ_name(int(k[1])), Loc.digits(str(k[3])), Loc.digits(str(k[4])), tag]
		var lab := _label(text, 22, FWConst.CIV_COLORS[int(k[2]) % FWConst.CIV_COLORS.size()])
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lab)
		var del := UiTheme.button("✕", Vector2(56, 52))
		var kid: int = int(k[0])
		del.pressed.connect(func(): client.civ_op("remove", kid, 0, 0.0, 0.0))
		row.add_child(del)
		_civ_list.add_child(row)
	for i in range(ks.size()):
		for j in range(i + 1, ks.size()):
			var a: int = int(ks[i][0])
			var b: int = int(ks[j][0])
			var cur: int = int(rel_of.get("%d,%d" % [mini(a, b), maxi(a, b)], 0))
			var near: bool = nb_of.has("%d,%d" % [mini(a, b), maxi(a, b)])
			var head := _label("%s ↔ %s   %s" % [_civ_name(int(ks[i][1])), _civ_name(int(ks[j][1])), Loc.t("civ_neighbors" if near else "civ_apart")], 20, Color("d6e4ff") if near else Color("9aa6b8"))
			_civ_list.add_child(head)
			var brow := HBoxContainer.new()
			brow.add_theme_constant_override("separation", 6)
			for def in [["war", "rel_war", 1], ["peace", "rel_peace", 0], ["ally", "rel_ally", 2]]:
				var bt := UiTheme.button(Loc.t(str(def[1])), Vector2(0, 52))
				bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				bt.add_theme_font_size_override("font_size", 20)
				bt.disabled = (cur == int(def[2])) or (op_is_war(def) and not near and cur != 1)
				var op: String = str(def[0])
				bt.pressed.connect(func(): client.civ_op(op, a, b, 0.0, 0.0))
				brow.add_child(bt)
			_civ_list.add_child(brow)
	var log: Array = client.civ.get("log", [])
	if not log.is_empty():
		_civ_list.add_child(_label(Loc.t("civ_events"), 22, Color("ffd36a")))
		for idx in range(log.size() - 1, maxi(-1, log.size() - 9), -1):
			var e: Array = log[idx]
			var key := "civlog_" + str(e[1])
			var line := _civ_name(int(e[2]))
			if Loc.t(key).count("%s") >= 2:
				line = Loc.fmt(key, [_civ_name(int(e[2])), _civ_name(int(e[3]))])
			elif Loc.t(key) != key:
				line = Loc.fmt(key, [_civ_name(int(e[2]))])
			var el := _label("%s %s" % [Loc.digits(str(e[0])), line], 18, Color("b8c4d8"))
			el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			el.custom_minimum_size = Vector2(380, 0)
			_civ_list.add_child(el)



func op_is_war(def: Array) -> bool:
	return str(def[0]) == "war"


func _select_god(k: String) -> void:
	Sfx.play(self, "click")
	for t in _god_btns:
		_god_btns[t].button_pressed = (t == k and view.god_kind != k)
	for t in _type_btns:
		_type_btns[t].button_pressed = false
	view.set_god_kind("" if view.god_kind == k else k)


func _toggle_god() -> void:
	Sfx.play(self, "click")
	var on := not _god_panel.visible
	_god_panel.visible = on
	_info.visible = false
	_npc_panel.visible = false
	if on:
		_palette.visible = false
		view.set_build_type("")
	else:
		view.set_god_kind("")
		for t in _god_btns:
			_god_btns[t].button_pressed = false


func _build_minigame() -> void:
	_mg_panel = _panel(0.5, 1.0)
	_mg_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_mg_panel.add_child(v)
	v.add_child(_label(Loc.t("mg_title"), 28, Color("ffd24a")))
	_mg_best = _label("", 22)
	_mg_status = _label("", 22)
	_mg_board = _label("", 20)
	v.add_child(_mg_best)
	v.add_child(_mg_status)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var start := UiTheme.button(Loc.t("mg_start"), Vector2(0, 64))
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.pressed.connect(func(): client.minigame_start(); _mg_panel.visible = false)
	var close := UiTheme.button("✕", Vector2(64, 64))
	close.pressed.connect(func(): _mg_panel.visible = false)
	row.add_child(start)
	row.add_child(close)
	v.add_child(_label(Loc.t("mg_board"), 22, Color("c8f08a")))
	v.add_child(_mg_board)
	# نوار امتیاز و زمان بالای صفحه، فقط وسط دور
	_mg_bar = _label("", 30, Color("ffd24a"))
	root.add_child(_mg_bar)
	_place(_mg_bar, 0.5, 0.0, 0.0, 90.0)
	_mg_bar.visible = false
	_respawn_btn = UiTheme.button(Loc.t("arena_respawn"), Vector2(300, 60))
	_respawn_btn.pressed.connect(func(): Sfx.play(self, "click"); client.arena_op("respawn"))
	root.add_child(_respawn_btn)
	_place(_respawn_btn, 0.5, 0.0, 0.0, 200.0)
	_respawn_btn.visible = false
	client.minigame_changed.connect(_refresh_minigame)
	client.disaster_changed.connect(_on_disaster_changed)


func _build_race() -> void:
	_race_panel = _panel(0.5, 1.0)
	_race_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_race_panel.add_child(v)
	_race_title = _label(Loc.t("race_title"), 28, Color("ffd24a"))
	v.add_child(_race_title)
	_race_best = _label("", 22)
	_race_board = _label("", 20)
	v.add_child(_race_best)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var start := UiTheme.button(Loc.t("race_start"), Vector2(0, 64))
	start.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_start_btn = start
	start.pressed.connect(func(): client.race_start(); _race_panel.visible = false)
	var close := UiTheme.button("✕", Vector2(64, 64))
	close.pressed.connect(func(): _race_panel.visible = false)
	row.add_child(start)
	row.add_child(close)
	var grp := UiTheme.button(Loc.t("group_race"), Vector2(0, 56))
	grp.pressed.connect(func(): client.group_race(); _race_panel.visible = false)
	v.add_child(grp)
	v.add_child(_label(Loc.t("race_board"), 22, Color("c8f08a")))
	v.add_child(_race_board)
	_race_bar = _label("", 30, Color("ffd24a"))
	root.add_child(_race_bar)
	_place(_race_bar, 0.5, 0.0, 0.0, 90.0)
	_race_bar.visible = false
	client.race_changed.connect(_refresh_race)


static func race_time_text(cs: int) -> String:
	return Loc.digits("%.2f" % (float(cs) / 100.0))


func _refresh_race() -> void:
	if _race_panel == null:
		return
	var r: Dictionary = client.race
	var on_boat: bool = client.boating
	var on_car: bool = client.driving and not on_boat
	_race_title.text = Loc.t("boat_race_title") if on_boat else (Loc.t("car_race_title") if on_car else Loc.t("race_title"))
	_race_start_btn.text = Loc.t("boat_race_start") if on_boat else (Loc.t("car_race_start") if on_car else Loc.t("race_start"))
	var b: int = int(r.get("boat_best" if on_boat else ("car_best" if on_car else "best"), 0))
	_race_best.text = Loc.fmt("race_best", [race_time_text(b)]) if b > 0 else Loc.t("race_none")
	var lines: Array = []
	var rank := 1
	for row in r.get("boat_board" if on_boat else ("car_board" if on_car else "board"), []):
		lines.append("%s. %s — %s" % [Loc.digits(str(rank)), str(row[0]), race_time_text(int(row[1]))])
		rank += 1
	_race_board.text = "\n".join(lines) if not lines.is_empty() else "—"
	_update_race_bar()


func _update_race_bar() -> void:
	if _race_bar == null:
		return
	var active: bool = client.race_active()
	_race_bar.visible = active
	if active:
		_race_bar.text = Loc.fmt("race_status", [Loc.digits(str(int(client.race.get("next", 0)) + 1)), Loc.digits(str(FWConst.RACE_GATES)), Loc.digits("%.1f" % client.race_elapsed())])


func _on_horse_changed() -> void:
	_horse_btn.text = Loc.t("horse_leave") if client.mounted else Loc.t("horse")
	_fly_btn.visible = view.mode == "life" and client.creative and not client.boating and not client.mounted and not client.driving
	_jump_btn.visible = view.can_hop()


## دکمهٔ موشک فقط وقتی کشتی بیگانه‌ای در آسمان هست (و در حالت زندگی) دیده می‌شود.
func _refresh_missile_btn() -> void:
	_missile_btn.visible = view.mode == "life" and client.ufo_count() > 0


func _on_train_changed() -> void:
	_train_btn.text = Loc.t("train_leave") if client.riding else Loc.t("train")
	_fly_btn.visible = view.mode == "life" and client.creative and not client.boating and not client.mounted and not client.driving and not client.riding
	_jump_btn.visible = view.can_hop()


func _on_car_changed() -> void:
	_car_btn.text = Loc.t("car_leave") if client.driving else Loc.t("car")
	_refresh_race()
	_fly_btn.visible = view.mode == "life" and client.creative and not client.boating and not client.mounted and not client.driving
	_jump_btn.visible = view.can_hop()


func _on_boat_changed() -> void:
	_boat_btn.text = Loc.t("boat_leave") if client.boating else Loc.t("boat")
	_fly_btn.visible = view.mode == "life" and client.creative and not client.boating and not client.mounted and not client.driving
	_jump_btn.visible = view.can_hop()
	_refresh_race()


func _on_disaster_changed() -> void:
	var k: String = client.disaster_kind()
	if k != "":
		Sfx.play(self, "error")
		toast(Loc.t("msg_disaster_" + k), Color("ff9a8a"))
	elif _was_disaster:
		toast(Loc.t("msg_disaster_over"), Color("c8f08a"))
	_was_disaster = k != ""


## باز کردن پنل بازی‌ساز (از دکمهٔ صفحهٔ اصلی).
func open_creator() -> void:
	_arena_panel.visible = true
	client.arena_op("list")
	_refit_drawers()


func _refresh_minigame() -> void:
	if _mg_panel == null:
		return
	var mg: Dictionary = client.minigame
	_mg_best.text = Loc.fmt("mg_best", [Loc.digits(str(int(mg.get("best", 0))))])
	_mg_status.text = ""
	var lines: Array = []
	var rank := 1
	for row in mg.get("board", []):
		lines.append("%s. %s — %s" % [Loc.digits(str(rank)), str(row[0]), Loc.digits(str(int(row[1])))])
		rank += 1
	_mg_board.text = "\n".join(lines) if not lines.is_empty() else "—"
	_update_mg_bar()


## فلش جهت هدف نسبت به جهت نگاه دوربین (هدف‌ها حالا دور از میدان‌اند).
func _target_arrow(d: Vector2) -> String:
	if view == null or view.cam == null or d.length() < 0.5:
		return "◎"
	var yaw: float = view.cam.yaw
	var fwd := Vector2(-sin(yaw), -cos(yaw))
	var right := Vector2(cos(yaw), -sin(yaw))
	var ang: float = atan2(d.dot(right), d.dot(fwd))
	var arrows := ["⬆", "↗", "➡", "↘", "⬇", "↙", "⬅", "↖"]
	return arrows[posmod(int(round(ang / (PI / 4.0))), 8)]


func _update_mg_bar() -> void:
	if _mg_bar == null:
		return
	var active := bool(client.minigame.get("active", false))
	_mg_bar.visible = active
	_respawn_btn.visible = active and bool(client.minigame.get("pk", false))
	if active:
		_mg_bar.text = Loc.fmt("mg_status", [Loc.digits(str(int(client.minigame.get("score", 0)))), Loc.digits(str(int(ceil(client.minigame_time_left()))))])
		if client.minigame.has("hp"):
			_mg_bar.text += "   ❤ " + Loc.digits(str(int(client.minigame["hp"])))
		if client.minigame.has("hun"):
			_mg_bar.text += "   🍖 " + Loc.digits(str(int(client.minigame["hun"])))
		var near := INF
		var near_d := Vector2.ZERO
		if view != null:
			for c in client.minigame.get("coins", []):
				var dv := Vector2(float(c[0]) - view.my_pos.x, float(c[1]) - view.my_pos.z)
				if dv.length() < near:
					near = dv.length()
					near_d = dv
		if near < INF:
			_mg_bar.text += "\n" + _target_arrow(near_d) + " " + Loc.fmt("mg_target_dist", [Loc.digits(str(int(round(near))))])


func _build_npc_panel() -> void:
	_npc_panel = _panel(0.5, 1.0)
	_npc_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_npc_panel.add_child(v)
	_npc_title = _label("", 28, Color("ffd24a"))
	_npc_body = _label("", 22)
	_npc_speech = _label("", 20, Color("ffe9a6"))
	_npc_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_npc_speech.custom_minimum_size = Vector2(520, 0)
	_npc_speech.visible = false
	v.add_child(_npc_title)
	v.add_child(_npc_body)
	v.add_child(_npc_speech)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var talk := UiTheme.button(Loc.t("npc_talk"), Vector2(190, 64))
	talk.pressed.connect(func(): client.npc_interact(_npc_id, ""))
	var close := UiTheme.button("✕", Vector2(64, 64))
	close.pressed.connect(func(): _npc_panel.visible = false)
	row.add_child(talk)
	row.add_child(close)
	_quest_label = _label("", 19, Color("ffd9a0"))
	_quest_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quest_label.custom_minimum_size = Vector2(520, 0)
	v.add_child(_quest_label)
	_quest_btn = UiTheme.button(Loc.t("quest_turn_in"), Vector2(0, 60))
	_quest_btn.pressed.connect(func(): client.quest_turn_in(_npc_id))
	v.add_child(_quest_btn)
	var grow := HBoxContainer.new()
	grow.add_theme_constant_override("separation", 8)
	v.add_child(grow)
	_npc_item = OptionButton.new()
	_npc_item.custom_minimum_size = Vector2(170, 56)
	for it in FWConst.ITEM_ORDER:
		_npc_item.add_item(Loc.t("item_" + it))
	grow.add_child(_npc_item)
	var gift := UiTheme.button(Loc.t("npc_gift"), Vector2(0, 56))
	gift.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gift.pressed.connect(func(): client.npc_interact(_npc_id, str(FWConst.ITEM_ORDER[_npc_item.selected])))
	grow.add_child(gift)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	v.add_child(srow)
	for amount in [1, 10]:
		var sb := UiTheme.button(Loc.t("npc_sell%d" % amount), Vector2(0, 56))
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func(): client.npc_sell(_npc_id, str(FWConst.ITEM_ORDER[_npc_item.selected]), amount))
		srow.add_child(sb)
	_fam_label = _label("", 19, Color("ffd9a0"))
	_fam_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fam_label.custom_minimum_size = Vector2(520, 0)
	v.add_child(_fam_label)
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 8)
	v.add_child(frow)
	for op in ["hire", "fire", "marry", "divorce"]:
		var fb := UiTheme.button(Loc.t("fam_btn_" + op), Vector2(0, 56))
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.pressed.connect(func(): client.npc_family(_npc_id, op))
		frow.add_child(fb)
		_fam_btns[op] = fb
	_ai_edit_btn = UiTheme.button(Loc.t("ai_edit_open"), Vector2(0, 56))
	_ai_edit_btn.visible = false
	_ai_edit_btn.pressed.connect(func(): _open_ai_creator(_npc_id))
	v.add_child(_ai_edit_btn)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	v.add_child(brow)
	for amount in [1, 10]:
		var bb := UiTheme.button(Loc.t("npc_buy%d" % amount), Vector2(0, 56))
		bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bb.pressed.connect(func():
			var it: String = str(FWConst.ITEM_ORDER[_npc_item.selected])
			if not FWConst.NPC_SELLS.has(it):
				toast(Loc.t("err_npc_not_selling"), Color("ff9a8a"))
				return
			client.npc_buy(_npc_id, it, amount))
		brow.add_child(bb)


func _on_npc_tapped(id: int) -> void:
	_npc_id = id
	_npc_speech.visible = false
	_info.visible = false
	_fill_npc()
	_npc_panel.visible = true


## گفت‌وگوی NPC: سلام بر اساس سطح دوستی و (اگر هست) پیشنهاد یک ماجراجویی یا تشکر. متن‌ها همه در Loc‌اند.
func _show_npc_speech(args: Dictionary) -> void:
	if _npc_speech == null or str(args.get("line", "")) == "":
		return
	var txt: String = Loc.t(str(args["line"]))
	var hint := str(args.get("hint", ""))
	if hint != "":
		var entry := str(args.get("entry", ""))
		txt += "\n" + (Loc.fmt(hint, [Loc.t("book_" + entry)]) if entry != "" else Loc.t(hint))
	_npc_speech.text = txt
	_npc_speech.visible = true


func _build_book_panel() -> void:
	_book_panel = _panel(0.5, 1.0)
	_book_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(560, 0)
	_book_panel.add_child(v)
	v.add_child(_label(Loc.t("book_title"), 28, Color("ffd24a")))
	var hint := _label(Loc.t("book_hint"), 17, Color("d6e4ff"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(540, 0)
	v.add_child(hint)
	_book_progress = _label("", 22, Color("c8f08a"))
	v.add_child(_book_progress)
	var sp_open := UiTheme.button(Loc.t("sp_open"), Vector2(0, 56))
	sp_open.pressed.connect(func():
		_book_panel.visible = false
		_sp_panel.visible = true
		client.request_species_book())
	v.add_child(sp_open)
	var close := UiTheme.button("✕", Vector2(64, 56))
	close.pressed.connect(func(): _book_panel.visible = false)
	v.add_child(close)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 300)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_book_rows = VBoxContainer.new()
	_book_rows.add_theme_constant_override("separation", 8)
	_book_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_book_rows)


func _build_species_panel() -> void:
	_sp_panel = _panel(0.5, 1.0)
	_sp_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(560, 0)
	_sp_panel.add_child(v)
	v.add_child(_label(Loc.t("sp_title"), 28, Color("ffd24a")))
	var hint := _label(Loc.t("sp_hint"), 17, Color("d6e4ff"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(540, 0)
	v.add_child(hint)
	_sp_progress = _label("", 22, Color("c8f08a"))
	v.add_child(_sp_progress)
	_sp_zoo = _label("", 18, Color("8ae0ff"))
	_sp_zoo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sp_zoo.custom_minimum_size = Vector2(540, 0)
	v.add_child(_sp_zoo)
	var feed := UiTheme.button(Loc.t("sp_feed"), Vector2(0, 60))
	feed.pressed.connect(func(): Sfx.play(self, "click"); client.feed_animal())
	v.add_child(feed)
	var close := UiTheme.button("✕", Vector2(64, 56))
	close.pressed.connect(func(): _sp_panel.visible = false)
	v.add_child(close)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 260)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_sp_rows = VBoxContainer.new()
	_sp_rows.add_theme_constant_override("separation", 8)
	_sp_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_sp_rows)


static func _species_name(kind: String) -> String:
	return Loc.t(("species_" if FWConst.GOD_HYBRIDS.has(kind) else "god_") + kind)


func _fill_species() -> void:
	if _sp_rows == null:
		return
	for c in _sp_rows.get_children():
		c.queue_free()
	var sb: Dictionary = client.species_book
	_sp_progress.text = Loc.fmt("sp_progress", [Loc.digits(str(int(sb.get("done", 0)))), Loc.digits(str(int(sb.get("total", 0))))])
	var zoo: Array = sb.get("zoo", [0, 0])
	_sp_zoo.text = Loc.fmt("sp_zoo", [Loc.digits(str(int(zoo[1]))), Loc.digits(str(int(zoo[0])))]) if int(zoo[0]) > 0 else Loc.t("sp_zoo_none")
	for row in sb.get("rows", []):
		var kind := str(row[0])
		var seen: bool = int(row[1]) > 0
		var box := VBoxContainer.new()
		_sp_rows.add_child(box)
		var title := "%s  %s" % ["✅" if seen else "❔", _species_name(kind) if seen else Loc.t("sp_unknown")]
		if bool(int(row[3])):
			title += "  🧬"
		box.add_child(_label(title, 21, Color("8fd6a0") if seen else Color("ffd24a")))
		var d: Label
		if seen:
			d = _label(Loc.fmt("sp_seen_day", [Loc.digits(str(int(row[1]))), Loc.digits(str(int(row[2])))]), 16, Color("aab6c8"))
		elif bool(int(row[3])):
			d = _label(Loc.t("sp_hint_hybrid"), 16, Color("aab6c8"))
		else:
			d = _label(Loc.t("sp_hint_base"), 16, Color("aab6c8"))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(520, 0)
		box.add_child(d)
		if seen and bool(int(row[3])):
			var parents := ""
			for pk in FWConst.HYBRID_PARENTS:
				if str(FWConst.HYBRID_PARENTS[pk]) == kind:
					var ps: PackedStringArray = str(pk).split("+")
					parents = "%s + %s" % [_species_name(ps[0]), _species_name(ps[1])]
			if parents != "":
				var pl := _label("🧬 " + parents, 16, Color("d9c9a0"))
				box.add_child(pl)


func _fill_book() -> void:
	if _book_rows == null:
		return
	for c in _book_rows.get_children():
		c.queue_free()
	_book_progress.text = Loc.fmt("book_progress", [Loc.digits(str(int(client.book.get("done", 0)))), Loc.digits(str(int(client.book.get("total", 0))))])
	var lg: Variant = client.book.get("legend", {})
	if lg is Dictionary and not (lg as Dictionary).is_empty():
		var tx: float = float(lg["x"]) - view.my_pos.x
		var tz: float = float(lg["z"]) - view.my_pos.z
		var fwd := Vector2(sin(view.my_yaw), cos(view.my_yaw))
		var right := Vector2(-fwd.y, fwd.x)
		var tv := Vector2(tx, tz)
		var sector := int(round(atan2(tv.dot(right), tv.dot(fwd)) / (PI / 4.0))) % 8
		if sector < 0:
			sector += 8
		var lgl := _label(Loc.fmt("book_legend", [Loc.t("book_" + str(lg["id"])), Loc.digits(str(int(round(tv.length())))), Loc.t("legend_dir_%d" % sector)]), 18, Color("ffd24a"))
		lgl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lgl.custom_minimum_size = Vector2(520, 0)
		_book_rows.add_child(lgl)
	for row in client.book.get("rows", []):
		var id := str(row[0])
		var done: bool = int(row[1]) > 0
		var box := VBoxContainer.new()
		_book_rows.add_child(box)
		var title := "%s  %s" % ["✅" if done else "⬜", Loc.t("book_" + id)]
		if not done and int(row[2]) > 0:
			title += "   🪙 " + Loc.digits(str(int(row[2])))
		box.add_child(_label(title, 21, Color("ffd24a") if not done else Color("8fd6a0")))
		var d := _label(Loc.t("book_%s_d" % id), 16, Color("aab6c8"))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(520, 0)
		box.add_child(d)
		# صحنهٔ داستانی مرحلهٔ افسانه: فقط بعد از رسیدن به آن مرحله دیده می‌شود (اسپویلر ندارد).
		if done and id.begins_with("lg_") and Loc.t("book_%s_s" % id) != "book_%s_s" % id:
			var sc := _label("📜 " + Loc.t("book_%s_s" % id), 16, Color("d9c9a0"))
			sc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sc.custom_minimum_size = Vector2(520, 0)
			box.add_child(sc)


func _fill_npc() -> void:
	if _npc_panel == null or not _npc_panel.visible and _npc_id < 0:
		return
	var nm := ""
	for n in client.npcs:
		if int(n[0]) == _npc_id:
			nm = str(n[4])
	var role: String = client.npc_role(_npc_id)
	_npc_title.text = nm if role == "villager" else "%s — %s" % [nm, Loc.t("role_" + role)]
	var pts: int = int(client.friends.get(str(_npc_id), 0))
	var lv := 0
	for t in FWConst.FRIEND_LEVELS:
		if pts >= int(t):
			lv += 1
	_npc_body.text = "%s: %s (%s/%s)\n%s" % [Loc.t("npc_friendship"), Loc.t("npc_level_%d" % lv), Loc.digits(str(pts)), Loc.digits(str(FWConst.FRIEND_MAX)),
		Loc.fmt("npc_bonus", [Loc.digits(str(int(round(float(FWConst.NPC_TRADE_BONUS[lv]) * 100.0))))])]
	_fill_quest(role, lv)
	_fill_family()


## وضعیت خانوادهٔ NPC (از تگ ستون هفتم لیست NPC) و دکمه‌های فعال؛ حکم نهایی با سرور است.
func _fill_family() -> void:
	if _fam_label == null:
		return
	var tag := ""
	for n in client.npcs:
		if int(n[0]) == _npc_id and n.size() > 6:
			tag = str(n[6])
	var kind := tag.substr(0, 1)
	var who := tag.substr(2)
	var mine: bool = who == client.my_name
	var key := ""
	if kind == "c":
		who = Loc.t("ai_arch_" + who)
	if kind != "":
		key = "fam_%s_%s" % [kind, "mine" if mine else "other"]
	_fam_label.text = Loc.fmt(key, [who]) if key != "" else ""
	_fam_label.visible = key != ""
	(_fam_btns["hire"] as Button).disabled = kind in ["k", "h", "c"]
	(_fam_btns["fire"] as Button).disabled = not (kind == "h" and mine)
	(_fam_btns["marry"] as Button).disabled = kind in ["k", "s", "h", "c"]
	(_fam_btns["divorce"] as Button).disabled = not (kind == "s" and mine)
	if _ai_edit_btn != null:
		_ai_edit_btn.visible = kind == "c" and FWConst.is_admin(client.role)


## مأموریت جاری این NPC: متن مرحله، پاداش و شرط دوستی؛ دکمه فقط وقتی فعال است که کالا و سطح دوستی کافی باشد.
## (حکم نهایی با سرور است؛ این فقط راهنمای نمایش است.)
func _fill_quest(role: String, lv: int) -> void:
	var total: int = Story.quest_total(role)
	_quest_btn.visible = total > 0
	_quest_label.visible = total > 0
	if total == 0:
		return
	var done: int = client.quest_done(role)
	var step: Dictionary = Story.quest_step(role, done)
	if step.is_empty():
		_quest_label.text = Loc.fmt("quest_all_done", [Loc.digits(str(total))])
		_quest_btn.disabled = true
		return
	var item := str(step["item"])
	var txt := Loc.fmt("quest_step", [Loc.digits(str(done + 1)), Loc.digits(str(total)), Loc.digits(str(int(step["n"]))), Loc.t("item_" + item)])
	if client.creative:
		txt += "\n" + Loc.t("quest_creative")
	else:
		txt += "\n" + Loc.fmt("quest_reward", [Loc.digits(str(int(step["reward"])))])
		if step.has("bonus") and done + 1 >= total:
			txt += "  " + Loc.fmt("quest_bonus", [Loc.digits(str(int(step["bonus"][1]))), Loc.t("item_" + str(step["bonus"][0]))])
	var need := int(step["need"])
	var enough: bool = client.creative or client.item_count(item) >= int(step["n"])
	var friend_ok: bool = lv >= need
	if not friend_ok:
		txt += "\n" + Loc.fmt("quest_need_friend", [Loc.t("npc_level_%d" % need)])
	elif not enough:
		txt += "\n" + Loc.fmt("quest_have", [Loc.digits(str(client.item_count(item))), Loc.digits(str(int(step["n"])))])
	_quest_label.text = txt
	_quest_btn.disabled = not (friend_ok and enough)


var _furn_btn: Button
var _furn_panel: PanelContainer
var _furn_type: OptionButton
var _furn_rot: int = 0
var _furn_rot_btn: Button


## مبلمان خانه: انتخاب نوع، چرخش، «بگذار» (جلوی بازیکن) و «بردار» (نزدیک‌ترین). قیمت‌ها و جا را سرور می‌سنجد.
func _build_furn_panel() -> void:
	_furn_btn = UiTheme.button(Loc.t("furn_open"), Vector2(220, 76))
	_furn_btn.visible = false
	_furn_btn.pressed.connect(func():
		Sfx.play(self, "click")
		_furn_panel.visible = not _furn_panel.visible)
	root.add_child(_furn_btn)
	_place(_furn_btn, 1.0, 1.0, 12.0, 40.0)
	_interactive.append(_furn_btn)
	_furn_panel = _panel(0.5, 1.0)
	_furn_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_furn_panel.add_child(v)
	v.add_child(_label(Loc.t("furn_title"), 28, Color("ffd24a")))
	_furn_type = OptionButton.new()
	_furn_type.custom_minimum_size = Vector2(300, 56)
	for t in FWConst.FURNITURE_ORDER:
		_furn_type.add_item("%s — %s" % [Loc.t("furn_" + t), Loc.digits(str(FWConst.FURNITURE[t]["cost"]))])
	v.add_child(_furn_type)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_furn_rot_btn = UiTheme.button(Loc.fmt("furn_rotate", [Loc.digits("0")]), Vector2(0, 60))
	_furn_rot_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_furn_rot_btn.pressed.connect(func():
		_furn_rot = (_furn_rot + 1) % 4
		_furn_rot_btn.text = Loc.fmt("furn_rotate", [Loc.digits(str(_furn_rot * 90))]))
	row.add_child(_furn_rot_btn)
	var place_b := UiTheme.button(Loc.t("furn_place"), Vector2(0, 60))
	place_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	place_b.pressed.connect(_furn_place_pressed)
	row.add_child(place_b)
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	v.add_child(row2)
	var rem_b := UiTheme.button(Loc.t("furn_remove"), Vector2(0, 60))
	rem_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rem_b.pressed.connect(_furn_remove_pressed)
	row2.add_child(rem_b)
	var close := UiTheme.button("✕", Vector2(64, 60))
	close.pressed.connect(func(): _furn_panel.visible = false)
	row2.add_child(close)


var _bp_panel: PanelContainer
var _bp_name: LineEdit
var _bp_shared: CheckBox
var _bp_rows: VBoxContainer


func _build_bp_panel() -> void:
	_bp_panel = _panel(0.5, 1.0)
	_bp_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(560, 0)
	_bp_panel.add_child(v)
	v.add_child(_label(Loc.t("bp_title"), 28, Color("ffd24a")))
	var hint := _label(Loc.t("bp_hint"), 17, Color("d6e4ff"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(540, 0)
	v.add_child(hint)
	_bp_name = LineEdit.new()
	_bp_name.placeholder_text = Loc.t("bp_name_hint")
	_bp_name.max_length = 24
	_bp_name.custom_minimum_size = Vector2(0, 56)
	v.add_child(_bp_name)
	_bp_shared = CheckBox.new()
	_bp_shared.text = Loc.t("bp_share_check")
	_bp_shared.add_theme_font_size_override("font_size", 20)
	v.add_child(_bp_shared)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var save_b := UiTheme.button(Loc.t("bp_save"), Vector2(0, 60))
	save_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_b.pressed.connect(func():
		Sfx.play(self, "click")
		if view.clipboard.is_empty():
			Sfx.play(self, "error")
			toast(Loc.err("clipboard_empty"), Color("ff9a8a"))
			return
		client.bp_save(_bp_name.text, view.clipboard, _bp_shared.button_pressed)
		_bp_name.text = "")
	row.add_child(save_b)
	var close := UiTheme.button("✕", Vector2(64, 60))
	close.pressed.connect(func(): _bp_panel.visible = false)
	row.add_child(close)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 220)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_bp_rows = VBoxContainer.new()
	_bp_rows.add_theme_constant_override("separation", 6)
	_bp_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_bp_rows)
	v.add_child(_label(Loc.t("bp_packs"), 24, Color("ffd24a")))
	var phint := _label(Loc.t("bp_packs_hint"), 16, Color("d6e4ff"))
	phint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	phint.custom_minimum_size = Vector2(540, 0)
	v.add_child(phint)
	var psc := ScrollContainer.new()
	psc.custom_minimum_size = Vector2(0, 220)
	psc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(psc)
	_pack_rows = VBoxContainer.new()
	_pack_rows.add_theme_constant_override("separation", 6)
	_pack_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	psc.add_child(_pack_rows)
	_fill_packs()


func _fill_bp_list() -> void:
	if _bp_rows == null:
		return
	for c in _bp_rows.get_children():
		c.queue_free()
	if client.blueprints.is_empty():
		_bp_rows.add_child(_label(Loc.t("bp_empty"), 18, Color("aab6c8")))
		return
	var is_admin: bool = FWConst.is_admin(client.role)
	for b in client.blueprints:
		var id: int = int(b["id"])
		var mine: bool = str(b["author"]) == client.my_name
		var box := VBoxContainer.new()
		_bp_rows.add_child(box)
		var sz: Array = b["size"]
		var title := "%s%s" % [str(b["name"]), "  🌐" if bool(b["shared"]) else ""]
		var sub := "%s: %s  ·  %s %s  ·  %s×%s×%s" % [Loc.t("bp_author"), str(b["author"]), Loc.digits(str(b["n"])), Loc.t("bp_blocks"),
			Loc.digits(str(sz[0])), Loc.digits(str(sz[1])), Loc.digits(str(sz[2]))]
		box.add_child(_label(title, 22, Color("ffd24a")))
		box.add_child(_label(sub, 15, Color("aab6c8")))
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		box.add_child(r)
		var use := UiTheme.button(Loc.t("bp_use"), Vector2(0, 48))
		use.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		use.pressed.connect(func():
			Sfx.play(self, "click")
			client.bp_op("load", id))
		r.add_child(use)
		if mine:
			var sh := UiTheme.button(Loc.t("bp_unshare") if bool(b["shared"]) else Loc.t("bp_share"), Vector2(0, 48))
			sh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sh.pressed.connect(func():
				Sfx.play(self, "click")
				client.bp_op("unshare" if bool(b["shared"]) else "share", id))
			r.add_child(sh)
		if mine or is_admin:
			var del := UiTheme.button("🗑", Vector2(64, 48))
			del.pressed.connect(func():
				Sfx.play(self, "click")
				client.bp_op("delete", id))
			r.add_child(del)


func _arena_spin_row(parent: Control, key: String, lo: float, hi: float, val: float) -> void:
	var r := HBoxContainer.new()
	parent.add_child(r)
	var l := _label(Loc.t(key), 18, Color("d6e4ff"))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_child(l)
	var sp := Stepper.new()
	sp.setup(lo, hi, val, 1.0)
	r.add_child(sp)
	_arena_spin[key] = sp


func _build_arena_panel() -> void:
	_arena_panel = _panel(0.5, 1.0)
	_arena_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(560, 0)
	_arena_panel.add_child(v)
	v.add_child(_label(Loc.t("arena_title"), 28, Color("ffd24a")))
	var hint := _label(Loc.t("arena_hint"), 17, Color("d6e4ff"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(540, 0)
	v.add_child(hint)
	_arena_name = LineEdit.new()
	_arena_name.placeholder_text = Loc.t("arena_name_hint")
	_arena_name.max_length = FWConst.ARENA_NAME_MAX
	_arena_name.custom_minimum_size = Vector2(0, 56)
	v.add_child(_arena_name)
	_arena_code = LineEdit.new()
	_arena_code.placeholder_text = Loc.t("arena_code_hint")
	_arena_code.custom_minimum_size = Vector2(0, 48)
	v.add_child(_arena_code)
	var imp := UiTheme.button(Loc.fmt("arena_import", [Loc.digits(str(FWConst.ARENA_COST))]), Vector2(0, 48))
	imp.add_theme_font_size_override("font_size", 17)
	imp.pressed.connect(func():
		Sfx.play(self, "click")
		var code := _arena_code.text.strip_edges()
		if code == "":
			code = DisplayServer.clipboard_get().strip_edges()
		client.arena_import(code))
	v.add_child(imp)
	v.add_child(_label(Loc.t("arena_presets"), 17, Color("c8f08a")))
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 6)
	v.add_child(prow)
	for pr in ARENA_PRESETS:
		var pb := UiTheme.button(Loc.t("arena_preset_" + str(pr["id"])), Vector2(0, 48))
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.add_theme_font_size_override("font_size", 17)
		pb.pressed.connect(func():
			Sfx.play(self, "click")
			_arena_apply_preset(pr))
		prow.add_child(pb)
	_arena_kind_btn = UiTheme.button("", Vector2(0, 52))
	_arena_kind_btn.pressed.connect(func():
		Sfx.play(self, "click")
		_arena_kind = {"coins": "parkour", "parkour": "race", "race": "boat", "boat": "football", "football": "survival", "survival": "adventure", "adventure": "island"}.get(_arena_kind, "coins")
		_arena_kind_refresh())
	v.add_child(_arena_kind_btn)
	_arena_kind_refresh()
	_arena_diff_btn = UiTheme.button("", Vector2(0, 52))
	_arena_diff_btn.pressed.connect(func():
		Sfx.play(self, "click")
		_arena_diff = (_arena_diff + 1) % 3
		_arena_diff_refresh())
	v.add_child(_arena_diff_btn)
	_arena_diff_refresh()
	_arena_spin_row(v, "arena_radius", FWConst.ARENA_R_MIN, FWConst.ARENA_R_MAX, 12)
	_arena_spin_row(v, "arena_coins", FWConst.ARENA_COINS_MIN, FWConst.ARENA_COINS_MAX, 12)
	_arena_spin_row(v, "arena_time", FWConst.ARENA_TIME_MIN, FWConst.ARENA_TIME_MAX, 45)
	_arena_spin_row(v, "arena_reward", 0, FWConst.ARENA_REWARD_MAX, 1)
	_arena_spin_row(v, "arena_win", 0, FWConst.ARENA_WIN_MAX, 0)
	_arena_spin_row(v, "arena_obs", 0, FWConst.ARENA_OBS_MAX, 0)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	var cb := UiTheme.button(Loc.fmt("arena_create", [Loc.digits(str(FWConst.ARENA_COST))]), Vector2(0, 60))
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arena_create_btn = cb
	cb.pressed.connect(func():
		Sfx.play(self, "click")
		if _arena_edit_id > 0:
			client.arena_edit(_arena_edit_id, _arena_name.text, float(_arena_spin["arena_radius"].value), int(_arena_spin["arena_coins"].value),
				float(_arena_spin["arena_time"].value), int(_arena_spin["arena_reward"].value), _arena_kind, int(_arena_spin["arena_win"].value), int(_arena_spin["arena_obs"].value), _arena_diff)
		else:
			client.arena_create(_arena_name.text, float(_arena_spin["arena_radius"].value), int(_arena_spin["arena_coins"].value),
				float(_arena_spin["arena_time"].value), int(_arena_spin["arena_reward"].value), _arena_kind, int(_arena_spin["arena_win"].value), int(_arena_spin["arena_obs"].value), _arena_diff)
		_arena_set_edit(0, {}))
	row.add_child(cb)
	var close := UiTheme.button("✕", Vector2(64, 60))
	close.pressed.connect(func(): _arena_panel.visible = false)
	row.add_child(close)
	_arena_sort_btn = UiTheme.button("", Vector2(0, 48))
	_arena_sort_btn.pressed.connect(func():
		Sfx.play(self, "click")
		_arena_sort_pop = not _arena_sort_pop
		_fill_arena_list())
	v.add_child(_arena_sort_btn)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 200)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_arena_rows = VBoxContainer.new()
	_arena_rows.add_theme_constant_override("separation", 6)
	_arena_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_arena_rows)


## حالت ویرایش: فرم را با مقدار میدان پر می‌کند و دکمهٔ اصلی را «ذخیرهٔ تغییرات» می‌کند؛ id صفر = حالت ساخت.
## قالب‌های آماده برای شروع سریع: نوع، شعاع، تعداد هدف، زمان، جایزه و درصد برد را پر می‌کنند؛ بعد می‌شود تغییرشان داد.
const ARENA_PRESETS := [
	{"id": "quick", "kind": "coins", "r": 10, "n": 12, "t": 45, "rw": 1, "win": 0, "obs": 0},
	{"id": "easy", "kind": "parkour", "r": 10, "n": 6, "t": 60, "rw": 1, "win": 100, "obs": 0},
	{"id": "hard", "kind": "parkour", "r": 18, "n": 12, "t": 40, "rw": 2, "win": 100, "obs": 3},
	{"id": "race", "kind": "race", "r": 20, "n": 10, "t": 45, "rw": 2, "win": 100, "obs": 0},
	{"id": "boat", "kind": "boat", "r": 16, "n": 8, "t": 40, "rw": 2, "win": 100, "obs": 0},
	{"id": "island", "kind": "island", "r": 16, "n": 10, "t": 90, "rw": 2, "win": 50, "obs": 0},
	{"id": "adventure", "kind": "adventure", "r": 18, "n": 5, "t": 90, "rw": 3, "win": 100, "obs": 0},
	{"id": "survival", "kind": "survival", "r": 14, "n": 8, "t": 60, "rw": 2, "win": 100, "obs": 0},
	{"id": "football", "kind": "football", "r": 14, "n": 5, "t": 60, "rw": 2, "win": 100, "obs": 0},
]


func _arena_apply_preset(pr: Dictionary) -> void:
	_arena_kind = str(pr["kind"])
	_arena_kind_refresh()
	_arena_spin["arena_radius"].value = float(pr["r"])
	_arena_spin["arena_coins"].value = float(pr["n"])
	_arena_spin["arena_time"].value = float(pr["t"])
	_arena_spin["arena_reward"].value = float(pr["rw"])
	_arena_spin["arena_win"].value = float(pr["win"])
	_arena_spin["arena_obs"].value = float(pr["obs"])


func _arena_diff_refresh() -> void:
	_arena_diff_btn.text = Loc.t("arena_diff_%d" % _arena_diff)


func _arena_kind_refresh() -> void:
	_arena_kind_btn.text = Loc.t("arena_kind_" + _arena_kind)


func _arena_set_edit(id: int, a: Dictionary) -> void:
	_arena_edit_id = id
	if id > 0:
		_arena_kind = str(a.get("kind", "coins"))
		_arena_diff = clampi(int(a.get("diff", 1)), 0, 2)
		_arena_diff_refresh()
		_arena_name.text = str(a["name"])
		_arena_spin["arena_radius"].value = float(a["r"])
		_arena_spin["arena_coins"].value = float(a["coins"])
		_arena_spin["arena_time"].value = float(a["time"])
		_arena_spin["arena_reward"].value = float(a["reward"])
		_arena_spin["arena_win"].value = float(a.get("win", 0))
		_arena_spin["arena_obs"].value = float(a.get("obs", 0))
		_arena_create_btn.text = Loc.t("arena_save")
	else:
		_arena_kind = "coins"
		_arena_diff = 1
		_arena_diff_refresh()
		_arena_name.text = ""
		_arena_create_btn.text = Loc.fmt("arena_create", [Loc.digits(str(FWConst.ARENA_COST))])


func _fill_arena_list() -> void:
	if _arena_rows == null:
		return
	for c in _arena_rows.get_children():
		c.queue_free()
	if client.arenas.is_empty():
		_arena_rows.add_child(_label(Loc.t("arena_empty"), 18, Color("aab6c8")))
		return
	var is_admin: bool = FWConst.is_admin(client.role)
	_arena_sort_btn.text = Loc.t("arena_sort_pop" if _arena_sort_pop else "arena_sort_new")
	var shown: Array = client.arenas.duplicate()
	if _arena_sort_pop:
		shown.sort_custom(func(x, y):
			var rx: Array = x.get("rating", [0.0, 0])
			var ry: Array = y.get("rating", [0.0, 0])
			if float(rx[0]) != float(ry[0]):
				return float(rx[0]) > float(ry[0])
			return int(rx[1]) > int(ry[1]))
	else:
		shown.sort_custom(func(x, y): return int(x["id"]) > int(y["id"]))
	for a in shown:
		var id: int = int(a["id"])
		var mine: bool = str(a["owner"]) == client.my_name
		var box := VBoxContainer.new()
		_arena_rows.add_child(box)
		box.add_child(_label(({"parkour": "🏁 ", "race": "🏎 ", "boat": "🚤 ", "football": "⚽ ", "survival": "⚔ ", "adventure": "🗝 ", "island": "🏝 "}.get(str(a.get("kind", "coins")), "🪙 ")) + str(a["name"]), 22, Color("ffd24a")))
		var top: Array = a["top"]
		var sub := "%s: %s  ·  %s" % [Loc.t("arena_owner"), str(a["owner"]),
			Loc.fmt("arena_info", [Loc.digits(str(a["coins"])), Loc.digits(str(int(a["time"]))), Loc.digits(str(a["reward"]))])]
		if int(top[1]) > 0:
			sub += "  ·  %s: %s %s" % [Loc.t("arena_top"), str(top[0]), Loc.digits(str(top[1]))]
		sub += "  ·  " + Loc.t("arena_diff_short_%d" % clampi(int(a.get("diff", 1)), 0, 2))
		var rt: Array = a.get("rating", [0.0, 0])
		if int(rt[1]) > 0:
			sub += "  ·  ⭐ %s (%s)" % [Loc.digits("%.1f" % float(rt[0])), Loc.digits(str(rt[1]))]
		if int(a.get("obs", 0)) > 0:
			sub += "  ·  " + Loc.fmt("arena_obs_info", [Loc.digits(str(a["obs"]))])
		if not (a.get("props", []) as Array).is_empty():
			sub += "  ·  " + Loc.fmt("arena_props_info", [Loc.digits(str((a["props"] as Array).size()))])
		if int(a.get("win", 0)) > 0:
			sub += "  ·  " + Loc.fmt("arena_goal", [Loc.digits(str(a["win"]))])
		var bt: Array = a.get("best_time", ["", 0.0])
		if float(bt[1]) > 0.0:
			sub += "  ·  ⏱ %s %s" % [str(bt[0]), Loc.fmt("msg_parkour_time", [Loc.digits("%.1f" % float(bt[1]))])]
		var subl := _label(sub, 15, Color("aab6c8"))
		subl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		subl.custom_minimum_size = Vector2(520, 0)
		box.add_child(subl)
		var r := HBoxContainer.new()
		r.add_theme_constant_override("separation", 6)
		box.add_child(r)
		var play := UiTheme.button(Loc.t("arena_play"), Vector2(0, 48))
		play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		play.pressed.connect(func():
			Sfx.play(self, "click")
			client.arena_op("play", id)
			_arena_panel.visible = false)
		r.add_child(play)
		if not mine:
			var stars_row := HBoxContainer.new()
			stars_row.add_theme_constant_override("separation", 4)
			box.add_child(stars_row)
			stars_row.add_child(_label(Loc.t("arena_rate"), 15, Color("aab6c8")))
			for s in range(1, 6):
				var sb := UiTheme.button("★" + Loc.digits(str(s)), Vector2(0, 40))
				sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				sb.add_theme_font_size_override("font_size", 16)
				sb.pressed.connect(func():
					Sfx.play(self, "click")
					client.arena_op("rate_%d" % s, id))
				stars_row.add_child(sb)
		if mine or is_admin:
			var ed := UiTheme.button("✎", Vector2(64, 48))
			ed.pressed.connect(func():
				Sfx.play(self, "click")
				_arena_set_edit(id, a))
			r.add_child(ed)
			var del := UiTheme.button("🗑", Vector2(64, 48))
			del.pressed.connect(func():
				Sfx.play(self, "click")
				client.arena_op("delete", id))
			r.add_child(del)
			var shr := UiTheme.button("📤", Vector2(64, 48))
			shr.pressed.connect(func():
				Sfx.play(self, "click")
				_arena_code.text = Arenas.export_code(a)
				DisplayServer.clipboard_set(_arena_code.text)
				toast(Loc.t("msg_arena_code_copied"), Color("c8f08a")))
			r.add_child(shr)
			var ph := _label(Loc.t("arena_prop_hint"), 14, Color("aab6c8"))
			ph.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ph.custom_minimum_size = Vector2(520, 0)
			box.add_child(ph)
			var pr := HBoxContainer.new()
			pr.add_theme_constant_override("separation", 6)
			box.add_child(pr)
			for po in ["prop_bonus", "prop_hazard", "prop_undo"]:
				var pb := UiTheme.button(Loc.t("arena_" + po), Vector2(0, 44))
				pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pb.add_theme_font_size_override("font_size", 16)
				pb.pressed.connect(func():
					Sfx.play(self, "click")
					client.arena_op(po, id))
				pr.add_child(pb)


## بستهٔ طرح‌ها: هر بسته یک عنوان (قفل‌دار اگر هنوز خریداری نشده) و یک دکمه برای هر طرح.
func _fill_packs() -> void:
	for pk in Packs.PACKS:
		var pid := str(pk["id"])
		var open: bool = Entitlements.pack_unlocked(pid)
		_pack_rows.add_child(_label(("" if open else "🔒 ") + Loc.t("pack_" + pid), 21, Color("c8f08a") if open else Color("ff9a8a")))
		var d := _label(Loc.t("pack_%s_d" % pid), 15, Color("aab6c8"))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(520, 0)
		_pack_rows.add_child(d)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		_pack_rows.add_child(grid)
		for it in pk["items"]:
			var item := str(it)
			var b := UiTheme.button(Loc.t("bpk_" + item), Vector2(0, 52))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 18)
			b.disabled = not open
			b.pressed.connect(func(): _use_pack_item(pid, item))
			grid.add_child(b)


func _use_pack_item(pid: String, item: String) -> void:
	if not Entitlements.pack_unlocked(pid):
		Sfx.play(self, "error")
		toast(Loc.t("msg_pack_locked"), Color("ff9a8a"))
		return
	var data: PackedInt32Array = Packs.build(item)
	if data.is_empty():
		return
	view.clipboard = data
	view.set_build_mode("paste")
	_bp_panel.visible = false
	Sfx.play(self, "click")
	toast(Loc.fmt("msg_pack_used", [Loc.t("bpk_" + item), Loc.digits(str(data.size() / 5))]), Color("c8f08a"))


func _on_bp_loaded(_id: int, data: PackedInt32Array) -> void:
	view.clipboard = data
	view.set_build_mode("paste")
	_bp_panel.visible = false
	Sfx.play(self, "click")
	toast(Loc.fmt("msg_bp_loaded", [Loc.digits(str(data.size() / 5))]), Color("c8f08a"))


func _furn_place_pressed() -> void:
	var t: String = str(FWConst.FURNITURE_ORDER[_furn_type.selected])
	var me: Vector2 = view.room_pos()
	var h := FWConst.furn_half(t, _furn_rot)
	var fwd := Vector2(sin(view.my_yaw), cos(view.my_yaw))
	var want := me + fwd * (maxf(h.x, h.y) + 0.7)
	# اگر جلوی بازیکن دیوار/در/مبلمان دیگر است، نزدیک‌ترین جای آزاد پیدا می‌شود.
	var at: Variant = _furn_find_spot(t, _furn_rot, want)
	if at == null:
		toast(Loc.t("err_furn_out"), Color("ff9a8a"))
		return
	Sfx.play(self, "click")
	client.furn_place(t, at.x, at.y, _furn_rot)


## همان قواعد سرور (محدوده، هم‌پوشانی، جلوی در) را روی کلاینت می‌سنجد و نزدیک‌ترین نقطهٔ معتبر را برمی‌گرداند.
func _furn_spot_ok(t: String, rot: int, p: Vector2) -> bool:
	var h := FWConst.furn_half(t, rot)
	if absf(p.x) + h.x > FWConst.FURN_BOUND or absf(p.y) + h.y > FWConst.FURN_BOUND:
		return false
	var flat: bool = bool(FWConst.FURNITURE[t].get("flat", false))
	for e in client.furn:
		var eh := FWConst.furn_half(str(e["t"]), int(e["r"]))
		var eflat: bool = bool(FWConst.FURNITURE[str(e["t"])].get("flat", false))
		if eflat != flat:
			continue
		if absf(p.x - float(e["x"])) < h.x + eh.x - 0.001 and absf(p.y - float(e["z"])) < h.y + eh.y - 0.001:
			return false
	if not flat and absf(p.x) < h.x + 1.0 and p.y + h.y > 2.4:
		return false
	return true


func _furn_find_spot(t: String, rot: int, want: Vector2) -> Variant:
	var step: float = FWConst.FURN_SNAP
	var best: Variant = null
	var best_d := 1.0e9
	var n := int(ceil((FWConst.FURN_BOUND * 2.0) / step))
	for ix in range(-n, n + 1):
		for iz in range(-n, n + 1):
			var c := Vector2(snappedf(want.x, step) + float(ix) * step, snappedf(want.y, step) + float(iz) * step)
			var d := c.distance_squared_to(want)
			if d < best_d and _furn_spot_ok(t, rot, c):
				best_d = d
				best = c
	return best


func _furn_remove_pressed() -> void:
	var me: Vector2 = view.room_pos()
	var best := -1
	var best_d := 2.5
	for i in client.furn.size():
		var d: float = Vector2(float(client.furn[i]["x"]), float(client.furn[i]["z"])).distance_to(me)
		if d < best_d:
			best_d = d
			best = i
	if best < 0:
		toast(Loc.t("furn_none_near"), Color("ff9a8a"))
		return
	Sfx.play(self, "click")
	client.furn_remove(best)


func _build_leave_button() -> void:
	_leave_btn = UiTheme.button(Loc.t("leave"), Vector2(260, 76))
	_leave_btn.visible = false
	_leave_btn.pressed.connect(func():
		Sfx.play(self, "click")
		if client.mine_id != "":
			client.leave_mine()
		else:
			client.leave_building())
	root.add_child(_leave_btn)
	_place(_leave_btn, 0.5, 1.0, 0.0, 40.0)
	_interactive.append(_leave_btn)
	# دکمهٔ «ورود به معدن» فقط جلوی ورودی معدن نمایان می‌شود.
	_mine_btn = UiTheme.button(Loc.t("enter_mine"), Vector2(300, 76))
	_mine_btn.visible = false
	_mine_btn.pressed.connect(func():
		Sfx.play(self, "click")
		var mid: String = view.near_mine_id()
		if mid != "":
			client.enter_mine(mid))
	root.add_child(_mine_btn)
	_place(_mine_btn, 0.5, 1.0, 0.0, 130.0)
	_interactive.append(_mine_btn)
	# داخل مغازه: دکمهٔ «خرید و فروش کالا» بازار شهر (کیف و بازار) را باز می‌کند.
	_shop_btn = UiTheme.button(Loc.t("shop_goods"), Vector2(300, 76))
	_shop_btn.visible = false
	_shop_btn.pressed.connect(func():
		Sfx.play(self, "click")
		_inv_panel.visible = not _inv_panel.visible
		_refresh_offer_players())
	root.add_child(_shop_btn)
	_place(_shop_btn, 0.5, 1.0, 0.0, 130.0)
	_interactive.append(_shop_btn)


func _on_mine_changed(id: String) -> void:
	_leave_btn.visible = id != "" or client.inside_id > 0
	_mine_btn.visible = false
	_info.visible = false
	if id != "":
		_set_tools_visible(false)
		_inv_panel.visible = false
		view.set_tool("hand")
		_palette.visible = false
		toast(Loc.t("msg_mine_entered"), Color("c8f08a"))
	_refresh_stats()


func _on_inside_changed(id: int) -> void:
	_leave_btn.visible = id > 0 or client.mine_id != ""
	_info.visible = false
	var in_house: bool = id > 0 and str(client.mirror.buildings.get(id, {}).get("type", "")) == "house"
	_furn_btn.visible = in_house
	var in_shop: bool = id > 0 and str(client.mirror.buildings.get(id, {}).get("type", "")) == "shop"
	_shop_btn.visible = in_shop
	if not in_house:
		_furn_panel.visible = false
	if id > 0:
		_set_tools_visible(false)
		_inv_panel.visible = false
		view.set_tool("hand")
		_palette.visible = false
		var b: Dictionary = client.mirror.buildings.get(id, {})
		toast(Loc.fmt("msg_entered", [Loc.t("type_" + str(b.get("type", "house")))]))
		if b.get("type", "") == "house":
			toast(Loc.t("msg_resting"), Color("c8f08a"))
	_refresh_stats()


func _build_toasts() -> void:
	_toasts = VBoxContainer.new()
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_toasts)
	_place(_toasts, 0.5, 0.0, 0.0, 90.0)
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN


func _build_chat() -> void:
	_chat_log = RichTextLabel.new()
	_chat_log.bbcode_enabled = true
	_chat_log.fit_content = true
	_chat_log.scroll_active = false
	_chat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chat_log.custom_minimum_size = Vector2(420, 0)
	_chat_log.add_theme_font_size_override("normal_font_size", 22)
	_chat_log.add_theme_constant_override("outline_size", 6)
	_chat_log.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	root.add_child(_chat_log)
	_place(_chat_log, 0.0, 0.0, 12.0, 96.0)
	_chat_row = _panel(0.5, 1.0)
	_chat_row.visible = false
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	_chat_row.add_child(h)
	_chat_input = LineEdit.new()
	_chat_input.placeholder_text = Loc.t("chat_hint")
	_chat_input.custom_minimum_size = Vector2(480, 60)
	_chat_input.max_length = FWConst.CHAT_MAX
	_chat_input.text_submitted.connect(func(_t): _send_chat())
	var send := UiTheme.button(Loc.t("send"), Vector2(120, 60))
	send.pressed.connect(_send_chat)
	h.add_child(_chat_input)
	h.add_child(send)


func _build_admin_panel() -> void:
	_admin_panel = _panel(0.5, 0.5)
	_admin_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(520, 0)
	_admin_panel.add_child(v)
	v.add_child(_label(Loc.t("admin"), 30, Color("ffd24a")))
	_admin_target = LineEdit.new()
	_admin_target.placeholder_text = Loc.t("target_name")
	_admin_target.custom_minimum_size = Vector2(0, 58)
	v.add_child(_admin_target)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	for r in FWConst.ROLES:
		var b := UiTheme.button(Loc.role_name(r), Vector2(0, 60))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): client.set_role(_admin_target.text.strip_edges(), r))
		row.add_child(b)
	v.add_child(_label(Loc.t("time_speed"), 22, Color("c8f08a")))
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	v.add_child(srow)
	for sp in FWConst.TIME_SPEEDS:
		var txt: String = Loc.t("time_paused") if float(sp) == 0.0 else "×" + Loc.digits(str(int(sp)))
		var sb := UiTheme.button(txt, Vector2(0, 56))
		sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb.pressed.connect(func(): client.set_world("time_speed", sp))
		srow.add_child(sb)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 8)
	v.add_child(trow)
	for dt_key in ["day", "night"]:
		var tb2 := UiTheme.button(Loc.t("time_" + dt_key), Vector2(0, 56))
		tb2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb2.pressed.connect(func(): client.set_world("day_time", dt_key))
		trow.add_child(tb2)
	v.add_child(_label(Loc.t("weather"), 22, Color("c8f08a")))
	var wrow := HBoxContainer.new()
	wrow.add_theme_constant_override("separation", 8)
	v.add_child(wrow)
	for w in FWConst.WEATHERS:
		var wb := UiTheme.button(Loc.t("weather_" + w), Vector2(0, 56))
		wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wb.pressed.connect(func(): client.set_world("weather", w))
		wrow.add_child(wb)
	v.add_child(_label(Loc.t("world_laws"), 22, Color("c8f08a")))
	_forest_btn = UiTheme.button(Loc.t("law_forest_growth"), Vector2(0, 56))
	_forest_btn.toggle_mode = true
	_forest_btn.pressed.connect(func(): client.set_world("forest_growth", not client.forest_growth))
	v.add_child(_forest_btn)
	client.world_changed.connect(func(): _forest_btn.button_pressed = client.forest_growth)
	v.add_child(_label(Loc.t("law_resource_speed"), 22, Color("c8f08a")))
	var rsrow := HBoxContainer.new()
	rsrow.add_theme_constant_override("separation", 8)
	v.add_child(rsrow)
	for rsp in FWConst.RESOURCE_SPEEDS:
		var rb := UiTheme.button("×" + Loc.digits(str(rsp)), Vector2(0, 56))
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.pressed.connect(func(): client.set_world("resource_speed", rsp))
		rsrow.add_child(rb)
	var chain_btn := UiTheme.button(Loc.t("law_food_chain"), Vector2(0, 56))
	chain_btn.toggle_mode = true
	chain_btn.pressed.connect(func(): client.set_world("food_chain", not client.food_chain))
	v.add_child(chain_btn)
	client.world_changed.connect(func(): chain_btn.button_pressed = client.food_chain)
	v.add_child(_label(Loc.t("law_creature_mode"), 22, Color("c8f08a")))
	var cmrow := HBoxContainer.new()
	cmrow.add_theme_constant_override("separation", 8)
	v.add_child(cmrow)
	for cm in FWConst.CREATURE_MODES:
		var cmb := UiTheme.button(Loc.t("creature_" + cm), Vector2(0, 56))
		cmb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cmb.pressed.connect(func(): client.set_world("creature_mode", cm))
		cmrow.add_child(cmb)
	v.add_child(_label(Loc.t("law_cap_scale"), 22, Color("c8f08a")))
	var caprow := HBoxContainer.new()
	caprow.add_theme_constant_override("separation", 8)
	v.add_child(caprow)
	for sc in FWConst.CAP_SCALES:
		var cb := UiTheme.button("×" + Loc.digits(str(int(sc))), Vector2(0, 56))
		cb.toggle_mode = true
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cb.pressed.connect(func(): client.set_world("cap_scale", int(sc)))
		caprow.add_child(cb)
		_cap_btns[int(sc)] = cb
	v.add_child(_label(Loc.t("cap_scale_warn"), 18, Color("e8c870")))
	var _sync_caps := func():
		for k in _cap_btns:
			_cap_btns[k].button_pressed = (int(k) == client.cap_scale)
	client.world_changed.connect(_sync_caps)
	_sync_caps.call()
	v.add_child(_label(Loc.t("law_region_tier"), 22, Color("c8f08a")))
	var regrow := HBoxContainer.new()
	regrow.add_theme_constant_override("separation", 8)
	v.add_child(regrow)
	var _sync_regions := func():
		for k in _region_btns:
			_region_btns[k].button_pressed = (int(k) == client.region_tier)
	for rt in FWConst.REGION_TIERS:
		var rb := UiTheme.button(Loc.t("region_tier_" + str(int(rt))), Vector2(0, 56))
		rb.toggle_mode = true
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.pressed.connect(func():
			if int(rt) == 2 and not Entitlements.pro_build_open():
				toast(Loc.t("region_pro_locked"), Color("e8c870"))
				_sync_regions.call()
				return
			client.set_world("region_tier", int(rt)))
		regrow.add_child(rb)
		_region_btns[int(rt)] = rb
	v.add_child(_label(Loc.t("region_tier_warn"), 18, Color("e8c870")))
	client.world_changed.connect(_sync_regions)
	_sync_regions.call()
	if client.local_server != null and host_info == "":
		v.add_child(_label(Loc.t("voyage_title"), 22, Color("c8f08a")))
		v.add_child(_label(Loc.t("voyage_hint"), 18, Color("e8c870")))
		var vrow := HBoxContainer.new()
		vrow.add_theme_constant_override("separation", 8)
		v.add_child(vrow)
		for dest in FWConst.VOYAGE_ORDER:
			var vb := UiTheme.button("🚀 " + Loc.t("planet_" + str(dest)), Vector2(0, 56))
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.pressed.connect(func(): _request_voyage(str(dest)))
			vrow.add_child(vb)
	v.add_child(_label(Loc.t("disasters"), 22, Color("c8f08a")))
	var drow := HBoxContainer.new()
	drow.add_theme_constant_override("separation", 8)
	v.add_child(drow)
	for dk in FWConst.DISASTERS:
		var db := UiTheme.button(Loc.t("disaster_" + str(dk)), Vector2(0, 56))
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.pressed.connect(func(): client.start_disaster(str(dk)))
		drow.add_child(db)
	var audit := UiTheme.button(Loc.t("audit"), Vector2(0, 60))
	audit.pressed.connect(func(): client.request_audit())
	v.add_child(audit)
	_admin_log = RichTextLabel.new()
	_admin_log.custom_minimum_size = Vector2(0, 220)
	_admin_log.add_theme_font_size_override("normal_font_size", 18)
	v.add_child(_admin_log)
	var close := UiTheme.button(Loc.t("back"), Vector2(0, 56))
	close.pressed.connect(func(): _admin_panel.visible = false)
	v.add_child(close)


var _space_box: VBoxContainer


func _build_space_panel() -> void:
	_space_panel = _panel(0.5, 0.5)
	_space_panel.visible = false
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(540, 600)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_space_panel.add_child(sc)
	_space_box = VBoxContainer.new()
	_space_box.add_theme_constant_override("separation", 10)
	_space_box.custom_minimum_size = Vector2(500, 0)
	sc.add_child(_space_box)
	_space_panel.visibility_changed.connect(func():
		if _space_panel.visible:
			_refresh_space_panel())
	_refresh_space_panel()


## پنل فضا هر بار باز شدن بازسازی می‌شود تا فهرست جهان‌های بازیکن همیشه تازه باشد.
## ۱) جهان‌های آمادهٔ سیاره‌ها ۲) سیارهٔ خالی برای هر اقلیم ۳) جهان‌های خود بازیکن ۴) ساخت موشک در همین جهان (docs/ROCKET_BUILD.md).
func _refresh_space_panel() -> void:
	if _space_box == null:
		return
	for ch in _space_box.get_children():
		ch.queue_free()
	var v := _space_box
	v.add_child(_label(Loc.t("voyage_title"), 30, Color("c8f08a")))
	var hint := _label(Loc.t("voyage_hint"), 18, Color("e8c870"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hint)
	for dest in FWConst.VOYAGE_ORDER:
		v.add_child(_voyage_button("🚀 " + Loc.t("planet_" + str(dest)), str(dest)))
	v.add_child(_label(Loc.t("space_planets_title"), 22, Color("c8f08a")))
	for c in FWConst.CLIMATES:
		v.add_child(_voyage_button("🪐 " + Loc.t(FWConst.planet_key(str(c))), FWConst.VOYAGE_PLANET_PREFIX + str(c)))
	var worlds := WorldSlots.load_worlds()
	var cur := WorldSlots.current_id(worlds)
	if worlds.size() > 1:
		v.add_child(_label(Loc.t("space_worlds_title"), 22, Color("c8f08a")))
		for w in worlds:
			if str(w["id"]) != cur:
				v.add_child(_voyage_button("🌍 " + str(w["name"]), FWConst.VOYAGE_WORLD_PREFIX + str(w["id"])))
	v.add_child(_label(Loc.t("space_build_title"), 22, Color("c8f08a")))
	var bh := _label(Loc.t("space_build_hint"), 18, Color("e8c870"))
	bh.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(bh)
	var bb := UiTheme.button("🔨 " + Loc.t("space_build_btn"), Vector2(0, 60))
	bb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bb.pressed.connect(func():
		_space_panel.visible = false
		_request_rocket_build())
	v.add_child(bb)
	var close := UiTheme.button(Loc.t("back"), Vector2(0, 56))
	close.pressed.connect(func(): _space_panel.visible = false)
	v.add_child(close)


func _voyage_button(text: String, dest: String) -> Button:
	var vb := UiTheme.button(text, Vector2(0, 60))
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.pressed.connect(func():
		_space_panel.visible = false
		_request_voyage(dest))
	return vb


## موشک شش بلوک جلوی بازیکن ساخته می‌شود تا خود بازیکن داخل بدنه نماند.
func _request_rocket_build() -> void:
	var fwd := Vector2(sin(view.my_yaw), cos(view.my_yaw)) * 6.0
	client.request_rocket_build(int(floor(view.my_pos.x + fwd.x)), int(floor(view.my_pos.z + fwd.y)))


## کمد لباس (فقط ظاهر؛ docs/MONETIZATION.md): هر جایگاه یک ردیف دکمه؛ ✓ = پوشیده، ✨ = قلم ویژه (بستهٔ استایل)، 🔒 = هنوز خریداری نشده.
func _build_wardrobe_panel() -> void:
	_wardrobe_panel = _panel(0.5, 0.5)
	_wardrobe_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(540, 0)
	_wardrobe_panel.add_child(v)
	v.add_child(_label(Loc.t("wardrobe"), 28, Color("ffd24a")))
	var hint := _label(Loc.t("wardrobe_hint"), 16, Color("d6e4ff"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(520, 0)
	v.add_child(hint)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 300)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_wardrobe_rows = VBoxContainer.new()
	_wardrobe_rows.add_theme_constant_override("separation", 6)
	_wardrobe_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_wardrobe_rows)
	var close := UiTheme.button(Loc.t("back"), Vector2(0, 56))
	close.pressed.connect(func(): _wardrobe_panel.visible = false)
	v.add_child(close)
	_fill_wardrobe()


func _fill_wardrobe() -> void:
	for c in _wardrobe_rows.get_children():
		c.queue_free()
	var look: Dictionary = Cosmetics.sanitize(Settings.get_value("look", {}))
	for slot in Cosmetics.SLOTS:
		_wardrobe_rows.add_child(_label(Loc.t("cos_slot_" + str(slot)), 21, Color("c8f08a")))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		_wardrobe_rows.add_child(grid)
		for it in Cosmetics.items_in_slot(str(slot)):
			var id := str(it["id"])
			var open: bool = Entitlements.item_unlocked(id)
			var mark := "✓ " if str(look[slot]) == id else ""
			var tag := "🔒 " if not open else ("✨ " if Cosmetics.is_premium(id) else "")
			var b := UiTheme.button(mark + tag + Loc.t(Cosmetics.label_key(id)), Vector2(0, 52))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 18)
			b.disabled = not open
			b.pressed.connect(func(): _equip_cosmetic(id))
			grid.add_child(b)
	_fill_vehicle_looks()


## ظاهر وسایل نقلیه (A2): همان قالب ردیف‌های کمد لباس؛ فقط رنگ، بدون اثر روی سرعت یا قدرت.
func _fill_vehicle_looks() -> void:
	var vlook: Dictionary = VehicleSkins.sanitize(Settings.get_value("vehicle_look", {}))
	_wardrobe_rows.add_child(_label(Loc.t("wardrobe_vehicles"), 24, Color("ffd24a")))
	for veh in VehicleSkins.VEHICLES:
		_wardrobe_rows.add_child(_label(Loc.t("veh_" + str(veh)), 21, Color("c8f08a")))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 6)
		grid.add_theme_constant_override("v_separation", 6)
		_wardrobe_rows.add_child(grid)
		for it in VehicleSkins.items_for(str(veh)):
			var id := str(it["id"])
			var open: bool = Entitlements.skin_unlocked(id)
			var mark := "✓ " if str(vlook[veh]) == id else ""
			var tag := "🔒 " if not open else ("✨ " if VehicleSkins.is_premium(id) else "")
			var b := UiTheme.button(mark + tag + Loc.t(VehicleSkins.label_key(id)), Vector2(0, 52))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 18)
			b.disabled = not open
			b.pressed.connect(func(): _equip_vehicle_skin(id))
			grid.add_child(b)


func _equip_vehicle_skin(id: String) -> void:
	var unlocked := func(i) -> bool: return Entitlements.skin_unlocked(str(i))
	var res: Dictionary = VehicleSkins.equip(Settings.get_value("vehicle_look", {}), id, unlocked)
	if not bool(res["ok"]):
		Sfx.play(self, "error")
		toast(Loc.err(str(res["error"])), Color("ff9a8a"))
		return
	Settings.set_value("vehicle_look", res["look"])
	view.my_avatar.apply_vehicle_look(res["look"])
	view.apply_train_look(res["look"])
	Sfx.play(self, "click")
	_fill_wardrobe()


## فروشگاه (docs/MONETIZATION.md): فهرست محصول‌ها از Purchases. تا درگاه پرداخت روشن نشده همه «فعلاً رایگان» و باز است.
func _build_shop_panel() -> void:
	_shop_panel = _panel(0.5, 0.5)
	_shop_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	v.custom_minimum_size = Vector2(540, 0)
	_shop_panel.add_child(v)
	v.add_child(_label(Loc.t("shop"), 28, Color("ffd24a")))
	var hint := _label(Loc.t("shop_hint"), 16, Color("d6e4ff"))
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size = Vector2(520, 0)
	v.add_child(hint)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 320)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	_shop_rows = VBoxContainer.new()
	_shop_rows.add_theme_constant_override("separation", 8)
	_shop_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_shop_rows)
	var rs := UiTheme.button(Loc.t("shop_restore"), Vector2(0, 52))
	rs.pressed.connect(_shop_restore)
	v.add_child(rs)
	var close := UiTheme.button(Loc.t("back"), Vector2(0, 56))
	close.pressed.connect(func(): _shop_panel.visible = false)
	v.add_child(close)
	_fill_shop()


## نام و توضیح محصول از متن‌های موجود (بسته‌ها، استایل‌ها، جهان‌های ویژه).
static func shop_title(pid: String, p: Dictionary) -> String:
	if str(p["kind"]) == "world":
		return Loc.t("scen_" + str(p["ref"]))
	return Loc.t(pid)


func _fill_shop() -> void:
	for c in _shop_rows.get_children():
		c.queue_free()
	var prods: Dictionary = Purchases.products()
	var keys: Array = prods.keys()
	keys.sort()
	for pid in keys:
		if Entitlements.payments_on() and Purchases.NOT_FOR_SALE_YET.has(str(pid)):
			continue
		var p: Dictionary = prods[pid]
		var row := VBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		_shop_rows.add_child(row)
		row.add_child(_label(shop_title(str(pid), p), 21, Color("c8f08a")))
		var dkey := str(pid) + "_d"
		if str(p["kind"]) == "world":
			dkey = "scen_" + str(p["ref"]) + "_desc"
		var d := _label(Loc.t(dkey), 15, Color("d6e4ff"))
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(500, 0)
		row.add_child(d)
		var b: Button
		if Purchases.owned(str(pid)):
			b = UiTheme.button(Loc.t("shop_owned"), Vector2(0, 48))
			b.disabled = true
		elif not Entitlements.payments_on():
			b = UiTheme.button(Loc.t("shop_free_now"), Vector2(0, 48))
			b.disabled = true
		else:
			var price: String = str(Purchases.store_prices.get(str(pid), ""))
			b = UiTheme.button(Loc.t("shop_buy") + ((" — " + price) if price != "" else ""), Vector2(0, 48))
			b.pressed.connect(func(): _shop_buy(str(pid)))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)


func _shop_buy(pid: String) -> void:
	# فروشگاه واقعی (مایکت/بازار) ناهمزمان است: نتیجه با سیگنال پل می‌آید.
	if StoreInfo.available():
		var started: Dictionary = _store_bridge().buy(pid)
		if not bool(started["ok"]):
			Sfx.play(self, "error")
			toast(Loc.t("shop_err_" + str(started["error"])), Color("ff9a8a"))
		else:
			toast(Loc.t("shop_waiting"), Color("d6e4ff"))
		return
	var res: Dictionary = Purchases.buy(pid, Purchases.store_gateway)
	if not bool(res["ok"]):
		Sfx.play(self, "error")
		toast(Loc.t("shop_err_" + str(res["error"])), Color("ff9a8a"))
		return
	Sfx.play(self, "click")
	toast(Loc.t("shop_bought"), Color("9be3a0"))
	_fill_shop()
	_fill_wardrobe()


## بازیابی خریدها از فروشگاه واقعی؛ تا وصل نشده فهرست خالی است و چیزی تغییر نمی‌کند.
func _store_bridge() -> Node:
	var b: Node = StoreBridge.ensure(get_tree().root)
	if not b.purchase_done.is_connected(_on_store_purchase):
		b.purchase_done.connect(_on_store_purchase)
	if not b.synced.is_connected(_on_store_synced):
		b.synced.connect(_on_store_synced)
	return b


func _on_store_purchase(_pid: String, ok: bool, error: String) -> void:
	if ok:
		Sfx.play(self, "click")
		toast(Loc.t("shop_bought"), Color("9be3a0"))
	elif error != "canceled":
		Sfx.play(self, "error")
		toast(Loc.t("shop_err_" + error), Color("ff9a8a"))
	_fill_shop()
	_fill_wardrobe()


func _on_store_synced(_granted: int, _revoked: int) -> void:
	_fill_shop()
	_fill_wardrobe()


func _shop_restore() -> void:
	if StoreInfo.available():
		_store_bridge().refresh()
		toast(Loc.t("shop_waiting"), Color("d6e4ff"))
		return
	var n := Purchases.restore(Purchases.store_owned_ids())
	toast(Loc.fmt("shop_restored", [n]), Color("9be3a0"))
	_fill_shop()
	_fill_wardrobe()


func _equip_cosmetic(id: String) -> void:
	var unlocked := func(i) -> bool: return Entitlements.item_unlocked(str(i))
	var res: Dictionary = Cosmetics.equip(Settings.get_value("look", {}), id, unlocked)
	if not bool(res["ok"]):
		Sfx.play(self, "error")
		toast(Loc.err(str(res["error"])), Color("ff9a8a"))
		return
	Settings.set_value("look", res["look"])
	view.my_avatar.apply_look(res["look"])
	Sfx.play(self, "click")
	_fill_wardrobe()


func _build_menu_panel() -> void:
	_menu_panel = _panel(0.5, 0.5)
	_menu_panel.visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.custom_minimum_size = Vector2(440, 0)
	_menu_panel.add_child(v)
	v.add_child(_label(Loc.t("menu"), 30, Color("ffd24a")))
	if host_info != "":
		var hl := _label(host_info, 22, Color("9be3a0"))
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hl)
	var lang := UiTheme.button(Loc.t("language"), Vector2(0, 60))
	lang.pressed.connect(func():
		Loc.lang = "en" if Loc.lang == "fa" else "fa"
		language_changed.emit())
	v.add_child(lang)
	v.add_child(_label(Loc.t("quality"), 22))
	var q := HBoxContainer.new()
	q.add_theme_constant_override("separation", 8)
	v.add_child(q)
	for i in range(5):
		var b := UiTheme.button(Loc.t(["q_low", "q_med", "q_high", "q_great", "q_max"][i]), Vector2(0, 56))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): quality_changed.emit(i))
		q.add_child(b)
	var hlp := UiTheme.button(Loc.t("help_btn"), Vector2(0, 60))
	hlp.pressed.connect(func():
		Sfx.play(self, "click")
		_menu_panel.visible = false
		_open_help())
	v.add_child(hlp)
	var wd := UiTheme.button(Loc.t("btn_wardrobe"), Vector2(0, 60))
	wd.pressed.connect(func():
		Sfx.play(self, "click")
		_menu_panel.visible = false
		_fill_wardrobe()
		_wardrobe_panel.visible = true)
	v.add_child(wd)
	var shp := UiTheme.button(Loc.t("btn_shop"), Vector2(0, 60))
	shp.pressed.connect(func():
		Sfx.play(self, "click")
		_menu_panel.visible = false
		_fill_shop()
		_shop_panel.visible = true)
	v.add_child(shp)
	var snd := UiTheme.button("♪", Vector2(0, 56))
	snd.pressed.connect(func(): Sfx.enabled = not Sfx.enabled)
	v.add_child(snd)
	var dc := UiTheme.button(Loc.t("disconnect"), Vector2(0, 60))
	dc.pressed.connect(func(): disconnect_requested.emit())
	v.add_child(dc)
	var close := UiTheme.button(Loc.t("back"), Vector2(0, 56))
	close.pressed.connect(func(): _menu_panel.visible = false)
	v.add_child(close)


# ---------------- رفتار ----------------

## راهنمای درون‌بازی (همان پنجرهٔ صفحهٔ اصلی)؛ دکمهٔ «آموزش» آن، تور مرحله‌ای را روی HUD نشان می‌دهد.
func _open_help() -> void:
	var h := HelpPanel.make_help()
	h.tutorial_requested.connect(func():
		h.queue_free()
		_show_overlay(HelpPanel.make_tutorial()))
	_show_overlay(h)


func _show_overlay(o: Control) -> void:
	root.add_child(o)
	_interactive.append(o)   # لمس زیر پنجره به جهان نمی‌رسد



## سفر سیاره‌ای: پیش از پرداخت هزینه، وجود/ساخت‌پذیری جهان مقصد بررسی می‌شود تا بار مسافر گم نشود.
func _request_voyage(dest: String) -> void:
	var worlds := WorldSlots.load_worlds()
	var err := str(WorldSlots.resolve_voyage(worlds, dest, WorldSlots.current_id(worlds))["error"])
	if err != "":
		Sfx.play(self, "error")
		toast(Loc.err(err), Color("ff9a8a"))
		return
	client.request_voyage(dest)


func toast(text: String, color: Color = Color.WHITE) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := _label(text, 24, color)
	p.add_child(l)
	_toasts.add_child(p)
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)
	while _toasts.get_child_count() > 4:
		_toasts.get_child(0).queue_free()
		break


func _on_notice(code: String, args: Dictionary) -> void:
	match code:
		"collected":
			Sfx.play(self, "coin")
			var good_name := str(args.get("good", "wheat"))
			var msg_key := "msg_collected" if good_name == "wheat" else "msg_collected_" + good_name
			toast(Loc.fmt(msg_key, [Loc.digits(str(args["count"])), Loc.digits(str(args["earned"]))]), Color("c8f08a"))
		"ai_spawned":
			Sfx.play(self, "notify")
			toast(Loc.fmt("msg_ai_spawned", [args.get("name", ""), Loc.t("ai_arch_" + str(args.get("arch", "")))]), Color("c8f08a"))
		"ai_roster":
			var rl: Variant = args.get("list", [])
			_aw_roster = rl if rl is Array else []
			if _aw_sel < 0:
				_aw_refresh_roster()
		"ai_detail":
			var dd: Variant = args.get("d", {})
			if dd is Dictionary:
				_aw_show_detail(dd)
		"ai_templates":
			var tl: Variant = args.get("list", [])
			_ai_templates = tl if tl is Array else []
			_ai_refresh_templates()
		"ai_tpl_saved":
			Sfx.play(self, "notify")
			toast(Loc.fmt("msg_ai_tpl_saved", [str(args.get("name", ""))]), Color("c8f08a"))
		"ai_edited":
			Sfx.play(self, "notify")
			toast(Loc.fmt("msg_ai_edited", [str(args.get("name", ""))]), Color("c8f08a"))
		"ai_social":
			Sfx.play(self, "notify")
			var soc_text: String = Loc.fmt("msg_ai_" + str(args.get("kind", "alliance")), [str(args.get("a", "")), str(args.get("b", ""))])
			_aw_add_feed(soc_text)
			toast(soc_text, Color("e8c87a"))
		"absence":
			Sfx.play(self, "notify")
			var ab_text: String = Loc.fmt("msg_absence", [Loc.digits(str(args.get("days", 0))), Loc.digits(str(int(args.get("built", 0)))), Loc.digits(str(int(args.get("gathered", 0))))])
			_aw_add_feed(ab_text)
			toast(ab_text, Color("b9d8ff"))
		"ai_act":
			var act_text: String = Loc.fmt("msg_ai_act_built", [str(args.get("a", "")), Loc.t("type_" + str(args.get("type", "")))])
			_aw_add_feed(act_text)
			if _aw_toasts:
				toast(act_text, Color("b9d8ff"))
		"ride_upgraded":
			Sfx.play(self, "coin")
			var rb: int = int(args.get("id", 0))
			if client.mirror.buildings.has(rb):
				client.mirror.buildings[rb]["rides"] = int(args["rides"])
				if _info.visible and _info_id == rb:
					_fill_info(rb)
			toast(Loc.fmt("msg_ride_upgraded", [Loc.digits(str(args["rides"]))]), Color("c8f08a"))
		"job_taken":
			Sfx.play(self, "notify")
			toast(Loc.fmt("msg_job_taken", [args["employer"]]), Color("c8f08a"))
		"job_quit":
			toast(Loc.t("msg_job_quit"))
		"job_lost":
			Sfx.play(self, "error")
			toast(Loc.t("msg_job_lost"), Color("ff9a8a"))
		"wage":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_wage", [Loc.digits(str(args["amount"]))]), Color("c8f08a"))
		"employer_broke":
			toast(Loc.fmt("msg_employer_broke", [args["employer"]]), Color("ff9a8a"))
		"cleared":
			Sfx.play(self, "click")
			toast(Loc.t("msg_cleared"))
		"gathered":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_gathered", [Loc.digits(str(args["count"])), Loc.t("item_" + str(args["item"]))]), Color("c8f08a"))
		"filled":
			Sfx.play(self, "click")
			toast(Loc.fmt("msg_filled", [Loc.digits(str(args["count"])), Loc.t("item_" + str(args["item"]))]), Color("c8f08a"))
		"quest_done":
			Sfx.play(self, "coin")
			var qm := Loc.fmt("msg_quest_done", [str(args["npc"]), Loc.digits(str(args["step"])), Loc.digits(str(args["total"]))])
			if int(args["reward"]) > 0:
				qm += "  " + Loc.fmt("msg_book_reward", [Loc.digits(str(args["reward"]))])
			if str(args["bonus_item"]) != "" and int(args["bonus_n"]) > 0:
				qm += "  " + Loc.fmt("quest_bonus", [Loc.digits(str(args["bonus_n"])), Loc.t("item_" + str(args["bonus_item"]))])
			toast(qm, Color("ffd24a"))
		"book_unlock":
			Sfx.play(self, "coin" if int(args["reward"]) > 0 else "notify")
			var bmsg := Loc.fmt("msg_book_unlock", [Loc.t("book_" + str(args["id"]))])
			if int(args["reward"]) > 0:
				bmsg += "  " + Loc.fmt("msg_book_reward", [Loc.digits(str(args["reward"]))])
			if str(args.get("bonus_item", "")) != "" and int(args.get("bonus_n", 0)) > 0:
				bmsg += "  " + Loc.fmt("quest_bonus", [Loc.digits(str(args["bonus_n"])), Loc.t("item_" + str(args["bonus_item"]))])
			toast(bmsg, Color("ffd24a"))
		"npc_talk":
			_show_npc_speech(args)
			Sfx.play(self, "coin" if int(args["reward"]) > 0 else "click")
			toast(Loc.fmt("msg_npc_talk", [str(args["npc"]), Loc.digits(str(args["reward"]))]) if int(args["reward"]) > 0 else Loc.fmt("msg_npc_talk0", [str(args["npc"])]), Color("c8f08a"))
		"npc_sold":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_npc_sold", [str(args["npc"]), Loc.digits(str(args["count"])), Loc.t("item_" + str(args["item"])), Loc.digits(str(args["total"]))]), Color("c8f08a"))
		"family_hire":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_family_hire", [str(args.get("npc", ""))]), Color("c8f08a"))
			_fill_family()
		"family_fire":
			toast(Loc.fmt("msg_family_fire", [str(args.get("npc", ""))]))
			_fill_family()
		"family_marry":
			Sfx.play(self, "notify")
			toast(Loc.fmt("msg_family_marry", [str(args.get("npc", ""))]), Color("ffb6d9"))
			_fill_family()
		"family_divorce":
			toast(Loc.fmt("msg_family_divorce", [str(args.get("npc", ""))]))
			_fill_family()
		"family_birth":
			Sfx.play(self, "notify")
			toast(Loc.fmt("msg_family_birth", [str(args.get("npc", ""))]), Color("ffb6d9"))
		"family_attacked":
			Sfx.play(self, "error")
			toast(Loc.fmt("msg_family_attacked", [str(args.get("npc", ""))]), Color("ff9a8a"))
		"family_fainted":
			Sfx.play(self, "error")
			toast(Loc.fmt("msg_family_fainted", [str(args.get("npc", ""))]), Color("ff9a8a"))
		"family_recovered":
			toast(Loc.fmt("msg_family_recovered", [str(args.get("npc", ""))]), Color("c8f08a"))
		"family_child_grown":
			toast(Loc.fmt("msg_family_grown", [str(args.get("npc", ""))]), Color("c8f08a"))
		"family_hire_quit":
			toast(Loc.fmt("msg_family_quit", [str(args.get("npc", ""))]), Color("ff9a8a"))
		"npc_bought":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_npc_bought", [str(args["npc"]), Loc.digits(str(args["count"])), Loc.t("item_" + str(args["item"])), Loc.digits(str(args["total"]))]), Color("c8f08a"))
		"minigame_end":
			Sfx.play(self, "coin")
			var txt: String = Loc.fmt("msg_mg_end_reward", [Loc.digits(str(args["score"])), Loc.digits(str(args["reward"]))]) if int(args["reward"]) > 0 else Loc.fmt("msg_mg_end", [Loc.digits(str(args["score"]))])
			if bool(args["new_best"]):
				txt += " " + Loc.t("msg_mg_new_best")
			if float(args.get("time", 0.0)) > 0.0:
				txt += " " + Loc.fmt("msg_parkour_time", [Loc.digits("%.1f" % float(args["time"]))])
				if bool(args.get("new_time", false)):
					txt += " " + Loc.t("msg_parkour_new_time")
			if int(args.get("goal", 0)) > 0:
				txt += " " + Loc.t("msg_arena_won" if bool(args.get("won", true)) else "msg_arena_lost")
			if int(args["score"]) == 0 and float(args.get("time", 0.0)) <= 0.0 and args.has("goal"):
				txt += "\n" + Loc.t("msg_arena_zero_hint")
			toast(txt, Color("ffd84a"))
		"race_end":
			var rtxt: String
			if bool(args["finished"]):
				Sfx.play(self, "coin")
				var tt: String = race_time_text(int(args["time"]))
				rtxt = Loc.fmt("msg_race_end_reward", [tt, Loc.digits(str(args["reward"]))]) if int(args["reward"]) > 0 else Loc.fmt("msg_race_end", [tt])
				if bool(args.get("group", false)):
					rtxt = Loc.fmt("msg_group_rank", [Loc.digits(str(args["rank"])), Loc.digits(str(args["of"]))]) + " " + rtxt
				elif bool(args.get("boat", false)):
					rtxt = Loc.t("msg_boat_prefix") + " " + rtxt
				elif bool(args.get("car", false)):
					rtxt = Loc.t("msg_car_prefix") + " " + rtxt
				if bool(args["new_best"]):
					rtxt += " " + Loc.t("msg_race_new_best")
			else:
				Sfx.play(self, "error")
				rtxt = Loc.t("msg_race_fail")
			toast(rtxt, Color("ffd84a"))
		"npc_gift":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_npc_gift", [str(args["npc"]), Loc.t("item_" + str(args["item"]))]), Color("ffd84a"))
		"grace_lobby":
			toast(Loc.fmt("msg_grace_lobby", [str(args["host"]), Loc.digits(str(args["n"])), Loc.digits(str(args["t"]))]), Color("8fd8ff"))
		"grace_start":
			Sfx.play(self, "click")
			toast(Loc.fmt("msg_grace_start", [Loc.digits(str(args["n"]))]), Color("ffd84a"))
		"grace_cancel":
			toast(Loc.t("msg_grace_cancel"), Color("ff9a8a"))
		"unlocked":
			Sfx.play(self, "coin")
			toast(Loc.t("msg_unlocked_" + str(args["what"])), Color("ffd84a"))
		"fished":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_fished", [Loc.digits(str(args["count"]))]), Color("8fd8ff"))
		"hunted":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_hunted", [Loc.t("god_" + str(args["kind"])), Loc.digits(str(args["meat"])), Loc.digits(str(args["hide"]))]), Color("e8b27a"))
		"upgraded":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_upgraded", [Loc.t("tool_" + str(args["tool"]))]), Color("ffd84a"))
		"ate":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_ate", [Loc.t("eat_" + str(args["food"]))]), Color("c8f08a"))
		"gear_made":
			Sfx.play(self, "place")
			toast(Loc.fmt("msg_gear_made", [Loc.t("craft_" + str(args["item"]))]), Color("c8f08a"))
		"missile_hit":
			Sfx.play(self, "place")
			toast(Loc.fmt("msg_missile_hit", [int(args.get("hp", 0))]), Color("8fd8ff"))
		"ufo_down":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_ufo_down", [int(args.get("money", 0))]), Color("c8f08a"))
		"fire_near":
			Sfx.play(self, "error")
			toast(Loc.t("msg_fire_near"), Color("ffb36b"))
		"wild_died":
			Sfx.play(self, "error")
			toast(Loc.t("msg_wild_died"), Color("ff9a8a"))
		"voyage_arrived":
			Sfx.play(self, "coin")
			toast(Loc.t("msg_voyage_arrived"), Color("8fd8ff"))
		"rocket_built":
			Sfx.play(self, "coin")
			toast(Loc.t("msg_rocket_built"), Color("8fd8ff"))
		"rested":
			Sfx.play(self, "coin")
			toast(Loc.t("msg_rested"), Color("c8f08a"))
		"treasure":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_treasure", [Loc.digits(str(args["reward"]))]), Color("ffd84a"))
		"crafted":
			Sfx.play(self, "place")
			toast(Loc.fmt("msg_crafted", [Loc.digits(str(args["count"])), Loc.t("item_" + str(args["item"]))]), Color("c8f08a"))
		"sold":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_sold", [Loc.digits(str(args["count"])), Loc.t("item_" + str(args["item"])), Loc.digits(str(args["total"]))]), Color("c8f08a"))
		"bought":
			Sfx.play(self, "click")
			toast(Loc.fmt("msg_bought", [Loc.digits(str(args["count"])), Loc.t("item_" + str(args["item"])), Loc.digits(str(args["total"]))]))
		"offer_sent":
			toast(Loc.fmt("msg_offer_sent", [str(args["to"])]))
		"offer_declined":
			toast(Loc.fmt("msg_offer_declined", [str(args["to"])]), Color("ff9a8a"))
		"offer_done":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_offer_done", [Loc.digits(str(args["count"])), Loc.t("item_" + str(args["item"])), Loc.digits(str(args["price"]))]), Color("c8f08a"))
		"wrong_tool":
			Sfx.play(self, "error")
			var need := str(args.get("tool", ""))
			toast(Loc.fmt("msg_need_tool", [Loc.t("tool_" + need)]) if need != "" else Loc.err(code), Color("ff9a8a"))
		"batch_done":
			Sfx.play(self, "place")
			var bt: String = Loc.fmt("msg_batch_done", [Loc.digits(str(args["n"]))])
			if int(args.get("skipped", 0)) > 0:
				bt += " " + Loc.fmt("msg_batch_skipped", [Loc.digits(str(args["skipped"]))])
			toast(bt, Color("c8f08a"))
		"arena_created":
			Sfx.play(self, "place")
			toast(Loc.t("msg_arena_created"), Color("c8f08a"))
		"arena_rated":
			Sfx.play(self, "notify")
			toast(Loc.t("msg_arena_rated"), Color("c8f08a"))
		"species_seen":
			Sfx.play(self, "notify")
			var sm := Loc.fmt("msg_species_seen", [_species_name(str(args.get("kind", "")))])
			if int(args.get("reward", 0)) > 0:
				sm += "  " + Loc.fmt("msg_book_reward", [Loc.digits(str(int(args["reward"])))])
			toast(sm, Color("ffd84a"))
			if int(args.get("complete", 0)) != 0:
				toast(Loc.fmt("msg_species_complete", [Loc.digits(str(maxi(0, int(args["complete"]))))]), Color("ffd84a"))
		"animal_fed":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_animal_fed", [_species_name(str(args.get("kind", ""))), Loc.digits(str(int(args.get("fed", 0))))]), Color("c8f08a"))
		"species_new":
			Sfx.play(self, "notify")
			toast(Loc.fmt("msg_species_new", [Loc.t("species_" + str(args.get("kind", "")))]), Color("ffd84a"))
		"arena_started":
			toast(Loc.t("msg_arena_started_island" if bool(args.get("island", false)) else "msg_arena_started_boat" if bool(args.get("boat", false)) else "msg_arena_started_adventure" if bool(args.get("adventure", false)) else "msg_arena_started_survival" if bool(args.get("survival", false)) else "msg_arena_started_football" if bool(args.get("football", false)) else "msg_arena_started_race" if bool(args.get("race", false)) else ("msg_arena_started_parkour" if bool(args.get("parkour", false)) else "msg_arena_started_coins")), Color("ffd84a"))
		"arena_respawned":
			toast(Loc.fmt("msg_arena_respawned", [Loc.digits(str(int(FWConst.ARENA_RESPAWN_PENALTY)))]), Color("ffd84a"))
		"arena_imported":
			toast(Loc.t("msg_arena_imported"), Color("c8f08a"))
		"arena_prop_ok":
			toast(Loc.t("msg_arena_prop_ok"), Color("c8f08a"))
		"arena_bonus":
			Sfx.play(self, "coin")
			toast(Loc.fmt("msg_arena_bonus", [Loc.digits(str(int(FWConst.ARENA_BONUS_TIME)))]), Color("8ae0ff"))
		"arena_stage":
			Sfx.play(self, "notify")
			toast(Loc.fmt("msg_arena_stage", [Loc.digits(str(int(args.get("n", 0)))), Loc.digits(str(int(args.get("of", 0))))]), Color("ffd84a"))
		"arena_hit":
			Sfx.play(self, "error")
			toast(Loc.fmt("msg_arena_hit", [Loc.digits(str(int(FWConst.ARENA_OBS_PENALTY)))]), Color("ff9a8a"))
		"train_station":
			Sfx.play(self, "notify")
			toast(Loc.fmt("msg_train_station", [Loc.digits(str(int(FWConst.TRAIN_STOP_SECONDS)))]), Color("ffd84a"))
		"arena_deleted":
			toast(Loc.t("msg_arena_deleted"))
		"arena_edited":
			toast(Loc.t("msg_arena_edited"))
		"bp_saved":
			Sfx.play(self, "place")
			toast(Loc.t("msg_bp_saved"), Color("c8f08a"))
		"paste_preview":
			toast(Loc.t("msg_paste_preview"))
		"corner_set":
			toast(Loc.t("msg_corner_set"))
		"copied":
			toast(Loc.fmt("msg_copied", [Loc.digits(str(args["n"]))]), Color("c8f08a"))
		"role_set":
			toast(Loc.fmt("msg_role_set", [args["target"], Loc.role_name(str(args["role"]))]))
		"your_building_removed":
			toast(Loc.fmt("msg_your_building_removed", [args["by"]]), Color("ff9a8a"))
		"hunt_weapon":
			Sfx.play(self, "error")
			toast(Loc.err(code), Color("ff9a8a"))
			_focus_craft()
		_:
			Sfx.play(self, "error")
			toast(Loc.err(code), Color("ff9a8a"))


func _refresh_stats() -> void:
	_money.text = Loc.t("creative_badge") if client.creative else "%s %s" % [Loc.digits(str(client.money)), Loc.t("coins")]
	_clock.text = "%s   %s: %s   %s: %s" % [Loc.clock(client.world_time), Loc.t("energy"), Loc.digits(str(client.energy)), Loc.t("health"), Loc.digits(str(client.hp))]
	if not client.creative:
		_clock.text += "   %s: %s" % [Loc.t("hunger"), Loc.digits(str(client.hunger))]
	_price.text = "%s: %s  |  %s: %s" % [Loc.t("wheat_price"), Loc.digits("%.1f" % client.wheat_price),
		Loc.t("bread_price"), Loc.digits("%.1f" % client.bread_price)]
	_price.text += "  |  %s: %s  |  %s: %s" % [Loc.t("egg_price"), Loc.digits("%.1f" % client.egg_price),
		Loc.t("milk_price"), Loc.digits("%.1f" % client.milk_price)]
	_price.text += "  |  %s: %s  |  %s: %s" % [Loc.t("flour_price"), Loc.digits("%.1f" % client.flour_price),
		Loc.t("cheese_price"), Loc.digits("%.1f" % client.cheese_price)]
	_online.text = "%s: %s" % [Loc.t("online"), Loc.digits(str(client.players.size()))]
	if _info.visible and _info_id >= 0:
		_fill_info(_info_id)


func _refresh_role() -> void:
	_role.text = Loc.role_name(client.role)
	_admin_btn.visible = FWConst.is_admin(client.role)
	_space_btn.visible = FWConst.is_admin(client.role) and client.local_server != null and host_info == ""
	if not _space_btn.visible and _space_panel.visible:
		_space_panel.visible = false
	_god_btn.visible = FWConst.is_admin(client.role) and view.mode == "world"
	var ai_full: bool = FWConst.is_admin(client.role) or client.creative
	_ai_btn.visible = client.role != ""   # بازیکن عادی هم می‌تواند شخصیت‌های آشنای خود را ببیند
	if _aw_make_btn != null:
		_aw_make_btn.visible = ai_full
		_aw_go_btn.visible = ai_full
		_aw_follow_btn.visible = ai_full
	if not ai_full:
		view.ai_markers = false
	elif ai_full and _aw_marker_btn != null and not view.ai_markers and bool(Settings.get_value("ai_markers", true)):
		view.ai_markers = true
	if not _god_btn.visible and _civ_panel.visible:
		_civ_panel.visible = false
	if not _ai_btn.visible and _ai_panel.visible:
		_ai_panel.visible = false
	if not _ai_btn.visible and _aw_panel.visible:
		_aw_panel.visible = false
		view.follow_npc_id = -1
	if not _god_btn.visible and _god_panel.visible:
		_toggle_god()


func _process(delta: float) -> void:
	_stat_acc += delta
	if _stat_acc > 0.4:
		_stat_acc = 0.0
		_refresh_stats()
		_jump_btn.visible = view.can_hop() or view.hopping
	_update_mg_bar()
	_update_race_bar()
	_update_race_bar()
	_mine_acc += delta
	if _mine_acc > 0.25:
		_mine_acc = 0.0
		var nid: String = view.near_mine_id()
		_mine_btn.visible = nid != ""
		_mine_btn.text = Loc.t("enter_house") if nid.begins_with("h") else Loc.t("enter_mine")


func _update_mode_btn() -> void:
	_mode_btn.text = Loc.t("world_mode") if view.mode == "life" else Loc.t("life_mode")


func _update_view_btn() -> void:
	_view_btn.text = Loc.t("view_third") if view.first_person else Loc.t("view_first")
	_view_btn.visible = view.mode == "life"


func _on_mode_changed(_m: String) -> void:
	_update_mode_btn()
	_update_view_btn()
	_tools_btn.visible = view.mode == "life"
	_mg_btn.visible = view.mode == "life"
	_race_btn.visible = view.mode == "life"
	_arena_btn.visible = view.mode == "life"
	_fly_btn.visible = view.mode == "life" and client.creative and not client.boating and not client.mounted and not client.driving
	_jump_btn.visible = view.can_hop()
	_boat_btn.visible = view.mode == "life"
	_fish_btn.visible = view.mode == "life"
	_hunt_btn.visible = view.mode == "life"
	_horse_btn.visible = view.mode == "life"
	_train_btn.visible = view.mode == "life"
	_refresh_missile_btn()
	_car_btn.visible = view.mode == "life"
	_refresh_role()
	if view.mode == "world":
		_set_tools_visible(false)
	if view.mode == "world":
		toast(Loc.t("world_mode"))
	else:
		toast(Loc.t("life_mode"))


func _toggle_build() -> void:
	if view.inside_id > 0 or client.mine_id != "":
		return
	Sfx.play(self, "click")
	var on := not _palette.visible
	_palette.visible = on
	_info.visible = false
	if on:
		_set_tools_visible(false)
		view.set_tool("hand")
		_select_type("house")
	else:
		view.set_build_type("")


func _select_type(t: String, collapse: bool = false) -> void:
	Sfx.play(self, "click")
	if t != "" and collapse:
		_palette_grid.visible = false
		_palette_more.visible = true
	elif not collapse:
		_palette_grid.visible = true
		_palette_more.visible = false
	if t != "":
		_god_panel.visible = false
		view.set_god_kind("")
		for g in _god_btns:
			_god_btns[g].button_pressed = false
	for k in _type_btns:
		_type_btns[k].button_pressed = (k == t)
	view.set_build_type(t)


func _on_ghost_changed(err: String) -> void:
	if view.build_type == "":
		return
	if view.ghost_cell.x < 0:
		_hint.text = Loc.t("tap_to_place")
		_hint.add_theme_color_override("font_color", Color("d6e4ff"))
	elif err == "":
		_hint.text = "✓ " + Loc.t("ghost_ok")
		_hint.add_theme_color_override("font_color", Color("a8f0a0"))
	else:
		_hint.text = Loc.err(err)
		_hint.add_theme_color_override("font_color", Color("ff9a8a"))
	_confirm_btn.disabled = (view.ghost_cell.x < 0 or err != "")


func _on_building_tapped(id: int) -> void:
	if id < 0 or not client.mirror.buildings.has(id):
		_info.visible = false
		return
	_info_id = id
	_fill_info(id)
	_info.visible = true


func _fill_info(id: int) -> void:
	if not client.mirror.buildings.has(id):
		_info.visible = false
		return
	var b: Dictionary = client.mirror.buildings[id]
	_info_title.text = Loc.t("type_" + str(b["type"]))
	var body := "%s: %s" % [Loc.t("owner"), b["owner"]]
	if FWConst.PRODUCERS.has(str(b["type"])):
		body += "\n%s: %s" % [Loc.t("stock"), Loc.digits(str(int(b["stock"])))]
	if b["type"] == "bakery":
		body += "\n%s: %s" % [Loc.t("market_wheat"), Loc.digits(str(int(client.market_stock["wheat"])))]
	if b["type"] == "park":
		body += "\n%s: %s" % [Loc.t("rides_label"), Loc.digits(str(int(b.get("rides", FWConst.PARK_RIDES_START))))]
	_info_body.text = body
	var mine: bool = b["owner"] == client.my_name
	var rides: int = int(b.get("rides", FWConst.PARK_RIDES_START))
	_info_upgrade.visible = mine and b["type"] == "park" and rides < FWConst.PARK_RIDES_MAX
	_info_upgrade.text = Loc.fmt("ride_upgrade_btn", [FWConst.PARK_RIDE_COST * rides])
	_info_collect.visible = mine and FWConst.PRODUCERS.has(str(b["type"]))
	_info_enter.visible = FWConst.ENTERABLE.has(str(b["type"])) and (mine or str(b["type"]) != "house")
	var employed_here: bool = client.job_id == id
	if employed_here:
		body += "\n" + Loc.t("job_here")
		_info_body.text = body
	_info_job.visible = employed_here or (not mine and FWConst.JOB_TYPES.has(str(b["type"])))
	_info_job.text = Loc.t("job_quit_btn") if employed_here else Loc.t("job_take")
	_info_demolish.visible = mine or FWConst.is_admin(client.role)


func _toggle_chat() -> void:
	Sfx.play(self, "click")
	_chat_row.visible = not _chat_row.visible
	if _chat_row.visible:
		_chat_input.grab_focus()


func _send_chat() -> void:
	var t := _chat_input.text.strip_edges()
	if t != "":
		client.send_chat(t)
	_chat_input.text = ""
	_chat_input.release_focus()
	_chat_row.visible = false


func _on_chat(from_name: String, text: String) -> void:
	var color := "ffd24a" if from_name == client.my_name else "9ad0ff"
	_chat_lines.append("[color=#%s]%s:[/color] %s" % [color, from_name, text.replace("[", "［")])
	while _chat_lines.size() > 6:
		_chat_lines.pop_front()
	_chat_log.text = ""
	_chat_log.append_text("\n".join(_chat_lines))
	if from_name != client.my_name:
		Sfx.play(self, "notify")


func _on_audit(entries: Array) -> void:
	var lines: Array = []
	for e in entries:
		lines.append("#%d %s → %s %s" % [int(e["n"]), e["actor"], e["action"], JSON.stringify(e["detail"])])
	_admin_log.text = ""
	_admin_log.append_text("\n".join(lines))
