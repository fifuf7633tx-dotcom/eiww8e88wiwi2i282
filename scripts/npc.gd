class_name Npc
extends Node3D

var npc_id := ""
var npc_name := "Villager"
var role := "villager"
var lines: Array = []
var hint := "Talk"
var line_i := 0
var visual: Node3D
var parts := {}
var t := 0.0


func setup(id: String, display: String, r: String, dialogue: Array, turban: Color, kurta: Color, pants: Color, skin: Color, style: int) -> void:
    npc_id = id
    npc_name = display
    role = r
    lines = dialogue
    hint = "Talk to " + display
    parts = HeroBuilder.build(turban, kurta, pants, skin, style)
    visual = parts["root"]
    add_child(visual)
    var sb := StaticBody3D.new()
    var cs := CollisionShape3D.new()
    var cap := CapsuleShape3D.new()
    cap.radius = 0.35
    cap.height = 1.8
    cs.shape = cap
    cs.position.y = 0.9
    sb.add_child(cs)
    add_child(sb)
    add_to_group("interactable")


func _process(delta: float) -> void:
    t += delta
    var torso: Node3D = parts["torso"]
    torso.scale.y = 1.0 + 0.015 * sin(t * 2.0)
    var p := get_tree().get_first_node_in_group("player") as Node3D
    if p != null and global_position.distance_to(p.global_position) < 6.0:
        var d := p.global_position - global_position
        visual.rotation.y = lerp_angle(visual.rotation.y, atan2(d.x, d.z), minf(1.0, 3.0 * delta))


func interact(_player: Node) -> void:
    var hud := get_tree().get_first_node_in_group("hud") as Hud
    var text := ""
    if role == "shop":
        if Game.inventory.has("Lassi"):
            Game.remove_item("Lassi")
            Game.found["delivered"] = true
            Game.fire("deliver")
            text = "Wah! A cold lassi, just what I wanted! Thank you, hero."
        elif Game.found.has("delivered"):
            text = "Thanks again for the lassi. Come back any time!"
        else:
            text = "Hello! Could you bring me a cold lassi from the stall by the road?"
    else:
        text = str(lines[line_i % lines.size()])
        line_i += 1
    if not Game.found.has("talk_" + npc_id):
        Game.found["talk_" + npc_id] = true
        Game.fire("talk")
    Game.play_sfx("talk")
    if hud != null:
        hud.say(npc_name, text)
