extends Node3D

var player: Player
var camera: Camera3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var hud: Hud
var gate: Node3D = null
var rng := RandomNumberGenerator.new()
var mats := {}
var vis_range := 90.0
var cam_dist := 6.5
var spinners: Array = []
var lamps: Array = []
var house_pts: Array = []
var window_mat: StandardMaterial3D


func _ready() -> void:
    rng.seed = 1337
    get_tree().paused = false
    var q := clampi(int(Game.settings["quality"]), 0, 2)
    vis_range = [55.0, 85.0, 130.0][q]
    window_mat = StandardMaterial3D.new()
    window_mat.albedo_color = Color(1.0, 0.85, 0.5)
    window_mat.emission_enabled = true
    window_mat.emission = Color(1.0, 0.8, 0.4)
    window_mat.emission_energy_multiplier = 0.0
    _setup_environment()
    _build_ground()
    _build_river()
    _build_mountains()
    _build_village()
    _build_trees()
    _build_grass()
    _build_hill()
    _build_farm()
    _build_pickups()
    _build_npcs()
    _build_player()
    hud = Hud.new()
    add_child(hud)
    hud.player = player
    apply_quality()
    Game.missions_changed.connect(_on_missions_changed)
    _on_missions_changed()
    _update_time()


func _process(delta: float) -> void:
    Game.world_time = fposmod(Game.world_time + delta / 180.0, 1.0)
    _update_time()
    for n in spinners:
        if is_instance_valid(n):
            n.rotate_y(delta * 2.5)
    var target := player.global_position + Vector3(0, 1.5, 0)
    var yaw := player.cam_yaw
    var pitch := player.cam_pitch
    var off := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * cam_dist
    camera.global_position = camera.global_position.lerp(target + off, minf(1.0, 14.0 * delta))
    camera.look_at(target, Vector3.UP)


func apply_quality() -> void:
    var q := clampi(int(Game.settings["quality"]), 0, 2)
    sun.shadow_enabled = q >= 1
    sun.directional_shadow_max_distance = [30.0, 45.0, 70.0][q]
    camera.far = [150.0, 220.0, 320.0][q]
    if q == 2:
        get_viewport().msaa_3d = Viewport.MSAA_2X
    else:
        get_viewport().msaa_3d = Viewport.MSAA_DISABLED


# ------------------------------------------------------------ helpers
func mat(c: Color, emit: float = 0.0) -> StandardMaterial3D:
    var key := "%s_%s" % [c.to_html(), emit]
    if mats.has(key):
        return mats[key]
    var m := StandardMaterial3D.new()
    m.albedo_color = c
    m.roughness = 0.9
    if emit > 0.0:
        m.emission_enabled = true
        m.emission = c
        m.emission_energy_multiplier = emit
    mats[key] = m
    return m


func glow_mat(c: Color) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = Color(c.r, c.g, c.b, 0.35)
    m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    m.emission_enabled = true
    m.emission = c
    m.emission_energy_multiplier = 1.2
    return m


func add_mesh(m: Mesh, pos: Vector3, material: Material, parent: Node = null, cull: bool = true) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    mi.mesh = m
    mi.material_override = material
    mi.position = pos
    if cull:
        mi.visibility_range_end = vis_range
    var p: Node = parent if parent != null else self
    p.add_child(mi)
    return mi


func add_box(pos: Vector3, size: Vector3, material: Material, solid: bool = true, cull: bool = true, parent: Node = null) -> Node3D:
    var holder: Node3D
    if solid:
        var sb := StaticBody3D.new()
        var cs := CollisionShape3D.new()
        var shape := BoxShape3D.new()
        shape.size = size
        cs.shape = shape
        sb.add_child(cs)
        holder = sb
    else:
        holder = Node3D.new()
    var bm := BoxMesh.new()
    bm.size = size
    var mi := MeshInstance3D.new()
    mi.mesh = bm
    mi.material_override = material
    if cull:
        mi.visibility_range_end = vis_range
    holder.add_child(mi)
    holder.position = pos
    var p: Node = parent if parent != null else self
    p.add_child(holder)
    return holder


func add_wall(pos: Vector3, size: Vector3) -> void:
    var sb := StaticBody3D.new()
    var cs := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    cs.shape = shape
    sb.add_child(cs)
    sb.position = pos
    add_child(sb)


func add_label(text: String, pos: Vector3, parent: Node, size: int = 64, billboard: bool = false) -> Label3D:
    var l := Label3D.new()
    l.text = text
    l.font_size = size
    l.pixel_size = 0.01
    l.outline_size = 10
    l.position = pos
    l.visibility_range_end = 45.0
    if billboard:
        l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
    parent.add_child(l)
    return l


func _trigger(pos: Vector3, radius: float, cb: Callable) -> Area3D:
    var a := Area3D.new()
    var cs := CollisionShape3D.new()
    var sh := SphereShape3D.new()
    sh.radius = radius
    cs.shape = sh
    a.add_child(cs)
    a.position = pos
    a.body_entered.connect(_on_trigger.bind(a, cb))
    add_child(a)
    return a


func _on_trigger(body: Node3D, a: Area3D, cb: Callable) -> void:
    if body.is_in_group("player"):
        cb.call(a)


func _rand_free(margin: float) -> Vector2:
    var p := Vector2.ZERO
    for i in 25:
        p = Vector2(rng.randf_range(-66.0, 26.0), rng.randf_range(-66.0, 66.0))
        if _free_spot(p, margin):
            return p
    return Vector2(-60, 60)


func _free_spot(p: Vector2, margin: float) -> bool:
    if absf(p.x) < 6.0:
        return false
    if absf(p.y) < 6.0 and p.x > -46.0:
        return false
    if p.x > 27.0 and p.x < 43.0:
        return false
    if p.distance_to(Vector2(-42, -42)) < 14.0:
        return false
    for h in house_pts:
        if p.distance_to(h) < 7.0 + margin:
            return false
    return true


# ------------------------------------------------------------ environment
func _setup_environment() -> void:
    env = Environment.new()
    env.background_mode = Environment.BG_SKY
    sky_mat = ProceduralSkyMaterial.new()
    var sky := Sky.new()
    sky.sky_material = sky_mat
    env.sky = sky
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.fog_enabled = true
    env.fog_density = 0.004
    var we := WorldEnvironment.new()
    we.environment = env
    add_child(we)
    sun = DirectionalLight3D.new()
    add_child(sun)


func _update_time() -> void:
    var t: float = Game.world_time
    var elev := sin((t - 0.25) * TAU)
    var day := clampf(elev * 2.0 + 0.5, 0.0, 1.0)
    sun.rotation = Vector3(-(t - 0.25) * TAU, 0.5, 0.0)
    sun.light_energy = clampf(elev * 1.6, 0.0, 1.2)
    sun.light_color = Color(1.0, 0.8, 0.6).lerp(Color(1.0, 0.98, 0.92), clampf(elev * 2.0, 0.0, 1.0))
    var top := Color(0.02, 0.03, 0.10).lerp(Color(0.25, 0.5, 0.9), day)
    var hor := Color(0.06, 0.08, 0.18).lerp(Color(0.72, 0.84, 0.95), day)
    sky_mat.sky_top_color = top
    sky_mat.sky_horizon_color = hor
    sky_mat.ground_horizon_color = hor
    sky_mat.ground_bottom_color = hor.darkened(0.3)
    env.ambient_light_color = Color(0.25, 0.3, 0.5).lerp(Color(0.85, 0.88, 0.95), day)
    env.ambient_light_energy = lerpf(0.5, 1.0, day)
    env.fog_light_color = hor
    window_mat.emission_energy_multiplier = (1.0 - day) * 2.5
    for l in lamps:
        l.visible = day < 0.4


# ------------------------------------------------------------ terrain
func _build_ground() -> void:
    add_box(Vector3(0, -0.5, 0), Vector3(240, 1, 240), mat(Color(0.36, 0.58, 0.22)), true, false)
    add_wall(Vector3(70, 5, 0), Vector3(1, 10, 142))
    add_wall(Vector3(-70, 5, 0), Vector3(1, 10, 142))
    add_wall(Vector3(0, 5, 70), Vector3(142, 10, 1))
    add_wall(Vector3(0, 5, -70), Vector3(142, 10, 1))
    var road := mat(Color(0.22, 0.22, 0.24))
    add_box(Vector3(0, 0.03, 0), Vector3(6, 0.06, 140), road, false, false)
    add_box(Vector3(-8, 0.035, 0), Vector3(76, 0.06, 6), road, false, false)
    var line := mat(Color(0.95, 0.9, 0.6))
    for i in 14:
        add_box(Vector3(0, 0.07, -65 + i * 10.0), Vector3(0.2, 0.02, 3), line, false, true)


func _build_river() -> void:
    var water := add_box(Vector3(32.5, 0.02, 0), Vector3(5, 0.04, 140), mat(Color(0.2, 0.5, 0.85)), false, false)
    var mi := water.get_child(0) as MeshInstance3D
    mi.material_override = load("res://materials/water.tres")
    var wood := mat(Color(0.5, 0.33, 0.18))
    add_box(Vector3(32.5, 0.07, 0), Vector3(8, 0.08, 4), wood, false, false)
    add_box(Vector3(32.5, 0.6, 2.0), Vector3(8, 0.1, 0.12), wood, false, false)
    add_box(Vector3(32.5, 0.6, -2.0), Vector3(8, 0.1, 0.12), wood, false, false)


func _build_mountains() -> void:
    var rock := mat(Color(0.42, 0.45, 0.55))
    var snow := mat(Color(0.95, 0.97, 1.0))
    for i in 28:
        var a := TAU * i / 28.0 + rng.randf_range(-0.05, 0.05)
        var dist := rng.randf_range(88.0, 105.0)
        var h := rng.randf_range(22.0, 42.0)
        var r := rng.randf_range(16.0, 24.0)
        var cm := CylinderMesh.new()
        cm.top_radius = 0.0
        cm.bottom_radius = r
        cm.height = h
        cm.radial_segments = 8
        cm.rings = 1
        var pos := Vector3(cos(a) * dist, h / 2.0, sin(a) * dist)
        add_mesh(cm, pos, rock, null, false)
        var cap := CylinderMesh.new()
        cap.top_radius = 0.0
        cap.bottom_radius = r * 0.31
        cap.height = h * 0.3
        cap.radial_segments = 8
        cap.rings = 1
        add_mesh(cap, Vector3(pos.x, h * 0.85, pos.z), snow, null, false)


# ------------------------------------------------------------ village
func _house(pos: Vector3, rot: float, wall: Color, roof: Color, size: Vector3, sign_text: String, awning: Color) -> void:
    var r := Node3D.new()
    r.position = pos
    r.rotation.y = rot
    add_child(r)
    house_pts.append(Vector2(pos.x, pos.z))
    add_box(Vector3(0, size.y / 2.0, 0), size, mat(wall), true, true, r)
    add_box(Vector3(0, size.y + 0.15, 0), Vector3(size.x + 0.4, 0.3, size.z + 0.4), mat(roof), false, true, r)
    add_box(Vector3(0, 1.0, size.z / 2.0 + 0.03), Vector3(1.2, 2.0, 0.08), mat(Color(0.38, 0.22, 0.1)), false, true, r)
    for sx in [-1.9, 1.9]:
        add_box(Vector3(sx, 1.8, size.z / 2.0 + 0.03), Vector3(0.9, 0.9, 0.08), window_mat, false, true, r)
    var tank := CylinderMesh.new()
    tank.top_radius = 0.5
    tank.bottom_radius = 0.5
    tank.height = 1.0
    add_mesh(tank, Vector3(size.x / 2.0 - 1.0, size.y + 0.8, 0), mat(Color(0.1, 0.1, 0.12)), r)
    if sign_text != "":
        add_box(Vector3(0, 2.5, size.z / 2.0 + 0.6), Vector3(size.x, 0.12, 1.4), mat(awning), false, true, r)
        add_label(sign_text, Vector3(0, size.y - 0.3, size.z / 2.0 + 0.1), r, 72)


func _lamp(pos: Vector3) -> void:
    var pole := CylinderMesh.new()
    pole.top_radius = 0.06
    pole.bottom_radius = 0.08
    pole.height = 3.5
    pole.radial_segments = 6
    add_mesh(pole, pos + Vector3(0, 1.75, 0), mat(Color(0.15, 0.15, 0.17)))
    var l := OmniLight3D.new()
    l.position = pos + Vector3(0, 3.6, 0)
    l.omni_range = 12.0
    l.light_energy = 1.4
    l.light_color = Color(1.0, 0.85, 0.55)
    l.visible = false
    add_child(l)
    lamps.append(l)


func _build_village() -> void:
    var walls := [Color(0.93, 0.85, 0.7), Color(0.85, 0.7, 0.55), Color(0.9, 0.75, 0.75), Color(0.75, 0.85, 0.8), Color(0.95, 0.9, 0.6)]
    var roofs := [Color(0.6, 0.25, 0.2), Color(0.35, 0.35, 0.4), Color(0.3, 0.45, 0.3)]
    var std := Vector3(6, 3.2, 5)
    var none := Color(0, 0, 0, 0)
    var i := 0
    for z in [-34.0, -24.0, -14.0, 24.0, 34.0]:
        _house(Vector3(-10, 0, z), PI / 2.0, walls[i % 5], roofs[i % 3], std, "", none)
        i += 1
    for z in [-30.0, -20.0, 32.0]:
        _house(Vector3(10, 0, z), -PI / 2.0, walls[i % 5], roofs[i % 3], std, "", none)
        i += 1
    for x in [-20.0, -30.0]:
        _house(Vector3(x, 0, -8), 0.0, walls[i % 5], roofs[i % 3], std, "", none)
        i += 1
        _house(Vector3(x, 0, 8), PI, walls[i % 5], roofs[i % 3], std, "", none)
        i += 1
    _house(Vector3(20, 0, 8), PI, walls[i % 5], roofs[i % 3], std, "", none)
    _house(Vector3(-10, 0, 12), PI / 2.0, Color(0.9, 0.85, 0.5), roofs[0], Vector3(6, 3.2, 6), "GENERAL STORE", Color(0.8, 0.2, 0.2))
    _house(Vector3(10, 0, 12), -PI / 2.0, Color(0.85, 0.9, 0.8), roofs[2], Vector3(6, 3.2, 6), "DHABA", Color(0.2, 0.6, 0.3))
    _house(Vector3(10, 0, 22), -PI / 2.0, Color(0.95, 0.85, 0.75), roofs[1], Vector3(6, 3.2, 6), "SWEETS", Color(0.95, 0.55, 0.1))
    _house(Vector3(-24, 0, 24), 0.0, Color(0.95, 0.8, 0.6), Color(0.7, 0.2, 0.2), Vector3(12, 5, 8), "OLD HAVELI", Color(0.5, 0.1, 0.1))

    for z in [-15.0, 15.0, 30.0]:
        _lamp(Vector3(4, 0, z))
        _lamp(Vector3(-4, 0, z))

    # well
    var stone := mat(Color(0.55, 0.55, 0.58))
    add_box(Vector3(-6.5, 0.45, -8), Vector3(1.8, 0.9, 1.8), stone, true)
    add_box(Vector3(-6.5, 0.9, -8), Vector3(1.2, 0.05, 1.2), mat(Color(0.1, 0.3, 0.6)), false)
    var wood := mat(Color(0.4, 0.26, 0.14))
    add_box(Vector3(-7.4, 1.5, -8), Vector3(0.12, 2.2, 0.12), wood, false)
    add_box(Vector3(-5.6, 1.5, -8), Vector3(0.12, 2.2, 0.12), wood, false)
    add_box(Vector3(-6.5, 2.65, -8), Vector3(2.2, 0.15, 1.6), mat(Color(0.6, 0.25, 0.2)), false)

    # lassi stall
    add_box(Vector3(6, 0.45, -9), Vector3(2.4, 0.9, 1.0), mat(Color(0.7, 0.5, 0.3)), true)
    add_box(Vector3(6, 2.4, -9), Vector3(3.0, 0.15, 1.8), mat(Color(0.95, 0.8, 0.2)), false)
    add_box(Vector3(4.6, 1.4, -9), Vector3(0.1, 2.0, 0.1), wood, false)
    add_box(Vector3(7.4, 1.4, -9), Vector3(0.1, 2.0, 0.1), wood, false)
    var stall_root := Node3D.new()
    stall_root.position = Vector3(6, 0, -9)
    add_child(stall_root)
    add_label("LASSI", Vector3(0, 2.9, 0), stall_root, 80, true)
    var stall := Interactable.new()
    stall.position = Vector3(5.0, 0, -9)
    stall.hint = "Take a cold lassi"
    stall.callback = _take_lassi
    add_child(stall)

    # fields
    _field(Vector3(-52, 0, 20), Vector2(18, 14), Color(0.88, 0.78, 0.15), Color(0.6, 0.65, 0.15))
    _field(Vector3(-52, 0, 40), Vector2(18, 14), Color(0.8, 0.7, 0.35), Color(0.55, 0.6, 0.2))
    _field(Vector3(-55, 0, -10), Vector2(14, 12), Color(0.35, 0.6, 0.2), Color(0.2, 0.45, 0.15))


func _field(center: Vector3, size: Vector2, base: Color, stripe: Color) -> void:
    add_box(center + Vector3(0, 0.04, 0), Vector3(size.x, 0.08, size.y), mat(base), false, false)
    var n := int(size.x / 2.0)
    for i in n:
        var x := -size.x / 2.0 + 1.0 + i * 2.0
        add_box(center + Vector3(x, 0.09, 0), Vector3(0.7, 0.1, size.y - 0.4), mat(stripe), false, false)


func _take_lassi(_p: Node) -> void:
    if Game.inventory.has("Lassi") or Game.found.has("delivered"):
        hud.say("Stall Owner", "You already have your lassi, hero! Enjoy!")
    else:
        Game.add_item("Lassi")
        Game.play_sfx("coin")
        hud.toast_msg("Got a cold Lassi! Take it to the General Store.")


func _build_trees() -> void:
    var trunk := CylinderMesh.new()
    trunk.top_radius = 0.18
    trunk.bottom_radius = 0.25
    trunk.height = 2.2
    trunk.radial_segments = 8
    trunk.rings = 1
    var leaf := SphereMesh.new()
    leaf.radius = 1.5
    leaf.height = 3.0
    leaf.radial_segments = 10
    leaf.rings = 6
    var tm := mat(Color(0.35, 0.22, 0.12))
    var greens := [mat(Color(0.2, 0.5, 0.18)), mat(Color(0.28, 0.58, 0.2)), mat(Color(0.18, 0.42, 0.22))]
    for i in 75:
        var p := _rand_free(0.0)
        var tree := StaticBody3D.new()
        tree.position = Vector3(p.x, 0, p.y)
        var cs := CollisionShape3D.new()
        var sh := CylinderShape3D.new()
        sh.radius = 0.3
        sh.height = 3.0
        cs.shape = sh
        cs.position.y = 1.5
        tree.add_child(cs)
        add_mesh(trunk, Vector3(0, 1.1, 0), tm, tree)
        var crown := add_mesh(leaf, Vector3(0, 3.1, 0), greens[i % 3], tree)
        crown.scale = Vector3.ONE * rng.randf_range(0.8, 1.3)
        add_child(tree)


func _build_grass() -> void:
    var q := clampi(int(Game.settings["quality"]), 0, 2)
    var count: int = [200, 500, 900][q]
    var mm := MultiMesh.new()
    mm.transform_format = MultiMesh.TRANSFORM_3D
    var blade := CylinderMesh.new()
    blade.top_radius = 0.0
    blade.bottom_radius = 0.1
    blade.height = 0.45
    blade.radial_segments = 4
    blade.rings = 1
    mm.mesh = blade
    mm.instance_count = count
    for i in count:
        var p := _rand_free(-4.0)
        var b := Basis().scaled(Vector3.ONE * rng.randf_range(0.7, 1.6))
        mm.set_instance_transform(i, Transform3D(b, Vector3(p.x, 0.2, p.y)))
    var mmi := MultiMeshInstance3D.new()
    mmi.multimesh = mm
    mmi.material_override = mat(Color(0.25, 0.5, 0.15))
    add_child(mmi)


func _build_hill() -> void:
    var c := Vector3(-42, 0, -42)
    for i in 5:
        var sz := 18.0 - 3.2 * i
        var top := 0.8 * (i + 1)
        var col := Color(0.45, 0.55, 0.3).lerp(Color(0.6, 0.55, 0.45), i / 4.0)
        add_box(c + Vector3(0, top / 2.0, 0), Vector3(sz, top, sz), mat(col), true, false)
    add_box(c + Vector3(0, 5.5, 0), Vector3(0.12, 3.0, 0.12), mat(Color(0.8, 0.8, 0.8)), false, false)
    add_box(c + Vector3(0.7, 6.4, 0), Vector3(1.2, 0.7, 0.05), mat(Color(0.95, 0.55, 0.1)), false, false)
    _trigger(c + Vector3(0, 5.0, 0), 2.2, _on_summit)


func _on_summit(_a: Area3D) -> void:
    if Game.found.has("summit"):
        return
    Game.found["summit"] = true
    Game.toast.emit("You reached the hilltop!")
    Game.fire("challenge")


func _build_farm() -> void:
    var wood := mat(Color(0.5, 0.35, 0.2))
    add_box(Vector3(40, 1.0, -36.5), Vector3(0.4, 2.0, 67), wood, true, false)
    add_box(Vector3(40, 1.0, 36.5), Vector3(0.4, 2.0, 67), wood, true, false)
    gate = add_box(Vector3(40, 1.2, 0), Vector3(0.4, 2.4, 6), mat(Color(0.35, 0.2, 0.1)), true, false)
    add_label("FARM GATE - LOCKED", Vector3(-0.5, 2.2, 0), gate, 56, true)
    _field(Vector3(52, 0, -30), Vector2(20, 16), Color(0.88, 0.78, 0.15), Color(0.6, 0.65, 0.15))
    _field(Vector3(56, 0, -8), Vector2(16, 12), Color(0.8, 0.7, 0.35), Color(0.55, 0.6, 0.2))
    _field(Vector3(52, 0, 40), Vector2(20, 16), Color(0.35, 0.6, 0.2), Color(0.2, 0.45, 0.15))
    # tractor
    var red := mat(Color(0.75, 0.12, 0.1))
    add_box(Vector3(50, 0.9, 12), Vector3(2.4, 1.0, 1.4), red, true)
    add_box(Vector3(49.4, 1.8, 12), Vector3(1.0, 0.9, 1.2), red, false)
    var wheel := CylinderMesh.new()
    wheel.top_radius = 0.6
    wheel.bottom_radius = 0.6
    wheel.height = 0.4
    wheel.radial_segments = 12
    wheel.rings = 1
    for wx in [-0.9, 0.9]:
        for wz in [-0.85, 0.85]:
            var w := add_mesh(wheel, Vector3(50 + wx, 0.6, 12 + wz), mat(Color(0.08, 0.08, 0.08)))
            w.rotation.x = PI / 2.0
    _trigger(Vector3(46, 1, 0), 3.0, _on_farm)


func _on_farm(_a: Area3D) -> void:
    if Game.found.has("farm"):
        return
    Game.found["farm"] = true
    Game.toast.emit("New area unlocked: the Farmland!")
    Game.fire("unlock")


func _on_missions_changed() -> void:
    if gate != null and Game.completed_count() >= 3:
        gate.queue_free()
        gate = null
        Game.toast.emit("The Farm Gate is now open!")


# ------------------------------------------------------------ pickups
func _build_pickups() -> void:
    var pts: Array = []
    for z in [-42.0, -34.0, -26.0, -18.0, -10.0]:
        pts.append(Vector3(0, 1.0, z))
    for z in [10.0, 18.0, 26.0, 34.0, 42.0]:
        pts.append(Vector3(0, 1.0, z))
    for x in [-36.0, -26.0, -18.0, -12.0]:
        pts.append(Vector3(x, 1.0, 0))
    for x in [12.0, 18.0, 24.0]:
        pts.append(Vector3(x, 1.0, 0))
    pts.append(Vector3(-41, 5.0, -42))
    pts.append(Vector3(-43, 5.0, -42))
    for p in [Vector2(46, -8), Vector2(52, -3), Vector2(58, 4), Vector2(50, 18), Vector2(60, -12), Vector2(55, 24)]:
        pts.append(Vector3(p.x, 1.0, p.y))
    for i in pts.size():
        _coin("c%d" % i, pts[i])

    var star_pts := [Vector3(-17, 1, -36), Vector3(17, 1, -34), Vector3(24, 1, 30)]
    for i in star_pts.size():
        _star("s%d" % i, star_pts[i])

    _landmark("lm0", Vector3(-6.5, 0, -5), "OLD WELL")
    _landmark("lm1", Vector3(-24, 0, 32), "OLD HAVELI")
    _landmark("lm2", Vector3(26, 0, -10), "RIVER VIEW")


func _coin(id: String, pos: Vector3) -> void:
    if Game.found.has(id):
        return
    var a := _trigger(pos, 0.9, _on_coin.bind(id))
    var cm := CylinderMesh.new()
    cm.top_radius = 0.32
    cm.bottom_radius = 0.32
    cm.height = 0.07
    cm.radial_segments = 16
    cm.rings = 1
    var mi := add_mesh(cm, Vector3.ZERO, mat(Color(1.0, 0.8, 0.1), 0.6), a)
    mi.rotation.x = PI / 2.0
    spinners.append(a)


func _on_coin(a: Area3D, id: String) -> void:
    if Game.found.has(id):
        return
    Game.found[id] = true
    Game.add_coins(1, true)
    Game.play_sfx("coin")
    spinners.erase(a)
    a.queue_free()
    Game.save_game()


func _star(id: String, pos: Vector3) -> void:
    if Game.found.has(id):
        return
    var a := _trigger(pos, 1.3, _on_star.bind(id))
    var sm := SphereMesh.new()
    sm.radius = 0.28
    sm.height = 0.56
    sm.radial_segments = 10
    sm.rings = 6
    add_mesh(sm, Vector3.ZERO, mat(Color(0.9, 0.2, 0.9), 1.5), a)
    spinners.append(a)


func _on_star(a: Area3D, id: String) -> void:
    if Game.found.has(id):
        return
    Game.found[id] = true
    Game.toast.emit("You found a hidden star!")
    Game.play_sfx("coin")
    spinners.erase(a)
    a.queue_free()
    Game.fire("hidden")


func _landmark(id: String, pos: Vector3, title: String) -> void:
    if Game.found.has(id):
        return
    var a := _trigger(pos, 3.0, _on_landmark.bind(id, title))
    var pm := CylinderMesh.new()
    pm.top_radius = 0.5
    pm.bottom_radius = 0.5
    pm.height = 7.0
    pm.radial_segments = 12
    pm.rings = 1
    add_mesh(pm, Vector3(0, 3.5, 0), glow_mat(Color(1.0, 0.85, 0.2)), a, false)
    add_label(title, Vector3(0, 7.6, 0), a, 64, true)


func _on_landmark(a: Area3D, id: String, title: String) -> void:
    if Game.found.has(id):
        return
    Game.found[id] = true
    Game.toast.emit("Discovered: " + title)
    Game.play_sfx("reward")
    a.queue_free()
    Game.fire("landmark")


# ------------------------------------------------------------ people
func _npc(id: String, display: String, pos: Vector3, role: String, lines: Array, turban: Color, kurta: Color, skin: Color, style: int) -> void:
    var n := Npc.new()
    n.position = pos
    n.setup(id, display, role, lines, turban, kurta, Color(0.9, 0.9, 0.88), skin, style)
    add_child(n)


func _build_npcs() -> void:
    _npc("baldev", "Baldev Uncle", Vector3(3, 0, -22), "villager",
        ["Sat Sri Akal, beta! What a lovely day in our village.", "The fields behind the river grow the sweetest mustard greens."],
        Color(0.2, 0.3, 0.6), Color(0.85, 0.85, 0.8), Color(0.8, 0.58, 0.42), 0)
    _npc("simran", "Simran", Vector3(-5, 0, 18), "villager",
        ["Hello! I heard shiny hidden stars are tucked away behind the houses.", "Climb the big hill to the north-west and see the whole village!"],
        Color(0.9, 0.3, 0.5), Color(0.9, 0.4, 0.6), Color(0.85, 0.65, 0.5), 1)
    _npc("chacha", "Dhaba Chacha", Vector3(7.5, 0, 14), "villager",
        ["Fresh parathas and hot chai! Come back when you are hungry.", "Collect 15 coins and the village will call you a true hero."],
        Color(0.6, 0.15, 0.15), Color(0.95, 0.9, 0.7), Color(0.78, 0.55, 0.4), 0)
    _npc("kartar", "Shopkeeper Kartar", Vector3(-7.5, 0, 14), "shop", [],
        Color(0.9, 0.55, 0.1), Color(0.5, 0.7, 0.9), Color(0.8, 0.58, 0.42), 0)
    _npc("jeet", "Farmer Jeet", Vector3(46, 0, 6), "villager",
        ["Welcome to my farm! The gate only opens for heroes who help the village.", "Take a look at my tractor - it is older than you!"],
        Color(0.15, 0.45, 0.2), Color(0.85, 0.8, 0.6), Color(0.75, 0.52, 0.38), 0)


func _build_player() -> void:
    player = Player.new()
    player.position = Vector3(0, 0.6, 8)
    add_child(player)
    camera = Camera3D.new()
    camera.fov = 65.0
    add_child(camera)
    camera.make_current()
    camera.global_position = player.global_position + Vector3(0, 4, 6)
