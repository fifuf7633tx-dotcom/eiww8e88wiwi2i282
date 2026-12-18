extends Node

signal coins_changed(value: int)
signal missions_changed
signal inventory_changed
signal toast(text: String)

const SAVE_PATH := "user://save.json"
const RATE := 22050
const MRATE := 11025
const OUTFITS := [
    {"name": "Saffron Hero", "turban": Color(0.95, 0.55, 0.1), "kurta": Color(0.96, 0.92, 0.8), "pants": Color(0.95, 0.95, 0.95)},
    {"name": "Royal Blue", "turban": Color(0.1, 0.25, 0.7), "kurta": Color(0.25, 0.45, 0.85), "pants": Color(0.9, 0.9, 0.95)},
    {"name": "Forest Green", "turban": Color(0.1, 0.5, 0.25), "kurta": Color(0.9, 0.8, 0.4), "pants": Color(0.85, 0.85, 0.8)},
]

var coins := 0
var inventory := {}
var outfit := 0
var selected_mission := 0
var settings := {"music": 0.7, "sfx": 0.8, "quality": 1}
var missions: Array = []
var found := {}
var joy := Vector2.ZERO
var world_time := 0.35

var _music: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _sfx := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
    _rng.seed = 99
    _reset_state()
    load_game()
    _build_audio()
    apply_volumes()


func _notification(what: int) -> void:
    if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
        save_game()


func _reset_state() -> void:
    coins = 0
    inventory = {}
    found = {}
    selected_mission = 0
    missions = [
        {"id": "explore", "type": "landmark", "title": "Village Exploration", "desc": "Visit the 3 glowing landmarks", "goal": 3, "reward": 40, "progress": 0, "done": false},
        {"id": "coins", "type": "coin", "title": "Collect Coins", "desc": "Collect 15 coins", "goal": 15, "reward": 60, "progress": 0, "done": false},
        {"id": "deliver", "type": "deliver", "title": "Deliver Items", "desc": "Take a lassi from the stall to the General Store", "goal": 1, "reward": 50, "progress": 0, "done": false},
        {"id": "help", "type": "talk", "title": "Help Villagers", "desc": "Talk to 3 villagers", "goal": 3, "reward": 40, "progress": 0, "done": false},
        {"id": "hidden", "type": "hidden", "title": "Find Hidden Objects", "desc": "Find 3 hidden stars behind the houses", "goal": 3, "reward": 60, "progress": 0, "done": false},
        {"id": "challenge", "type": "challenge", "title": "Hilltop Challenge", "desc": "Climb the big hill and reach the flag", "goal": 1, "reward": 80, "progress": 0, "done": false},
        {"id": "unlock", "type": "unlock", "title": "Unlock New Areas", "desc": "Finish 3 missions, then enter the Farm Gate", "goal": 1, "reward": 100, "progress": 0, "done": false},
    ]


func completed_count() -> int:
    var n := 0
    for m in missions:
        if m["done"]:
            n += 1
    return n


func level() -> int:
    return 1 + int(completed_count() / 2.0)


func fire(kind: String, amount: int = 1) -> void:
    var changed := false
    for m in missions:
        if m["done"] or m["type"] != kind:
            continue
        m["progress"] = mini(int(m["progress"]) + amount, int(m["goal"]))
        changed = true
        if m["progress"] >= m["goal"]:
            m["done"] = true
            add_coins(int(m["reward"]), false)
            toast.emit("Mission complete: %s  +%d coins" % [m["title"], m["reward"]])
            play_sfx("reward")
    if changed:
        if missions[selected_mission]["done"]:
            for i in missions.size():
                if not missions[i]["done"]:
                    selected_mission = i
                    break
        missions_changed.emit()
        save_game()


func add_coins(n: int, pickup: bool = true) -> void:
    coins += n
    coins_changed.emit(coins)
    if pickup:
        fire("coin", n)


func add_item(item: String) -> void:
    inventory[item] = int(inventory.get(item, 0)) + 1
    inventory_changed.emit()
    save_game()


func remove_item(item: String) -> void:
    inventory.erase(item)
    inventory_changed.emit()
    save_game()


func has_save() -> bool:
    return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
    var md := {}
    for m in missions:
        md[m["id"]] = {"p": m["progress"], "d": m["done"]}
    var data := {"coins": coins, "inv": inventory, "outfit": outfit, "settings": settings, "m": md, "found": found, "sel": selected_mission}
    var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
    if f != null:
        f.store_string(JSON.stringify(data))
        f.close()


func load_game() -> void:
    if not FileAccess.file_exists(SAVE_PATH):
        return
    var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
    if f == null:
        return
    var parsed = JSON.parse_string(f.get_as_text())
    f.close()
    if typeof(parsed) != TYPE_DICTIONARY:
        return
    coins = int(parsed.get("coins", 0))
    inventory = parsed.get("inv", {})
    outfit = clampi(int(parsed.get("outfit", 0)), 0, OUTFITS.size() - 1)
    selected_mission = clampi(int(parsed.get("sel", 0)), 0, missions.size() - 1)
    var s: Dictionary = parsed.get("settings", {})
    for k in s:
        settings[k] = s[k]
    found = parsed.get("found", {})
    var md: Dictionary = parsed.get("m", {})
    for m in missions:
        if md.has(m["id"]):
            m["progress"] = int(md[m["id"]]["p"])
            m["done"] = bool(md[m["id"]]["d"])


func reset_progress() -> void:
    if FileAccess.file_exists(SAVE_PATH):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
    _reset_state()
    coins_changed.emit(coins)
    missions_changed.emit()
    inventory_changed.emit()


# ---------------------------------------------------------------- audio
func apply_volumes() -> void:
    if _music != null:
        _music.volume_db = linear_to_db(maxf(float(settings["music"]) * 0.6, 0.0001))
    if _wind != null:
        _wind.volume_db = linear_to_db(maxf(float(settings["sfx"]) * 0.4, 0.0001))


func play_sfx(sfx_name: String) -> void:
    if not _sfx.has(sfx_name):
        return
    var p: AudioStreamPlayer = _sfx[sfx_name]
    p.volume_db = linear_to_db(maxf(float(settings["sfx"]), 0.0001))
    p.play()


func _sfx_add(sfx_name: String, stream: AudioStream) -> void:
    var p := AudioStreamPlayer.new()
    p.stream = stream
    add_child(p)
    _sfx[sfx_name] = p


func _build_audio() -> void:
    _music = AudioStreamPlayer.new()
    _music.stream = _make_music()
    add_child(_music)
    _music.play()
    _wind = AudioStreamPlayer.new()
    _wind.stream = _make_wind()
    add_child(_wind)
    _wind.play()
    _sfx_add("jump", _wav(_tone(300.0, 0.25, 0.5, 7.0, 500.0), RATE, false))
    _sfx_add("coin", _wav(_tone(1200.0, 0.22, 0.45, 9.0, 600.0), RATE, false))
    _sfx_add("button", _wav(_tone(660.0, 0.08, 0.4, 25.0, 0.0), RATE, false))
    _sfx_add("talk", _wav(_tone(440.0, 0.12, 0.35, 15.0, 100.0), RATE, false))
    var chime := _tone(660.0, 0.15, 0.4, 8.0, 0.0)
    chime.append_array(_tone(880.0, 0.15, 0.4, 8.0, 0.0))
    chime.append_array(_tone(1320.0, 0.4, 0.4, 5.0, 0.0))
    _sfx_add("reward", _wav(chime, RATE, false))
    _sfx_add("step", _wav(_noise(0.09, 0.35, 30.0), RATE, false))


func _wav(samples: PackedFloat32Array, rate: int, looped: bool) -> AudioStreamWAV:
    var bytes := PackedByteArray()
    bytes.resize(samples.size() * 2)
    for i in samples.size():
        bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000.0))
    var w := AudioStreamWAV.new()
    w.format = AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate = rate
    w.stereo = false
    w.data = bytes
    if looped:
        w.loop_mode = AudioStreamWAV.LOOP_FORWARD
        w.loop_begin = 0
        w.loop_end = samples.size()
    return w


func _tone(freq: float, dur: float, vol: float, decay: float, slide: float) -> PackedFloat32Array:
    var n := int(RATE * dur)
    var s := PackedFloat32Array()
    s.resize(n)
    var ph := 0.0
    for i in n:
        var t := float(i) / RATE
        ph += TAU * (freq + slide * t) / RATE
        s[i] = sin(ph) * vol * exp(-decay * t)
    return s


func _noise(dur: float, vol: float, decay: float) -> PackedFloat32Array:
    var n := int(RATE * dur)
    var s := PackedFloat32Array()
    s.resize(n)
    var lp := 0.0
    for i in n:
        var t := float(i) / RATE
        lp = lp * 0.6 + _rng.randf_range(-1.0, 1.0) * 0.4
        s[i] = lp * vol * exp(-decay * t)
    return s


func _make_wind() -> AudioStreamWAV:
    var dur := 4.0
    var n := int(MRATE * dur)
    var s := PackedFloat32Array()
    s.resize(n)
    var lp := 0.0
    for i in n:
        var t := float(i) / MRATE
        lp = lp * 0.97 + _rng.randf_range(-1.0, 1.0) * 0.03
        s[i] = lp * 2.2 * sqrt(sin(PI * t / dur))
    return _wav(s, MRATE, true)


func _make_music() -> AudioStreamWAV:
    var beat := 0.6
    var beats := 16
    var n := int(MRATE * beat * beats)
    var s := PackedFloat32Array()
    s.resize(n)
    var scale := [0, 1, 4, 5, 7, 8, 11, 12]
    var melody := [0, 2, 3, 4, 3, 2, 1, 0, 4, 5, 4, 3, 2, 3, 1, 0]
    for i in n:
        var t := float(i) / MRATE
        var b := int(t / beat)
        var bt := t - b * beat
        var v := 0.10 * sin(TAU * 110.0 * t) + 0.05 * sin(TAU * 165.0 * t)
        var f := 220.0 * pow(2.0, float(scale[melody[b]]) / 12.0)
        v += 0.18 * (sin(TAU * f * t) + 0.35 * sin(TAU * f * 2.0 * t)) * exp(-5.0 * bt)
        if b % 2 == 0:
            v += 0.35 * sin(TAU * 62.0 * bt) * exp(-12.0 * bt)
        var off := bt - beat * 0.5
        if off > 0.0:
            v += _rng.randf_range(-1.0, 1.0) * 0.12 * exp(-40.0 * off)
        s[i] = v
    return _wav(s, MRATE, true)
