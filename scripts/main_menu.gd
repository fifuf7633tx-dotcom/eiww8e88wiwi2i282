extends Control

var content: Control
var hero_holder: Node3D
var confirm_reset := false


func _ready() -> void:
    _build_background()
    _build_preview()
    content = MarginContainer.new()
    content.set_anchors_preset(Control.PRESET_LEFT_WIDE)
    content.offset_left = 50
    content.offset_right = 660
    content.offset_top = 20
    content.offset_bottom = -20
    add_child(content)
    _show("main")


func _process(delta: float) -> void:
    if hero_holder != null:
        hero_holder.rotation.y += delta * 0.8


func _build_background() -> void:
    var g := Gradient.new()
    g.colors = PackedColorArray([Color(0.1, 0.15, 0.4), Color(0.95, 0.5, 0.25), Color(1.0, 0.85, 0.4)])
    g.offsets = PackedFloat32Array([0.0, 0.7, 1.0])
    var gt := GradientTexture2D.new()
    gt.gradient = g
    gt.fill_from = Vector2(0.5, 0.0)
    gt.fill_to = Vector2(0.5, 1.0)
    gt.width = 8
    gt.height = 256
    var tr := TextureRect.new()
    tr.texture = gt
    tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    tr.stretch_mode = TextureRect.STRETCH_SCALE
    tr.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(tr)
    var back := Polygon2D.new()
    back.color = Color(0.35, 0.3, 0.5)
    back.polygon = PackedVector2Array([Vector2(-400, 720), Vector2(-100, 480), Vector2(200, 600), Vector2(520, 420), Vector2(860, 590), Vector2(1150, 470), Vector2(1700, 720)])
    add_child(back)
    var front := Polygon2D.new()
    front.color = Color(0.2, 0.4, 0.2)
    front.polygon = PackedVector2Array([Vector2(-400, 720), Vector2(-200, 620), Vector2(300, 660), Vector2(800, 610), Vector2(1300, 650), Vector2(1700, 720)])
    add_child(front)


func _build_preview() -> void:
    var svc := SubViewportContainer.new()
    svc.stretch = true
    svc.anchor_left = 0.5
    svc.anchor_right = 1.0
    svc.anchor_top = 0.0
    svc.anchor_bottom = 1.0
    svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(svc)
    var sv := SubViewport.new()
    sv.own_world_3d = true
    sv.transparent_bg = true
    svc.add_child(sv)
    var cam := Camera3D.new()
    cam.fov = 38.0
    cam.position = Vector3(0, 1.15, 4.4)
    cam.rotation.x = -0.05
    sv.add_child(cam)
    var light := DirectionalLight3D.new()
    light.rotation_degrees = Vector3(-35, -30, 0)
    sv.add_child(light)
    var env := Environment.new()
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.8, 0.8, 0.9)
    env.ambient_light_energy = 0.6
    var we := WorldEnvironment.new()
    we.environment = env
    sv.add_child(we)
    hero_holder = Node3D.new()
    sv.add_child(hero_holder)
    _rebuild_hero()


func _rebuild_hero() -> void:
    for c in hero_holder.get_children():
        hero_holder.remove_child(c)
        c.queue_free()
    var o: Dictionary = Game.OUTFITS[Game.outfit]
    var p := HeroBuilder.build(o["turban"], o["kurta"], o["pants"], Color(0.84, 0.62, 0.45), 0)
    hero_holder.add_child(p["root"])


func _vbox() -> VBoxContainer:
    var vb := VBoxContainer.new()
    vb.alignment = BoxContainer.ALIGNMENT_CENTER
    vb.add_theme_constant_override("separation", 12)
    return vb


func _show(page: String) -> void:
    for c in content.get_children():
        content.remove_child(c)
        c.queue_free()
    confirm_reset = false
    var vb := _vbox()
    content.add_child(vb)
    match page:
        "main":
            _page_main(vb)
        "missions":
            _page_missions(vb)
        "character":
            _page_character(vb)
        "settings":
            _page_settings(vb)


func _nav(vb: VBoxContainer, text: String, color: Color, cb: Callable) -> void:
    var b := UIKit.button(text, Vector2(360, 64), color)
    b.pressed.connect(cb)
    vb.add_child(b)


func _back(vb: VBoxContainer) -> void:
    _nav(vb, "BACK", Color(0.4, 0.4, 0.5), _go_back)


func _go_back() -> void:
    Game.save_game()
    _show("main")


func _page_main(vb: VBoxContainer) -> void:
    vb.add_child(UIKit.label("PUNJABI HERO 3D", 52, Color(1, 0.95, 0.8)))
    vb.add_child(UIKit.label("Village Adventure", 26, Color(1, 0.85, 0.5)))
    vb.add_child(UIKit.spacer(14))
    _nav(vb, "CONTINUE" if Game.has_save() else "PLAY", Color(0.85, 0.3, 0.1), _play)
    _nav(vb, "MISSIONS", Color(0.2, 0.5, 0.35), _show.bind("missions"))
    _nav(vb, "CHARACTER", Color(0.25, 0.4, 0.75), _show.bind("character"))
    _nav(vb, "SETTINGS", Color(0.4, 0.35, 0.6), _show.bind("settings"))
    if OS.get_name() != "Android" and OS.get_name() != "iOS":
        _nav(vb, "QUIT", Color(0.4, 0.4, 0.5), _quit)


func _play() -> void:
    Game.save_game()
    get_tree().change_scene_to_file("res://scenes/world.tscn")


func _quit() -> void:
    Game.save_game()
    get_tree().quit()


func _page_missions(vb: VBoxContainer) -> void:
    vb.add_theme_constant_override("separation", 6)
    vb.add_child(UIKit.label("MISSIONS  (tap to track)", 30, Color(1, 0.8, 0.4)))
    for i in Game.missions.size():
        var m: Dictionary = Game.missions[i]
        var row := PanelContainer.new()
        row.add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0.4), 12, 6))
        var hb := HBoxContainer.new()
        hb.add_theme_constant_override("separation", 10)
        row.add_child(hb)
        var tv := VBoxContainer.new()
        tv.custom_minimum_size = Vector2(380, 0)
        tv.add_child(UIKit.label("%s  (+%d coins)" % [m["title"], m["reward"]], 20, Color(1, 0.85, 0.5)))
        var d := UIKit.label(str(m["desc"]), 15)
        d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        d.custom_minimum_size = Vector2(380, 0)
        tv.add_child(d)
        hb.add_child(tv)
        var status := "DONE" if m["done"] else "%d/%d" % [m["progress"], m["goal"]]
        var sl := UIKit.label(status, 20, Color(0.6, 1, 0.6) if m["done"] else Color.WHITE)
        sl.custom_minimum_size = Vector2(60, 0)
        hb.add_child(sl)
        var sb := UIKit.button("TRACKING" if i == Game.selected_mission else "TRACK", Vector2(120, 44), Color(0.2, 0.5, 0.9))
        sb.add_theme_font_size_override("font_size", 16)
        sb.pressed.connect(_select_mission.bind(i))
        hb.add_child(sb)
        vb.add_child(row)
    _back(vb)


func _select_mission(i: int) -> void:
    Game.selected_mission = i
    Game.save_game()
    _show("missions")


func _page_character(vb: VBoxContainer) -> void:
    vb.add_child(UIKit.label("CHOOSE YOUR HERO", 34, Color(1, 0.8, 0.4)))
    for i in Game.OUTFITS.size():
        var o: Dictionary = Game.OUTFITS[i]
        var label := str(o["name"]) + ("   (selected)" if i == Game.outfit else "")
        _nav(vb, label, o["turban"], _pick_outfit.bind(i))
    _back(vb)


func _pick_outfit(i: int) -> void:
    Game.outfit = i
    _rebuild_hero()
    Game.save_game()
    _show("character")


func _page_settings(vb: VBoxContainer) -> void:
    vb.add_child(UIKit.label("SETTINGS", 34, Color(1, 0.8, 0.4)))
    vb.add_child(UIKit.slider_row("Music", float(Game.settings["music"]), _on_music))
    vb.add_child(UIKit.slider_row("Sound", float(Game.settings["sfx"]), _on_sfx))
    vb.add_child(UIKit.label("Graphics quality", 22))
    var qrow := HBoxContainer.new()
    qrow.add_theme_constant_override("separation", 8)
    var names := ["Low", "Medium", "High"]
    for i in 3:
        var col := Color(0.2, 0.6, 0.3) if i == int(Game.settings["quality"]) else Color(0.3, 0.35, 0.5)
        var qb := UIKit.button(names[i], Vector2(115, 54), col)
        qb.pressed.connect(_set_quality.bind(i))
        qrow.add_child(qb)
    vb.add_child(qrow)
    var rb := UIKit.button("RESET PROGRESS", Vector2(360, 54), Color(0.7, 0.2, 0.15))
    rb.pressed.connect(_reset_pressed.bind(rb))
    vb.add_child(rb)
    _back(vb)


func _on_music(v: float) -> void:
    Game.settings["music"] = v
    Game.apply_volumes()


func _on_sfx(v: float) -> void:
    Game.settings["sfx"] = v
    Game.apply_volumes()


func _set_quality(i: int) -> void:
    Game.settings["quality"] = i
    Game.save_game()
    _show("settings")


func _reset_pressed(b: Button) -> void:
    if not confirm_reset:
        confirm_reset = true
        b.text = "TAP AGAIN TO CONFIRM"
    else:
        Game.reset_progress()
        _show("main")
