class_name HUD
extends CanvasLayer
# HUD в стиле технической телеметрии: тёмные панели с тонкой обводкой, круговой
# спидометр с рисками и красной зоной, лог ударов, показания кузова. Шрифт — тот же,
# что в главном меню (UiTheme.sans_font), веса как в меню: заголовки 700, значения 700,
# подписи 500–600, циферблат 800.

signal menu_requested
signal resume_requested
signal restart_requested
signal settings_requested
signal replay_requested
signal replay_step_requested(dir: int)
signal replay_play_requested
signal replay_rate_requested(dir: int)
signal replay_shot_requested
signal replay_load_requested
signal replay_export_requested
signal replay_exit_requested
signal photo_requested
signal photo_shot_requested
signal photo_hide_requested
signal photo_reset_requested
signal photo_exit_requested

const PANEL_BG := Color(0.045, 0.055, 0.075, 0.72)
const PANEL_LINE := UiTheme.LINE
const DIM := UiTheme.DIM
const OK := Color(0.42, 0.88, 0.55)
const WARN := Color(0.96, 0.74, 0.24)
const BAD := Color(0.95, 0.32, 0.24)
const ACCENT := UiTheme.AMBER
const A0 := 135.0        # начало дуги спидометра, градусы
const SWEEP := 270.0
# Предел шкалы кузова — не константа, а физический потолок вмятины этого кузова
# (MAX_DEPTH_RATIO · высота): с фиксированным 0.25 м шкала упиралась в 100% на
# первом же серьёзном ударе и переставала что-либо показывать.
const SLIP_FULL := 0.45      # доля бокового увода, при которой шин уже нет

class Gauge extends Control:
	var speed := 0.0
	var vmax := 220.0
	var font: Font
	var accent := Color(0.45, 0.8, 0.95)
	var nitro := 1.0             # доля бака форсажа
	var nitro_hot := false       # горит ли прямо сейчас
	var modern := false          # новый стиль: тонкая дуга, без цифр шкалы и заливки

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(size.x, size.y) * 0.42
		var track_w := 4.0 if modern else 7.0
		draw_circle(c, r * 1.10, Color(0.03, 0.04, 0.06, 0.5 if modern else 0.78))
		draw_arc(c, r * 1.08, 0, TAU, 96, Color(1, 1, 1, 0.10), 1.0)
		draw_arc(c, r, deg_to_rad(A0), deg_to_rad(A0 + SWEEP), 96, Color(1, 1, 1, 0.09), track_w)
		draw_arc(c, r, deg_to_rad(A0 + SWEEP * 0.86), deg_to_rad(A0 + SWEEP), 32, Color(0.9, 0.25, 0.2, 0.42), track_w)
		for k in 21:
			var t := float(k) / 20.0
			var a := deg_to_rad(A0 + SWEEP * t)
			var d := Vector2(cos(a), sin(a))
			var major := k % 5 == 0
			var inner := r * (0.86 if major else 0.92)
			var ta := (0.35 if major else 0.14) if modern else (0.5 if major else 0.2)
			draw_line(c + d * inner, c + d * r * 0.985, Color(1, 1, 1, ta), 2.0 if major else 1.0)
			if major and font != null and not modern:
				var lbl := str(int(round(vmax * t / 10.0) * 10))
				draw_string(font, c + d * r * 0.66 - Vector2(14, -5), lbl,
					HORIZONTAL_ALIGNMENT_CENTER, 28, 12, Color(1, 1, 1, 0.45))
		var tt := clampf(speed / maxf(1.0, vmax), 0.0, 1.0)
		# дуга в фирменном янтаре и «прогорает» к красному только у отсечки:
		# зелёно-жёлтый градиент остался от прежнего HUD и спорил с меню
		var col := ACCENT.lerp(BAD, clampf((tt - 0.78) / 0.22, 0.0, 1.0))
		if tt > 0.002:
			draw_arc(c, r, deg_to_rad(A0), deg_to_rad(A0 + SWEEP * tt), 96, col, track_w)
			# метка текущего значения — точка на дуге. Стрелку через центр убрали: она
			# переходила через цифры, которые теперь стоят в нижней пустоте шкалы
			var na := deg_to_rad(A0 + SWEEP * tt)
			draw_circle(c + Vector2(cos(na), sin(na)) * r, 3.5 if modern else 4.5, Color(1, 1, 1, 0.9))
		# Кольцо форсажа внутри шкалы: полное — бак полон, убывает на глазах, оранжевое —
		# газ подан и нитро горит. Отдельный виджет вешать некуда: спидометр уже занял
		# угол, а ресурс обязан быть виден без догадок.
		var a0 := deg_to_rad(A0)
		var nr := r * 0.78
		draw_arc(c, nr, a0, a0 + deg_to_rad(SWEEP), 96, Color(1, 1, 1, 0.10), 3.0 if modern else 4.0)
		if nitro > 0.002:
			var ncol := Color(1.0, 0.55, 0.16, 0.95) if nitro_hot else accent
			draw_arc(c, nr, a0, a0 + deg_to_rad(SWEEP * clampf(nitro, 0.0, 1.0)), 96, ncol, 3.0 if modern else 4.0)
		if font != null:
			# цифра скорости — внутри циферблата, в нижней пустоте дуги (шкала начинается на
			# 135° и кончается на 45°, снизу она разомкнута). Отдельная Label под циферблатом
			# ложилась ровно на стрелку и на сам круг.
			draw_string(font, c + Vector2(-70, r * 0.22), "%d" % int(speed),
				HORIZONTAL_ALIGNMENT_CENTER, 140, 44, Color(1, 1, 1, 0.95))
			draw_string(font, c + Vector2(-70, r * 0.22 + 46), I18n.t("КМ/Ч"),
				HORIZONTAL_ALIGNMENT_CENTER, 140, 12, DIM)
			draw_string(font, c + Vector2(-70, r * 1.14), I18n.t("НИТРО"),
				HORIZONTAL_ALIGNMENT_CENTER, 140, 11, Color(1, 1, 1, 0.35))

var _car: CarRig
var _gauge: Gauge
var _rows: Array[Label] = []
var _v_peak: Label           # пик перегрузки за заезд
var _v_dents: Label          # сколько вмятин на кузове
var _v_deform: Label         # доля предельной вмятины, %
var _v_grip: Label           # сколько шины ещё держат, %
var _log_lines: Array[Label] = []
var _log: Array[String] = []
var _stat_top: Label
var _stat_count: Label
var _tip_label: Label
var _fps_label: Label
var _deform_bg: ColorRect
var _deform_fill: ColorRect
var _slip_bg: ColorRect
var _slip_fill: ColorRect
var _deform := 0.0
# Геймплейные панели гаснем на паузе: сводка уже есть в колонке паузы, а поверх
# них наводить мышь нечему — экран паузы должен быть чистым, как в BeamNG
var _gameplay: Array[Control] = []
var _root: Control = null
var _gm: GameManager = null
var _debug: Control = null
var _fps_panel: Control = null
var _paused_ui := false
var _deform_full := 0.25
# Порядок строк telemetry-панели: заголовок, линейка акцента, две строки показаний,
# потом две подписанные шкалы. Все отступы кратны 6 px — панель читается колонкой.
var _deform_area := Rect2(UiTheme.fx(14), UiTheme.fx(112), UiTheme.fx(272), UiTheme.fx(6))
var _slip_area := Rect2(UiTheme.fx(14), UiTheme.fx(152), UiTheme.fx(272), UiTheme.fx(6))
var _pause_panel: Control
var _pause_label: Label
var _run_stats: Label
var _buttons: Array[Button] = []
# Полоса реплея: отдельный слой поверх игровых панелей, но НЕ под карточкой паузы —
# реплей смотрит на живой мир, поэтому телеметрия должна оставаться видимой.
var _replay_panel: Control
var _replay_title: Label
var _replay_info: Label
var _replay_fill: ColorRect
var _replay_load_btn: Button   # «ПРОШЛЫЙ»: виден, когда сохранённый повтор этой карты лежит на диске
var _replay_buttons: Array[Button] = []
var _photo_panel: Control
var _photo_info: Label
var _photo_buttons: Array[Button] = []
var _panels_hidden := false
var _photo_on := false
var _start_ms := 0
var _prev_kmh := 0.0
var _g := 0.0
var _peak_g := 0.0
var _tip_until := 0
# Окно кадра считается по реальным тикам ОС: Process-delta масштабируется
# Engine.time_scale, и в слоу-мо EMA по 1/dt показывал троекратно завышенный FPS.
var _fps_avg := 60.0
var _fps_frames := 0
var _fps_win_ms := -1     # −1 = «окно ещё не открыто»: 0 был бы легальным тиком на старте
# Стиль ездового HUD из настроек: 1 — новый, 0 — классика. При смене дерево
# перестраивается (_rebuild), а состояние ниже перекладывается в новые узлы —
# публичный API HUD при этом остаётся прежним для GameManager и тестов.
var _modern := false
var _style_int := 0
var _stat_crashes := 0
var _stat_top_val := 0.0
var _lap_on := false
var _lap_cur := INF
var _lap_best_val := 0.0
var _lap_n := 0
var _fps_on := true
var _replay_on := false
var _tip_text := ""
var _run_stats_text := ""

func _ready() -> void:
	layer = 10
	_start_ms = Time.get_ticks_msec()
	_style_int = int(Settings.hud_style)
	_modern = _style_int == 1
	var root := Control.new()
	root.name = "Root"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_root = root
	_build_tree()
	Settings.changed.connect(_on_settings_changed)

func _build_tree() -> void:
	_build_speedo(_root)
	_build_telemetry(_root)
	_build_lap(_root)
	_build_crash_log(_root)
	_build_fps(_root)
	_build_banners(_root)
	_build_pause(_root)
	_build_replay(_root)
	_build_photo(_root)

# Смена стиля в настройках (в т.ч. из паузы): дерево собирается заново под новый
# стиль, а попадавшие в HUD значения переносятся из переменных состояния.
func _on_settings_changed() -> void:
	var s := int(Settings.hud_style)
	if s == _style_int: return
	_style_int = s
	_modern = s == 1
	_rebuild()

func _rebuild() -> void:
	if _root == null: return
	if _debug != null:
		_root.remove_child(_debug)
		_gameplay.erase(_debug)
		_debug.queue_free()
		_debug = null
	for c in _root.get_children():
		_root.remove_child(c)
		c.queue_free()
	_gameplay.clear()
	_rows.clear()
	_log_lines.clear()
	_buttons.clear()
	_replay_buttons.clear()
	_photo_buttons.clear()
	_build_tree()
	if _car != null: bind(_car)
	_render_log()
	set_crash_stats(_stat_crashes, _stat_top_val)
	set_lap_visible(_lap_on)
	set_lap_info(_lap_cur, _lap_best_val, _lap_n)
	if _run_stats_text != "": _run_stats.text = I18n.t(_run_stats_text)
	if _tip_text != "" and Time.get_ticks_msec() < _tip_until:
		_tip_label.text = I18n.t(_tip_text)
		_tip_label.visible = true
	if _replay_panel != null: _replay_panel.visible = _replay_on
	if _replay_load_btn != null: _replay_load_btn.visible = _replay_on and _replay_tape_available
	if _pause_panel != null: _pause_panel.visible = _paused_ui
	_sync_debug()
	_apply_visibility()
	set_fps_visible(_fps_on)

func _render_log() -> void:
	for i in _log_lines.size():
		_log_lines[i].text = _log[i] if i < _log.size() else ""

func _style(sb_corner := 10) -> StyleBoxFlat:
	# тот же язык, что у панелей меню: скругление 10, мягкая тень, тонкая обводка —
	# HUD и меню должны читаться одним интерфейсом
	var sb := StyleBoxFlat.new()
	# Новый стиль — площе: прозрачнее фон и тонкая тень, старое оформление без изменений.
	sb.bg_color = Color(PANEL_BG.r, PANEL_BG.g, PANEL_BG.b, 0.55) if _modern else PANEL_BG
	sb.set_border_width_all(1)
	sb.border_color = PANEL_LINE
	sb.set_corner_radius_all(sb_corner)
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 4 if _modern else 10
	sb.shadow_offset = Vector2(0, 3)
	sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 10; sb.content_margin_bottom = 10
	return sb

# Круги: панель появляется только на картах с линией старт/финиш.
var _lap_panel: Panel
var _lap_time: Label
var _lap_best: Label

func _build_lap(root: Control) -> void:
	if _modern:
		# Пилюля по центру сверху: только время круга и лучший круг — заголовок
		# и линейка здесь не нужны, а центр верха на гоночных картах свободен.
		_lap_panel = Panel.new()
		_lap_panel.name = "LapPanel"
		_lap_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_lap_panel.offset_left = UiTheme.fx(-85); _lap_panel.offset_right = UiTheme.fx(85)
		_lap_panel.offset_top = UiTheme.fx(16); _lap_panel.offset_bottom = UiTheme.fx(66)
		_lap_panel.add_theme_stylebox_override("panel", _style(16))
		_lap_panel.visible = false
		root.add_child(_lap_panel)
		_gameplay.append(_lap_panel)
		_lap_time = _label(Vector2(0, 4), 16, Color.WHITE, 700)
		_lap_time.size = Vector2(UiTheme.fx(170), UiTheme.fx(24))
		_lap_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lap_panel.add_child(_lap_time)
		_lap_best = _label(Vector2(0, 28), 11, DIM, 500)
		_lap_best.size = Vector2(UiTheme.fx(170), UiTheme.fx(18))
		_lap_best.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lap_panel.add_child(_lap_best)
		return
	_lap_panel = Panel.new()
	_lap_panel.name = "LapPanel"
	_lap_panel.position = Vector2(UiTheme.fx(24), UiTheme.fx(196))
	_lap_panel.size = Vector2(UiTheme.fx(300), UiTheme.fx(72))
	_lap_panel.add_theme_stylebox_override("panel", _style())
	_lap_panel.visible = false
	root.add_child(_lap_panel)
	_gameplay.append(_lap_panel)
	var title := _label(Vector2(14, 8), 12, ACCENT, 700)
	I18n.bind(title, "КРУГИ")
	_lap_panel.add_child(title)
	_rule(_lap_panel, ACCENT)
	_lap_time = _label(Vector2(14, 42), 18, Color.WHITE, 700)
	_lap_time.size = Vector2(UiTheme.fx(272), UiTheme.fx(24))
	_lap_panel.add_child(_lap_time)
	_lap_best = _label(Vector2(14, 60), 12, DIM, 500)
	_lap_best.size = Vector2(UiTheme.fx(272), UiTheme.fx(18))
	_lap_panel.add_child(_lap_best)

func set_lap_visible(v: bool) -> void:
	_lap_on = v
	if _lap_panel != null: _lap_panel.visible = v

func set_lap_info(cur: float, best: float, lap_n: int) -> void:
	_lap_cur = cur
	_lap_best_val = best
	_lap_n = lap_n
	if _lap_time == null: return
	_lap_time.text = I18n.t("КРУГ %d") % lap_n + "  " + LapTracker.fmt_time(cur) if is_finite(cur) else "—"
	if is_finite(best) and best > 0.0:
		_lap_best.text = I18n.t("ЛУЧШИЙ") + "  " + LapTracker.fmt_time(best)
	else:
		_lap_best.text = ""

func set_lap_best(best: float) -> void:
	if _lap_best == null: return
	if is_finite(best) and best > 0.0:
		_lap_best_val = best
		_lap_best.text = I18n.t("ЛУЧШИЙ") + "  " + LapTracker.fmt_time(best)

func _label(pos: Vector2, size_px: int, color: Color = Color.WHITE, weight := 500) -> Label:
	var l := Label.new()
	# Позиция приходит в дизайн-пикселях и масштабируется здесь: раньше метки
	# стояли в сырых пикселях, панели удваивались ступенью, а текст — нет —
	# на второй ступени (4K-экраны) текст сминался у края, и линейки ложились
	# поверх него (issue #10).
	l.position = Vector2(UiTheme.fx(pos.x), UiTheme.fx(pos.y))
	l.add_theme_font_override("font", UiTheme.sans_font(weight))
	l.add_theme_font_size_override("font_size", UiTheme.px(size_px))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", UiTheme.px(4))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _row(panel: Control, y: float, title: String) -> Label:
	var t := _label(Vector2(14, y), 12, DIM, 600)
	I18n.bind(t, title)
	panel.add_child(t)
	var v := _label(Vector2(0, y - 2), 16, Color.WHITE, 700)
	v.size = Vector2(panel.size.x - UiTheme.fx(28), UiTheme.fx(22))
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(v)
	_rows.append(t)
	return v

# Подпись шкалы слева и её процент справа, над самой полосой.
func _caption(panel: Control, y: float, title: String) -> Label:
	var v := _label(Vector2(0, y - 2), 12, DIM, 600)
	v.size = Vector2(panel.size.x - UiTheme.fx(28), UiTheme.fx(18))
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(v)
	var t := _label(Vector2(14, y), 12, DIM, 600)
	I18n.bind(t, title)
	panel.add_child(t)
	return v

# Тонкая янтарная линейка под заголовком панели: тот же акцент, что в меню и
# навигации, — HUD обязан читаться частью одного интерфейса, а не отдельной темой.
func _rule(panel: Control, _accent: Color) -> void:
	var r := ColorRect.new()
	r.color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.55)
	r.position = Vector2(UiTheme.fx(14), UiTheme.fx(30))
	r.size = Vector2(panel.size.x - UiTheme.fx(28), UiTheme.fx(2))
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(r)

func _build_speedo(root: Control) -> void:
	_gauge = Gauge.new()
	_gauge.font = UiTheme.sans_font(800)
	_gauge.modern = _modern
	if _modern:
		# Новый стиль: спидометр справа внизу, полоса телеметрии — слева внизу;
		# на минимальной ширине окна (800) они не встречаются: полоса кончается
		# на 524, спидометр начинается с 544.
		_gauge.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
		_gauge.offset_left = UiTheme.fx(-256); _gauge.offset_right = UiTheme.fx(-68)
		_gauge.offset_top = UiTheme.fx(-236); _gauge.offset_bottom = UiTheme.fx(-48)
	else:
		# якорь на нижний левый угол: при другом аспекте окна (canvas_items+expand)
		# логическая высота растёт, и без якоря круг повис бы в середине кадра
		_gauge.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		_gauge.offset_left = UiTheme.fx(28); _gauge.offset_right = UiTheme.fx(260)
		_gauge.offset_top = UiTheme.fx(-280); _gauge.offset_bottom = UiTheme.fx(-48)
	root.add_child(_gauge)
	_gameplay.append(_gauge)

# Новый стиль телеметрии: одна полоса внизу слева, четыре ячейки в ряд —
# ПИК и ВМЯТИНЫ значениями, КУЗОВ и СЦЕПЛЕНИЕ подписью со значением и полосой.
# Те же _v_*-ссылки и шкалы, что в классической панели: _process не знает,
# какой стиль нарисован.
func _build_telemetry_modern(root: Control) -> void:
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.offset_left = UiTheme.fx(24); panel.offset_right = UiTheme.fx(524)
	panel.offset_top = UiTheme.fx(-122); panel.offset_bottom = UiTheme.fx(-24)
	panel.add_theme_stylebox_override("panel", _style())
	root.add_child(panel)
	_gameplay.append(panel)
	var title := _label(Vector2(14, 6), 11, ACCENT, 700)
	I18n.bind(title, "ТЕЛЕМЕТРИЯ")
	panel.add_child(title)
	_rule(panel, ACCENT)
	_deform_area = Rect2(UiTheme.fx(250), UiTheme.fx(84), UiTheme.fx(104), UiTheme.fx(6))
	_slip_area = Rect2(UiTheme.fx(368), UiTheme.fx(84), UiTheme.fx(104), UiTheme.fx(6))
	var caps := ["ПИК ПЕРЕГРУЗКИ", "ВМЯТИНЫ", "КУЗОВ", "СЦЕПЛЕНИЕ"]
	for i in 4:
		var x := 14.0 + float(i) * 118.0
		var cap := _label(Vector2(x, 38), 11, DIM, 600)
		I18n.bind(cap, String(caps[i]))
		panel.add_child(cap)
		if i < 2:
			var v := _label(Vector2(x, 54), 17, Color.WHITE, 700)
			v.size = Vector2(UiTheme.fx(104), UiTheme.fx(22))
			panel.add_child(v)
			if i == 0: _v_peak = v
			else: _v_dents = v
		else:
			var v2 := _label(Vector2(x, 36), 12, Color.WHITE, 600)
			v2.size = Vector2(UiTheme.fx(104), UiTheme.fx(18))
			v2.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			panel.add_child(v2)
			if i == 2: _v_deform = v2
			else: _v_grip = v2
	_deform_fill = ColorRect.new()
	_deform_fill.color = OK
	_deform_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deform_fill.position = _deform_area.position
	_deform_fill.size = Vector2(0, _deform_area.size.y)
	panel.add_child(_deform_fill)
	_deform_bg = ColorRect.new()
	_deform_bg.color = Color(1, 1, 1, 0.09)
	_deform_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deform_bg.position = _deform_area.position - Vector2(UiTheme.fx(1), UiTheme.fx(1))
	_deform_bg.size = _deform_area.size + Vector2(2, 2)
	panel.add_child(_deform_bg)
	panel.move_child(_deform_fill, panel.get_child_count() - 1)
	_slip_fill = ColorRect.new()
	_slip_fill.color = OK
	_slip_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip_fill.position = _slip_area.position
	_slip_fill.size = Vector2(_slip_area.size.x, _slip_area.size.y)
	panel.add_child(_slip_fill)
	_slip_bg = ColorRect.new()
	_slip_bg.color = Color(1, 1, 1, 0.09)
	_slip_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip_bg.position = _slip_area.position - Vector2(UiTheme.fx(1), UiTheme.fx(1))
	_slip_bg.size = _slip_area.size + Vector2(2, 2)
	panel.add_child(_slip_bg)
	panel.move_child(_slip_fill, panel.get_child_count() - 1)

func _build_telemetry(root: Control) -> void:
	if _modern:
		_build_telemetry_modern(root)
		return
	var panel := Panel.new()
	panel.position = Vector2(UiTheme.fx(24), UiTheme.fx(24))
	panel.size = Vector2(UiTheme.fx(300), UiTheme.fx(164))
	panel.add_theme_stylebox_override("panel", _style())
	root.add_child(panel)
	_gameplay.append(panel)
	var title := _label(Vector2(14, 8), 12, ACCENT, 700)
	I18n.bind(title, "ТЕЛЕМЕТРИЯ")
	panel.add_child(title)
	_rule(panel, ACCENT)
	# Из панели убрано то, что не меняется в заезде или дублирует другое показание:
	# габарит длины (величина машины, читается один раз), максимальная глубина вмятины
	# — то же самое рассказывает шкала «кузов» — и текущая перегрузка: мигает на кочках,
	# а для аварии есть журнал ударов и пик.
	_v_peak = _row(panel, 42, "ПИК ПЕРЕГРУЗКИ")
	_v_dents = _row(panel, 68, "ВМЯТИНЫ")
	var cap := _caption(panel, 94, "КУЗОВ")
	var cap2 := _caption(panel, 134, "СЦЕПЛЕНИЕ")
	_v_deform = cap
	_v_grip = cap2
	# Шкала деформации кузова: доля глубины самой большой вмятины от предельной.
	# Показание «суммарного отклонения вершин» для этого не годится — там сотни метров
	# на сильный краш, и степень разрушения по нему не читается.
	# Два ColorRect вместо отрисовки: свой обработчик draw падает на null canvas_item,
	# когда панель уже выгружается вместе со сценой.
	_deform_fill = ColorRect.new()
	_deform_fill.color = OK
	_deform_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deform_fill.position = _deform_area.position
	_deform_fill.size = Vector2(0, _deform_area.size.y)
	panel.add_child(_deform_fill)
	_deform_bg = ColorRect.new()
	_deform_bg.color = Color(1, 1, 1, 0.09)
	_deform_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deform_bg.position = _deform_area.position - Vector2(UiTheme.fx(1), UiTheme.fx(1))
	_deform_bg.size = _deform_area.size + Vector2(2, 2)
	panel.add_child(_deform_bg)
	panel.move_child(_deform_fill, panel.get_child_count() - 1)
	_slip_fill = ColorRect.new()
	_slip_fill.color = OK
	_slip_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip_fill.position = _slip_area.position
	_slip_fill.size = Vector2(_slip_area.size.x, _slip_area.size.y)
	panel.add_child(_slip_fill)
	_slip_bg = ColorRect.new()
	_slip_bg.color = Color(1, 1, 1, 0.09)
	_slip_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slip_bg.position = _slip_area.position - Vector2(UiTheme.fx(1), UiTheme.fx(1))
	_slip_bg.size = _slip_area.size + Vector2(2, 2)
	panel.add_child(_slip_bg)
	panel.move_child(_slip_fill, panel.get_child_count() - 1)

func _build_crash_log(root: Control) -> void:
	if _modern:
		# Тот же журнал, уже́ и площе: 260 px вместо 300 — содержимое прежнее,
		# а у пилюли кругов по центру верха края не сталкиваются даже на 800 px.
		var panel_m := Panel.new()
		panel_m.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		panel_m.offset_left = UiTheme.fx(-284); panel_m.offset_right = UiTheme.fx(-24)
		panel_m.offset_top = UiTheme.fx(16); panel_m.offset_bottom = UiTheme.fx(176)
		panel_m.add_theme_stylebox_override("panel", _style(8))
		root.add_child(panel_m)
		_gameplay.append(panel_m)
		var title_m := _label(Vector2(14, 8), 12, ACCENT, 700)
		I18n.bind(title_m, "ЖУРНАЛ УДАРОВ")
		panel_m.add_child(title_m)
		_rule(panel_m, ACCENT)
		var cap_m := _label(Vector2(14, 42), 12, DIM, 600)
		I18n.bind(cap_m, "ЛУЧШИЙ УДАР")
		panel_m.add_child(cap_m)
		_stat_top = _label(Vector2(0, 38), 20, Color.WHITE, 700)
		_stat_top.text = "—"
		_stat_top.size = Vector2(UiTheme.fx(232), UiTheme.fx(26))
		_stat_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		panel_m.add_child(_stat_top)
		_stat_count = _label(Vector2(14, 68), 12, DIM, 600)
		I18n.bind(_stat_count, "УДАРОВ: 0")
		panel_m.add_child(_stat_count)
		for i in 4:
			var l := _label(Vector2(14, 92 + i * 18), 13, Color(0.82, 0.86, 0.92))
			l.text = ""
			l.size = Vector2(UiTheme.fx(232), UiTheme.fx(18))
			panel_m.add_child(l)
			_log_lines.append(l)
		return
	var panel := Panel.new()
	# правый верхний угол якорем: на широких окнах логическая ширина растёт,
	# и без якоря панель осталась бы висеть в середине неба
	panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = UiTheme.fx(-324); panel.offset_right = UiTheme.fx(-24)
	panel.offset_top = UiTheme.fx(24); panel.offset_bottom = UiTheme.fx(184)
	panel.add_theme_stylebox_override("panel", _style())
	root.add_child(panel)
	_gameplay.append(panel)
	var title := _label(Vector2(14, 8), 12, ACCENT, 700)
	I18n.bind(title, "ЖУРНАЛ УДАРОВ")
	panel.add_child(title)
	_rule(panel, ACCENT)
	var cap := _label(Vector2(14, 42), 12, DIM, 600)
	I18n.bind(cap, "ЛУЧШИЙ УДАР")
	panel.add_child(cap)
	_stat_top = _label(Vector2(0, 38), 20, Color.WHITE, 700)
	_stat_top.text = "—"
	_stat_top.size = Vector2(UiTheme.fx(272), UiTheme.fx(26))
	_stat_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	panel.add_child(_stat_top)
	_stat_count = _label(Vector2(14, 68), 12, DIM, 600)
	I18n.bind(_stat_count, "УДАРОВ: 0")
	panel.add_child(_stat_count)
	for i in 4:
		var l := _label(Vector2(14, 88 + i * 17), 13, Color(0.82, 0.86, 0.92))
		l.text = ""
		l.size = Vector2(UiTheme.fx(272), UiTheme.fx(18))
		panel.add_child(l)
		_log_lines.append(l)

func _build_banners(root: Control) -> void:
	# никакого баннера «УДАР» поверх экрана: только подсказка и журнал в панели
	if _modern:
		# Новый стиль: подсказка якорится к низу над полосой телеметрии, —
		# в классике она стоит на фиксированных 596 px от верха экрана.
		_tip_label = _label(Vector2(0, 0), 20, ACCENT, 600)
		_tip_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_tip_label.offset_left = UiTheme.fx(0); _tip_label.offset_right = UiTheme.fx(0)
		_tip_label.offset_top = UiTheme.fx(-158); _tip_label.offset_bottom = UiTheme.fx(-126)
		_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_tip_label.visible = false
		root.add_child(_tip_label)
		_gameplay.append(_tip_label)
		return
	_tip_label = _label(Vector2(0, 596), 22, ACCENT, 600)
	_tip_label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_tip_label.offset_left = UiTheme.fx(0); _tip_label.offset_right = UiTheme.fx(0)
	_tip_label.offset_top = UiTheme.fx(596); _tip_label.offset_bottom = UiTheme.fx(628)
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.visible = false
	root.add_child(_tip_label)
	_gameplay.append(_tip_label)

# Счётчик кадров в правом нижнем углу: там раньше была строка с раскладкой клавиш,
# которую игрок попросил убрать — подсказки о кнопках теперь живут в меню паузы.
func _build_fps(root: Control) -> void:
	var panel := Panel.new()
	panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	if _modern:
		# Пилюля над новым спидометром: тот теперь справа внизу, и счётчик
		# кадров живёт над ним, а не в левом нижнем углу классики.
		panel.offset_left = UiTheme.fx(-208); panel.offset_right = UiTheme.fx(-68)
		panel.offset_top = UiTheme.fx(-272); panel.offset_bottom = UiTheme.fx(-240)
	else:
		panel.offset_left = UiTheme.fx(-240); panel.offset_right = UiTheme.fx(-24)
		panel.offset_top = UiTheme.fx(-48); panel.offset_bottom = UiTheme.fx(-16)
	panel.add_theme_stylebox_override("panel", _style(8))
	root.add_child(panel)
	_fps_panel = panel
	_gameplay.append(panel)
	_fps_label = _label(Vector2(8, 6), 13 if _modern else 14, Color.WHITE, 600)
	_fps_label.size = Vector2(UiTheme.fx(124 if _modern else 200), UiTheme.fx(20))
	_fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_fps_label.text = "— FPS"
	panel.add_child(_fps_label)

func _build_pause(root: Control) -> void:
	_pause_panel = Control.new()
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_panel.visible = false
	root.add_child(_pause_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.03, 0.05, 0.72)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# затемнение обязано съедать клики: иначе кнопка «В МЕНЮ» под overlay всё ещё
	# получает мышь, пока игра на паузе
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_pause_panel.add_child(dim)
	# BeamNG-образная пауза: не карточка по центру поверх мира, а левая колонка —
	# мир за спиной остаётся видимым, список действий читается как главное меню
	var card := Panel.new()
	card.position = Vector2(UiTheme.fx(48), UiTheme.fx(120))
	card.size = Vector2(UiTheme.fx(380), UiTheme.fx(608))   # ровно под шесть строк меню: пустого хвоста быть не должно
	card.add_theme_stylebox_override("panel", _style(8))
	_pause_panel.add_child(card)
	_pause_label = _label(Vector2(24, 24), 40, Color.WHITE, 800)
	I18n.bind(_pause_label, "ПАУЗА")
	_pause_label.size = Vector2(UiTheme.fx(332), UiTheme.fx(52))
	card.add_child(_pause_label)
	var rule := ColorRect.new()
	rule.color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.45)
	rule.position = Vector2(UiTheme.fx(24), UiTheme.fx(88))
	rule.size = Vector2(UiTheme.fx(200), UiTheme.fx(2))
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(rule)
	_run_stats = _label(Vector2(24, 102), 14, DIM)
	I18n.bind(_run_stats, "В РЕЖИМЕ ОЖИДАНИЯ")
	_run_stats.size = Vector2(UiTheme.fx(332), UiTheme.fx(60))
	_run_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(_run_stats)
	var rows := [
		["ПРОДОЛЖИТЬ", _resume_cb],
		["НАСТРОЙКИ", _settings_cb],
		["РЕПЛЕЙ УДАРА", _replay_cb],
		["ФОТОМОД", _photo_cb],
		["ЗАПУСТИТЬ ЗАНОВО", _restart_cb],
		["В ГЛАВНОЕ МЕНЮ", _menu_cb],
	]
	for i in rows.size():
		var b := _button(rows[i][0] as String)
		b.position = Vector2(UiTheme.fx(24), UiTheme.fx(196 + i * 64))
		b.size = Vector2(UiTheme.fx(332), UiTheme.fx(56))
		(b.pressed as Signal).connect(rows[i][1] as Callable)
		card.add_child(b)
		_buttons.append(b)

# Полоса управления реплеем: время, прогресс и шесть кнопок. Панель лежит поперёк
# нижнего края, но не задевает ни спидометр (слева снизу), ни счётчик кадров
# (справа снизу) — h_hud_layout меряет наложения числами, а не глазками.
func _build_replay(root: Control) -> void:
	var panel := Panel.new()
	panel.name = "ReplayBar"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -UiTheme.fx(434)
	panel.offset_right = UiTheme.fx(434)
	panel.offset_top = -UiTheme.fx(130)
	panel.offset_bottom = -UiTheme.fx(34)
	panel.visible = false
	panel.add_theme_stylebox_override("panel", _style(8))
	root.add_child(panel)
	_replay_panel = panel
	_replay_title = _label(Vector2(14, 8), 14, ACCENT, 800)
	I18n.bind(_replay_title, "РЕПЛЕЙ")
	panel.add_child(_replay_title)
	_replay_info = _label(Vector2(120, 8), 13, Color.WHITE, 600)
	I18n.bind(_replay_info, "0.00 / 0.00 с")
	panel.add_child(_replay_info)
	var bg := ColorRect.new()
	bg.color = Color(1, 1, 1, 0.10)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.position = Vector2(UiTheme.fx(14), UiTheme.fx(30))
	bg.size = Vector2(UiTheme.fx(840), UiTheme.fx(4))
	panel.add_child(bg)
	_replay_fill = ColorRect.new()
	_replay_fill.color = ACCENT
	_replay_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_replay_fill.position = bg.position
	_replay_fill.size = Vector2(0, bg.size.y)
	panel.add_child(_replay_fill)
	# Видео живёт в строке заголовка: девять кнопок в нижнем ряду не влезают в
	# 868-пиксельную панель, а переносить ряд ломает и фокус, и замер раскладки.
	var video := Button.new()
	I18n.bind(video, "ВИДЕО")
	video.position = Vector2(UiTheme.fx(756), UiTheme.fx(2))
	video.size = Vector2(UiTheme.fx(100), UiTheme.fx(26))
	video.focus_mode = Control.FOCUS_ALL
	video.add_theme_font_size_override("font_size", UiTheme.px(12))
	(video.pressed as Signal).connect(func() -> void: replay_export_requested.emit())
	panel.add_child(video)
	var rows := [
		["◀ ШАГ", func() -> void: replay_step_requested.emit(-1)],
		["ПАУЗА/ПУСК", _replay_play_cb],
		["ШАГ ▶", func() -> void: replay_step_requested.emit(1)],
		["МЕДЛЕННЕЕ", func() -> void: replay_rate_requested.emit(-1)],
		["БЫСТРЕЕ", func() -> void: replay_rate_requested.emit(1)],
		["СНИМОК", func() -> void: replay_shot_requested.emit()],
		["ПРОШЛЫЙ", func() -> void: replay_load_requested.emit()],
		["ВЫХОД", _replay_exit_cb],
	]
	for i in rows.size():
		var b := Button.new()
		I18n.bind(b, rows[i][0] as String)
		b.position = Vector2(UiTheme.fx(14 + i * 106), UiTheme.fx(42))
		b.size = Vector2(UiTheme.fx(96), UiTheme.fx(44))
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size", UiTheme.px(13))
		(b.pressed as Signal).connect(rows[i][1] as Callable)
		panel.add_child(b)
		_replay_buttons.append(b)
		# «ПРОШЛЫЙ» виден только когда на диске лежит сохранённый повтор этой карты:
		# кнопка есть всегда, чтобы порядок биндов и фокуса не переезжал
		if String(rows[i][0]) == "ПРОШЛЫЙ": _replay_load_btn = b
	# «ВИДЕО» добавляется последней: set_replay_ui ставит фокус на индекс 1
	# («ПАУЗА/ПУСК»), и этот индекс не должен сдвигаться из-за новой кнопки.
	_replay_buttons.append(video)

func set_replay_ui(v: bool) -> void:
	_replay_on = v
	if _replay_panel == null: return
	_replay_panel.visible = v
	if _replay_load_btn != null: _replay_load_btn.visible = v and _replay_tape_available
	if v and not _replay_buttons.is_empty():
		_replay_buttons[1].grab_focus()     # фокус на «ПАУЗА/ПУСК»: стрелками дальше шаг и скорость

var _replay_tape_available := false

# Панель рисуется при сборке HUD, когда файл ещё не проверишь — доступность
# «ПРОШЛОГО» приходит отдельно, при открытии повторов.
func set_replay_tape_available(v: bool) -> void:
	_replay_tape_available = v
	if _replay_load_btn != null: _replay_load_btn.visible = v and _replay_panel != null and _replay_panel.visible

func set_replay_info(t: float, total: float, rate: float, playing: bool, dents: int) -> void:
	if _replay_info == null: return
	_replay_info.text = I18n.t("%.2f / %.2f с · ×%.2f · %s · вмятин %d") % [
		t, total, rate, I18n.t("ИДЁТ") if playing else I18n.t("СТОП"), dents]
	var span := maxf(total, 1e-3)
	_replay_fill.size = Vector2(UiTheme.fx(652) * clampf(t / span, 0.0, 1.0), UiTheme.fx(4))

func replay_button(label: String) -> Button:
	for b in _replay_buttons:
		if b.text == I18n.t(label): return b
	return null

func replay_ui_visible() -> bool:
	return _replay_panel != null and _replay_panel.visible

func _replay_cb() -> void: replay_requested.emit()
func _replay_play_cb() -> void: replay_play_requested.emit()
func _replay_exit_cb() -> void: replay_exit_requested.emit()

# Полоса фотомода: снимок, спрятать интерфейс, сброс вида, выход. Кадр обязан
# получаться чистым, поэтому «БЕЗ HUD» гаснит и эту полосу тоже — и подпись
# говорит, каким клавишем возвращать интерфейс.
func _build_photo(root: Control) -> void:
	var panel := Panel.new()
	panel.name = "PhotoBar"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -UiTheme.fx(300)
	panel.offset_right = UiTheme.fx(300)
	panel.offset_top = -UiTheme.fx(120)
	panel.offset_bottom = -UiTheme.fx(34)
	panel.visible = false
	panel.add_theme_stylebox_override("panel", _style(8))
	root.add_child(panel)
	_photo_panel = panel
	_photo_info = _label(Vector2(14, 8), 13, Color.WHITE, 600)
	I18n.bind(_photo_info, "ФОТОМОД")
	panel.add_child(_photo_info)
	var rows := [
		["СНИМОК", func() -> void: photo_shot_requested.emit()],
		["БЕЗ HUD", func() -> void: photo_hide_requested.emit()],
		["СБРОС ВИДА", func() -> void: photo_reset_requested.emit()],
		["ВЫХОД", func() -> void: photo_exit_requested.emit()],
	]
	for i in rows.size():
		var b := Button.new()
		I18n.bind(b, rows[i][0] as String)
		b.position = Vector2(UiTheme.fx(14 + i * 144), UiTheme.fx(36))
		b.size = Vector2(UiTheme.fx(136), UiTheme.fx(44))
		b.focus_mode = Control.FOCUS_ALL
		b.add_theme_font_size_override("font_size", UiTheme.px(13))
		(b.pressed as Signal).connect(rows[i][1] as Callable)
		panel.add_child(b)
		_photo_buttons.append(b)

func set_photo_ui(v: bool) -> void:
	if _photo_panel == null: return
	_photo_on = v
	_apply_visibility()
	if v and not _photo_buttons.is_empty():
		_photo_buttons[0].grab_focus()

func set_photo_info(text: String) -> void:
	if _photo_info == null: return
	_photo_info.text = I18n.t(text)

func photo_button(label: String) -> Button:
	for b in _photo_buttons:
		if b.text == I18n.t(label): return b
	return null

func photo_ui_visible() -> bool:
	return _photo_panel != null and _photo_panel.visible

# Интерфейс прячется целиком и на снимок: панели телеметрии, журнала, счётчика
# кадров и полоса фотомода. Сам HUD-слой остаётся на месте — пересобирать сцену
# ради кадра не за чем.
func set_panels_hidden(v: bool) -> void:
	_panels_hidden = v
	_apply_visibility()

func _apply_visibility() -> void:
	for c in _gameplay:
		if is_instance_valid(c): c.visible = not _paused_ui and not _panels_hidden
	if _photo_panel != null: _photo_panel.visible = _photo_on and not _panels_hidden

func _photo_cb() -> void: photo_requested.emit()

func _button(text: String) -> Button:
	# плоская строка как в навигации меню: янтарная полоса слева на фокусе/наведении
	var b := UiTheme.nav_item(text)
	b.add_theme_font_size_override("font_size", UiTheme.px(20))
	b.add_theme_color_override("font_color", Color(0.92, 0.93, 0.95))
	return b

func bind(car: CarRig) -> void:
	_car = car
	# Шкала спидометра обязана быть конечной: у машины без потолка скорости
	# стрелка всё равно должна иметь куда доезжать.
	_gauge.vmax = (car.params.vmax_kmh * 1.05) if is_finite(car.params.vmax_kmh) else 600.0
	_gauge.accent = car.params.accent_color
	_deform_full = DentBody.MAX_DEPTH_RATIO * car.params.height

func attach_debug(g: GameManager) -> void:
	_gm = g
	_sync_debug()
	Settings.changed.connect(_sync_debug)

# Оверлей живёт ровно столько, сколько настройка: при выключении он убирается из
# дерева и из списка панелей, иначе h_hud_layout считал бы его наездом на HUD.
func _sync_debug() -> void:
	if Settings.debug_mode:
		if _debug != null or _gm == null or _root == null: return
		_debug = preload("res://scripts/ui/debug_overlay.gd").new()
		(_debug as Node).setup(_gm, self)
		_root.add_child(_debug)
		_gameplay.append(_debug)
	elif _debug != null:
		_gameplay.erase(_debug)
		_debug.queue_free()
		_debug = null

# F2 обрабатывает HUD, а не оверлей: выключенный оверлей не существует в дереве,
# и включать себя было бы некому. Служебная клавиша уступает игроку: если F2
# назначена его действию, нажатие не должно дёргать отладчик (та же уступчивость,
# что у фотомода с F5).
func _unhandled_input(ev: InputEvent) -> void:
	# Служебная клавиша уступает игроку: если он назначил F2 своему действию,
	# нажатие не должно дёргать отладчик. Своё действие исключаем — иначе
	# «владелец» находится всегда и клавиша мертва.
	if ev.is_action_pressed("debug_toggle") and InputRouter.find_owner(ev, "debug_toggle") == "":
		Settings.set_value("debug_mode", not Settings.debug_mode)
		get_viewport().set_input_as_handled()

# Zone token in the log: a front hit and a side hit at the same speed are
# different crashes, and the player asked to see that difference without
# opening the replay. The zone comes from CarRig, which classifies the impact
# point it already reports; no extra physics query is made here.
func impact_zone_label(zone: String) -> String:
	match zone:
		CarRig.ZONE_REAR: return "ХВОСТ"
		CarRig.ZONE_SIDE: return "БОРТ"
		CarRig.ZONE_ROOF: return "КРЫША"
		CarRig.ZONE_UNDER: return "ДНО"
		_: return "ЛОБ"

func log_impact(kmh: float, zone := "front") -> void:
	var secs := (Time.get_ticks_msec() - _start_ms) / 1000
	var zone_txt := ""
	if Settings.show_impact_zone:
		zone_txt = I18n.t(impact_zone_label(zone))
	if zone_txt != "":
		_log.push_front(I18n.fmt("%02d:%02d   %s   %3d КМ/Ч", [
			secs / 60, secs % 60, zone_txt, int(kmh)]))
	else:
		_log.push_front(I18n.fmt("%02d:%02d   %3d КМ/Ч", [
			secs / 60, secs % 60, int(kmh)]))
	if _log.size() > 4: _log.resize(4)
	_render_log()

# Пик держим за всю попытку (подпись «ПИК ПЕРЕГРУЗКИ»): сбрасываем его только на
# новом заезде, а не на каждом ударе, иначе шкала показывала бы максимум между
# двумя авариями, а не худший перегрузок заезда.
func debug_g() -> Dictionary:
	# Окно для отладочного оверлея: g-нагрузка живёт здесь, в HUD, и оверлей должен
	# читать её из источника, а не пересчитывать по истории скоростей.
	return {"live": _g, "peak": _peak_g}

func reset_run() -> void:
	_peak_g = 0.0
	_g = 0.0
	_prev_kmh = 0.0
	_start_ms = Time.get_ticks_msec()
	# Журнал ударов переживает рестарт, если его не обнулить: счётчик показывает
	# «УДАРОВ: 0», а под ним висят строки с прошлыми скоростями и временем.
	_log.clear()
	for l in _log_lines:
		l.text = ""

func set_crash_stats(crashes: int, top: float) -> void:
	_stat_crashes = crashes
	_stat_top_val = top
	_stat_count.text = I18n.t("УДАРОВ: %d") % crashes
	_stat_top.text = (I18n.t("%d км/ч") % int(top)) if top > 0 else "—"
	_stat_top.add_theme_color_override("font_color", ACCENT if top > 0 else Color.WHITE)

func show_tip(text: String) -> void:
	_tip_text = text
	_tip_label.text = I18n.t(text)
	_tip_label.visible = text != ""
	_tip_until = Time.get_ticks_msec() + 2500

func set_paused(v: bool) -> void:
	_pause_panel.visible = v
	_paused_ui = v
	_apply_visibility()
	if v and not _buttons.is_empty():
		_buttons[0].grab_focus()

func set_run_stats(text: String) -> void:
	_run_stats_text = text
	_run_stats.text = I18n.t(text)

# Кнопки меню паузы наружу нужны тестам и внешним экранам: искать их по тексту,
# а не по индексу, — иначе любой порядок кнопок ломает чужой код. Ярлык — ключ
# локализации: работает и в русской, и в английской раскладке.
func pause_button(label: String) -> Button:
	for b in _buttons:
		if b.text == I18n.t(label): return b
	return null

func _resume_cb() -> void: resume_requested.emit()
func _settings_cb() -> void: settings_requested.emit()
func _restart_cb() -> void: restart_requested.emit()
func _menu_cb() -> void: menu_requested.emit()

# Счётчик кадров включается настройкой: на слабом GPU сам факт отрисовки панели —
# лишняя работа, которую игрок вправе отключить.
func set_fps_visible(v: bool) -> void:
	_fps_on = v
	if _fps_label != null:
		_fps_label.visible = v
		# на паузе панель счётчика остаётся спрятанной, пока настройка не применена вне паузы
		if _fps_panel != null: _fps_panel.visible = v and not _paused_ui

func _process(dt: float) -> void:
	if _fps_label != null and _fps_label.visible:
		_fps_frames += 1
		var now := Time.get_ticks_msec()
		if _fps_win_ms < 0: _fps_win_ms = now
		var span := now - _fps_win_ms
		# окно в реальных мс, счёт кадров в нём: dt из _process домножен на
		# Engine.time_scale, и в слоу-мо прежний EMA завышал кадры втрое.
		# Закрытие по 30 кадрам — страховка для режимов, где 250 мс реального
		# времени не настаивают и к моменту чтения счётчик молчал бы «— FPS»
		if span >= 250 or _fps_frames >= 30:
			_fps_avg = _fps_frames * 1000.0 / maxf(float(span), 1.0)
			_fps_frames = 0
			_fps_win_ms = now
			_fps_label.text = I18n.fmt("%3d FPS · %.1f мс", [int(round(_fps_avg)), 1000.0 / maxf(_fps_avg, 0.001)])
			_fps_label.modulate = OK if _fps_avg > 50.0 else (WARN if _fps_avg > 30.0 else BAD)
	if _car == null or _car.chassis == null: return
	var kmh := _car.speed_kmh()
	_gauge.speed = kmh
	_gauge.nitro = _car.nitro_fraction()
	# On a replay the boost flag comes from the recorded hot flag, not the tank
	# level: by the end of a run the tank is almost never empty, and the ring
	# would burn through the whole replay, which the recording never had.
	_gauge.nitro_hot = _car.nitro_active if not _car.replaying else _car.replay_hot
	_gauge.queue_redraw()
	# На реплее перегрузку не считаем: это производная по реальному времени кадра,
	# а проигрывание идёт в ×0.25 — из него получилось бы другое g, чем было в заезде,
	# и оно бы отравило пик заезда.
	if dt > 0.0 and not _car.replaying:
		var inst := (kmh - _prev_kmh) / 3.6 / dt / 9.81
		_g = lerpf(_g, clampf(inst, -3.0, 6.0), 0.25)
	_prev_kmh = kmh
	# Текущую перегрузку на панель не выносим: она дёргается на каждой кочке, а игрок
	# читает по ней только одно — была ли авария. Для аварии есть пик и журнал.
	_peak_g = maxf(_peak_g, absf(_g))
	_v_peak.text = "%.2f g" % _peak_g
	_v_peak.modulate = BAD if _peak_g > 3.0 else Color.WHITE
	if _car.body != null:
		_v_dents.text = str(_car.body.dent_count)
		var d: float = _car.body.max_depth
		var t: float = clampf(d / _deform_full, 0.0, 1.0)
		_v_deform.text = "%d%%" % int(round(t * 100.0))
		if absf(d - _deform) > 1e-4:
			_deform = d
			_deform_fill.size.x = maxf(0.0, (_deform_bg.size.x - UiTheme.fx(2)) * t)
			_deform_fill.color = OK.lerp(WARN, clampf(t * 2.0, 0.0, 1.0)).lerp(BAD, clampf((t - 0.6) / 0.4, 0.0, 1.0))
	# Индикатор сцепления: полоса показывает, сколько шины ещё держат, и краснеет
	# раньше, чем занос становится виден по следам резины.
	var grip := 1.0 - _car.slip
	_v_grip.text = "%d%%" % int(round(clampf(grip, 0.0, 1.0) * 100.0))
	_slip_fill.size.x = maxf(0.0, (_slip_bg.size.x - UiTheme.fx(2)) * grip)
	_slip_fill.color = BAD.lerp(WARN, clampf(grip * 2.0, 0.0, 1.0)).lerp(OK, clampf((grip - 0.5) * 2.0, 0.0, 1.0))
	if _tip_label.visible and _tip_until > 0 and Time.get_ticks_msec() > _tip_until:
		_tip_label.visible = false
