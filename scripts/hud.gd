class_name Hud
extends CanvasLayer

var player: Player
var root: Control
var coin_label: Label
var level_label: Label
var inv_label: Label
var mission_title: Label
var mission_text: Label
var mission_bar: ProgressBar
var hint_label: Label
var toast_label: Label
var dialog_panel: PanelContainer
var dialog_name: Label
var dialog_text: Label
var dialog_timer := 0.0
var toast_timer := 0.0
var jump_btn: Panel
var act_btn: Panel
var pause_btn: Button
var joy_base: Panel
var joy_knob: Panel
var pause_menu: Control
var pause_missions: Label
var joy_idx := -1
var cam_idx := -1
var joy_origin := Vector2.ZERO


func _ready() -> void:
    add_to_group("hud")
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 10
    root = Control.new()
    root.set_anchors_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(root)
    _build_top()
    _build_controls()
    _build_messages()
    _build_pause()
    Game.coins_changed.connect(_on_changed)
    Game.missions_changed.connect(_refresh)
    Game.inventory_changed.connect(_refresh)
    Game.toast.connect(toast_msg)
    _refresh()


func _on_changed(_v: int) -> void:
    _refresh()


# ---------------------------------------------------------------- build
func _build_top() -> void:
    var left := PanelContainer.new()
    left.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.45), 14))
    left.position = Vector2(14, 12)
    root.add_child(left)
    var vb := VBoxContainer.new()
    left.add_child(vb)
    coin_label = UIKit.label("Coins: 0", 28, Color(1, 0.85, 0.2))
    level_label = UIKit.label("Level 1", 18)
    inv_label = UIKit.label("Items: none", 18, Color(0.8, 0.95, 1.0))
    vb.add_child(coin_label)
    vb.add_child(level_label)
    vb.add_child(inv_label)

    var mp := PanelContainer.new()
    mp.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.45), 14))
    mp.set_anchors_preset(Control.PRESET_CENTER_TOP)
    mp.offset_left = -230
    mp.offset_right = 230
    mp.offset_top = 12
    root.add_child(mp)
    var mv := VBoxContainer.new()
    mp.add_child(mv)
    mission_title = UIKit.label("Mission", 24, Color(1, 0.7, 0.25))
    mission_text = UIKit.label("", 18)
    mission_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    mission_text.custom_minimum_size = Vector2(430, 0)
    mission_bar = ProgressBar.new()
    mission_bar.show_percentage = false
    mission_bar.custom_minimum_size = Vector2(430, 16)
    mv.add_child(mission_title)
    mv.add_child(mission_text)
    mv.add_child(mission_bar)

    pause_btn = UIKit.button("II", Vector2(70, 70), Color(0.15, 0.15, 0.2))
    pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    pause_btn.offset_left = -84
    pause_btn.offset_right = -14
    pause_btn.offset_top = 12
    pause_btn.offset_bottom = 82
    pause_btn.pressed.connect(_toggle_pause)
    root.add_child(pause_btn)


func _round_btn(text: String, l: float, t: float, r: float, b: float, color: Color) -> Panel:
    var p := Panel.new()
    p.add_theme_stylebox_override("panel", UIKit.box(color, 100, 0, Color(1, 1, 1, 0.7), 4))
    p.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
    p.offset_left = l
    p.offset_top = t
    p.offset_right = r
    p.offset_bottom = b
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    var lb := UIKit.label(text, 24)
    lb.set_anchors_preset(Control.PRESET_FULL_RECT)
    lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
    p.add_child(lb)
    root.add_child(p)
    return p


func _build_controls() -> void:
    jump_btn = _round_btn("JUMP", -190, -190, -60, -60, Color(0.2, 0.5, 0.9, 0.55))
    act_btn = _round_btn("ACTION", -340, -150, -230, -40, Color(0.95, 0.5, 0.1, 0.55))
    joy_base = Panel.new()
    joy_base.add_theme_stylebox_override("panel", UIKit.box(Color(1, 1, 1, 0.15), 100, 0, Color(1, 1, 1, 0.5), 3))
    joy_base.size = Vector2(160, 160)
    joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(joy_base)
    joy_knob = Panel.new()
    joy_knob.add_theme_stylebox_override("panel", UIKit.box(Color(1, 1, 1, 0.45), 100))
    joy_knob.size = Vector2(70, 70)
    joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(joy_knob)
    _reset_joy()


func _build_messages() -> void:
    hint_label = UIKit.label("", 24, Color(1, 0.95, 0.6))
    hint_label.add_theme_stylebox_override("normal", UIKit.box(Color(0, 0, 0, 0.5), 12))
    hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    hint_label.offset_left = -200
    hint_label.offset_right = 200
    hint_label.offset_top = -250
    hint_label.offset_bottom = -205
    hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hint_label.visible = false
    root.add_child(hint_label)

    toast_label = UIKit.label("", 26, Color(1, 1, 1))
    toast_label.add_theme_stylebox_override("normal", UIKit.box(Color(0.1, 0.4, 0.15, 0.85), 14))
    toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
    toast_label.offset_left = -330
    toast_label.offset_right = 330
    toast_label.offset_top = 120
    toast_label.offset_bottom = 175
    toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    toast_label.visible = false
    root.add_child(toast_label)

    dialog_panel = PanelContainer.new()
    dialog_panel.add_theme_stylebox_override("panel", UIKit.box(Color(0.05, 0.05, 0.1, 0.85), 16, 14, Color(0.95, 0.6, 0.15), 3))
    dialog_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
    dialog_panel.offset_left = -330
    dialog_panel.offset_right = 330
    dialog_panel.offset_top = -200
    dialog_panel.offset_bottom = -60
    dialog_panel.visible = false
    root.add_child(dialog_panel)
    var dv := VBoxContainer.new()
    dialog_panel.add_child(dv)
    dialog_name = UIKit.label("", 24, Color(1, 0.7, 0.25))
    dialog_text = UIKit.label("", 22)
    dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dialog_text.custom_minimum_size = Vector2(620, 0)
    dv.add_child(dialog_name)
    dv.add_child(dialog_text)


func _build_pause() -> void:
    pause_menu = Control.new()
    pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
    pause_menu.visible = false
    root.add_child(pause_menu)
    var dim := ColorRect.new()
    dim.color = Color(0, 0, 0, 0.65)
    dim.set_anchors_preset(Control.PRESET_FULL_RECT)
    pause_menu.add_child(dim)
    var center := CenterContainer.new()
    center.set_anchors_preset(Control.PRESET_FULL_RECT)
    pause_menu.add_child(center)
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", UIKit.box(Color(0.1, 0.12, 0.2, 0.95), 20, 20, Color(0.95, 0.6, 0.15), 3))
    center.add_child(panel)
    var hb := HBoxContainer.new()
    hb.add_theme_constant_override("separation", 30)
    panel.add_child(hb)

    var left := VBoxContainer.new()
    left.add_child(UIKit.label("MISSIONS", 28, Color(1, 0.7, 0.25)))
    pause_missions = UIKit.label("", 20)
    pause_missions.custom_minimum_size = Vector2(430, 0)
    pause_missions.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    left.add_child(pause_missions)
    hb.add_child(left)

    var right := VBoxContainer.new()
    right.add_theme_constant_override("separation", 10)
    right.add_child(UIKit.label("PAUSED", 36, Color(1, 0.95, 0.8)))
    right.add_child(UIKit.slider_row("Music", float(Game.settings["music"]), _on_music))
    right.add_child(UIKit.slider_row("Sound", float(Game.settings["sfx"]), _on_sfx))
    right.add_child(UIKit.label("Graphics quality", 20))
    var qrow := HBoxContainer.new()
    qrow.add_theme_constant_override("separation", 8)
    var names := ["Low", "Medium", "High"]
    for i in 3:
        var qb := UIKit.button(names[i], Vector2(110, 50), Color(0.25, 0.35, 0.6))
        qb.add_theme_font_size_override("font_size", 20)
        qb.pressed.connect(_set_quality.bind(i))
        qrow.add_child(qb)
    right.add_child(qrow)
    var resume := UIKit.button("RESUME", Vector2(360, 60), Color(0.2, 0.6, 0.3))
    resume.pressed.connect(_toggle_pause)
    right.add_child(resume)
    var menu := UIKit.button("MAIN MENU", Vector2(360, 60), Color(0.7, 0.25, 0.15))
    menu.pressed.connect(_to_menu)
    right.add_child(menu)
    hb.add_child(right)


# ---------------------------------------------------------------- actions
func _on_music(v: float) -> void:
    Game.settings["music"] = v
    Game.apply_volumes()


func _on_sfx(v: float) -> void:
    Game.settings["sfx"] = v
    Game.apply_volumes()


func _set_quality(i: int) -> void:
    Game.settings["quality"] = i
    var w := get_tree().current_scene
    if w != null and w.has_method("apply_quality"):
        w.call("apply_quality")
    toast_msg("Graphics set. Fully applied on next start of the village.")


func _to_menu() -> void:
    get_tree().paused = false
    Game.save_game()
    Game.joy = Vector2.ZERO
    get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _toggle_pause() -> void:
    var p := not get_tree().paused
    get_tree().paused = p
    pause_menu.visible = p
    Game.joy = Vector2.ZERO
    joy_idx = -1
    cam_idx = -1
    _reset_joy()
    if p:
        var lines: PackedStringArray = []
        for m in Game.missions:
            var st := "[DONE]" if m["done"] else "%d/%d" % [m["progress"], m["goal"]]
            lines.append("%s  %s\n   %s" % [m["title"], st, m["desc"]])
        pause_missions.text = "\n".join(lines)
        Game.save_game()


func say(who: String, text: String) -> void:
    dialog_name.text = who
    dialog_text.text = text
    dialog_panel.visible = true
    dialog_timer = 5.0


func toast_msg(text: String) -> void:
    toast_label.text = text
    toast_label.visible = true
    toast_timer = 3.5


func _refresh() -> void:
    coin_label.text = "Coins: %d" % Game.coins
    level_label.text = "Level %d    Missions %d/%d" % [Game.level(), Game.completed_count(), Game.missions.size()]
    var m: Dictionary = Game.missions[Game.selected_mission]
    mission_title.text = str(m["title"]) + ("  [DONE]" if m["done"] else "")
    mission_text.text = "%s  (%d/%d)" % [m["desc"], m["progress"], m["goal"]]
    mission_bar.max_value = float(m["goal"])
    mission_bar.value = float(m["progress"])
    var items: PackedStringArray = []
    for k in Game.inventory:
        items.append("%s x%d" % [k, int(Game.inventory[k])])
    inv_label.text = "Items: " + (", ".join(items) if items.size() > 0 else "none")


func _process(delta: float) -> void:
    if toast_timer > 0.0:
        toast_timer -= delta
        if toast_timer <= 0.0:
            toast_label.visible = false
    if dialog_timer > 0.0:
        dialog_timer -= delta
        if dialog_timer <= 0.0:
            dialog_panel.visible = false
    var best: Node = null
    if player != null and not get_tree().paused:
        best = player.nearest_interactable()
    hint_label.visible = best != null and not dialog_panel.visible
    if best != null:
        hint_label.text = "ACTION: " + str(best.get("hint"))


# ---------------------------------------------------------------- input
func _hit(c: Control, pos: Vector2) -> bool:
    return c.get_global_rect().has_point(pos)


func _default_joy_center() -> Vector2:
    return Vector2(160, get_viewport().get_visible_rect().size.y - 150)


func _reset_joy() -> void:
    Game.joy = Vector2.ZERO
    var c := _default_joy_center()
    joy_base.position = c - joy_base.size / 2.0
    joy_knob.position = c - joy_knob.size / 2.0
    joy_origin = c


func _update_joy(pos: Vector2) -> void:
    var d := pos - joy_origin
    var r := 75.0
    if d.length() > r:
        d = d.normalized() * r
    var v := d / r
    if v.length() < 0.12:
        v = Vector2.ZERO
    Game.joy = v
    joy_knob.position = joy_origin + d - joy_knob.size / 2.0


func _input(event: InputEvent) -> void:
    if event is InputEventKey:
        var k: InputEventKey = event
        if k.pressed and not k.echo:
            match k.keycode:
                KEY_ESCAPE:
                    _toggle_pause()
                KEY_SPACE:
                    if player != null and not get_tree().paused:
                        player.jump()
                KEY_E:
                    if player != null and not get_tree().paused:
                        player.try_action()
        return
    if get_tree().paused or player == null:
        return
    var vs := get_viewport().get_visible_rect().size
    if event is InputEventScreenTouch:
        var st: InputEventScreenTouch = event
        if st.pressed:
            if _hit(pause_btn, st.position):
                return
            if _hit(jump_btn, st.position):
                player.jump()
            elif _hit(act_btn, st.position):
                player.try_action()
            elif st.position.x < vs.x * 0.45 and joy_idx == -1:
                joy_idx = st.index
                joy_origin = st.position
                joy_base.position = joy_origin - joy_base.size / 2.0
                _update_joy(st.position)
            elif st.position.x >= vs.x * 0.45 and cam_idx == -1:
                cam_idx = st.index
        else:
            if st.index == joy_idx:
                joy_idx = -1
                _reset_joy()
            if st.index == cam_idx:
                cam_idx = -1
    elif event is InputEventScreenDrag:
        var sd: InputEventScreenDrag = event
        if sd.index == joy_idx:
            _update_joy(sd.position)
        elif sd.index == cam_idx:
            player.cam_yaw -= sd.relative.x * 0.008
            player.cam_pitch = clampf(player.cam_pitch + sd.relative.y * 0.005, 0.1, 1.0)
