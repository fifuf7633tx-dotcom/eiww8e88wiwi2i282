class_name Player
extends CharacterBody3D

const SPEED_WALK := 3.4
const SPEED_RUN := 6.8
const JUMP_V := 6.2
const GRAVITY := 18.0

var cam_yaw := 0.0
var cam_pitch := 0.38
var parts := {}
var visual: Node3D
var anim_t := 0.0
var action_timer := 0.0
var step_timer := 0.0
var want_jump := 0.0
var spawn_point := Vector3(0, 0.6, 8)


func _ready() -> void:
    add_to_group("player")
    var col := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.32
    cap.height = 1.8
    col.shape = cap
    col.position.y = 0.9
    add_child(col)
    var o: Dictionary = Game.OUTFITS[Game.outfit]
    parts = HeroBuilder.build(o["turban"], o["kurta"], o["pants"], Color(0.84, 0.62, 0.45), 0)
    visual = parts["root"]
    visual.rotation.y = PI
    add_child(visual)
    spawn_point = global_position


func jump() -> void:
    want_jump = 0.15


func nearest_interactable(max_d: float = 3.2) -> Node:
    var best: Node = null
    var bd := max_d
    for n in get_tree().get_nodes_in_group("interactable"):
        var n3 := n as Node3D
        if n3 == null:
            continue
        var d := global_position.distance_to(n3.global_position)
        if d < bd:
            bd = d
            best = n
    return best


func try_action() -> void:
    action_timer = 0.5
    var t := nearest_interactable()
    if t != null and t.has_method("interact"):
        t.call("interact", self)


func _physics_process(delta: float) -> void:
    var input: Vector2 = Game.joy
    var kb := Vector2.ZERO
    if Input.is_key_pressed(KEY_A):
        kb.x -= 1.0
    if Input.is_key_pressed(KEY_D):
        kb.x += 1.0
    if Input.is_key_pressed(KEY_W):
        kb.y -= 1.0
    if Input.is_key_pressed(KEY_S):
        kb.y += 1.0
    if kb != Vector2.ZERO:
        input = kb.normalized()
    if Input.is_key_pressed(KEY_LEFT):
        cam_yaw += 2.0 * delta
    if Input.is_key_pressed(KEY_RIGHT):
        cam_yaw -= 2.0 * delta

    var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
    var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
    var dir := right * input.x + fwd * (-input.y)
    var mag := clampf(input.length(), 0.0, 1.0)
    var speed := 0.0
    if mag > 0.05:
        speed = lerpf(SPEED_WALK, SPEED_RUN, smoothstep(0.5, 0.9, mag))

    if dir.length() > 0.05:
        dir = dir.normalized()
        velocity.x = lerpf(velocity.x, dir.x * speed, minf(1.0, 12.0 * delta))
        velocity.z = lerpf(velocity.z, dir.z * speed, minf(1.0, 12.0 * delta))
        visual.rotation.y = lerp_angle(visual.rotation.y, atan2(dir.x, dir.z), minf(1.0, 10.0 * delta))
    else:
        velocity.x = lerpf(velocity.x, 0.0, minf(1.0, 12.0 * delta))
        velocity.z = lerpf(velocity.z, 0.0, minf(1.0, 12.0 * delta))

    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    elif want_jump > 0.0:
        velocity.y = JUMP_V
        want_jump = 0.0
        Game.play_sfx("jump")
    want_jump = maxf(want_jump - delta, 0.0)

    move_and_slide()

    if global_position.y < -15.0:
        global_position = spawn_point
        velocity = Vector3.ZERO

    var hv := Vector2(velocity.x, velocity.z).length()
    if is_on_floor() and hv > 0.6:
        step_timer -= delta * clampf(hv / 3.4, 0.0, 2.2)
        if step_timer <= 0.0:
            Game.play_sfx("step")
            step_timer = 0.42
    _animate(delta, hv)


func _animate(delta: float, hv: float) -> void:
    action_timer = maxf(action_timer - delta, 0.0)
    anim_t += delta * (4.0 + hv * 1.6)
    var sw := sin(anim_t)
    var amp := clampf(hv / 6.0, 0.0, 1.0) * 0.9
    if hv < 0.2:
        amp = 0.0
    var ll: Node3D = parts["leg_l"]
    var lr: Node3D = parts["leg_r"]
    var al: Node3D = parts["arm_l"]
    var ar: Node3D = parts["arm_r"]
    var torso: Node3D = parts["torso"]
    if not is_on_floor():
        ll.rotation.x = 0.5
        lr.rotation.x = -0.3
        al.rotation.x = -2.4
        ar.rotation.x = -2.4
    else:
        ll.rotation.x = sw * amp
        lr.rotation.x = -sw * amp
        al.rotation.x = -sw * amp
        ar.rotation.x = sw * amp
        if amp == 0.0:
            torso.scale.y = 1.0 + 0.015 * sin(Time.get_ticks_msec() * 0.003)
    if action_timer > 0.0:
        ar.rotation.x = -1.6 + sin(action_timer * 14.0) * 0.5
    visual.position.y = absf(sw) * 0.05 * amp
