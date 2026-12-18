class_name UIKit
extends RefCounted


static func box(bg: Color, radius: int = 18, margin: int = 10, border: Color = Color(0, 0, 0, 0), bw: int = 0) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = bg
    s.set_corner_radius_all(radius)
    s.border_color = border
    s.set_border_width_all(bw)
    s.set_content_margin_all(margin)
    return s


static func label(text: String, size: int = 24, color: Color = Color.WHITE) -> Label:
    var l := Label.new()
    l.text = text
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
    l.add_theme_constant_override("outline_size", 4)
    return l


static func button(text: String, size: Vector2 = Vector2(260, 64), color: Color = Color(0.95, 0.5, 0.1)) -> Button:
    var b := Button.new()
    b.text = text
    b.custom_minimum_size = size
    b.focus_mode = Control.FOCUS_NONE
    b.add_theme_font_size_override("font_size", 26)
    b.add_theme_color_override("font_color", Color.WHITE)
    b.add_theme_color_override("font_hover_color", Color.WHITE)
    b.add_theme_color_override("font_pressed_color", Color.WHITE)
    b.add_theme_stylebox_override("normal", box(color))
    b.add_theme_stylebox_override("hover", box(color.lightened(0.15)))
    b.add_theme_stylebox_override("pressed", box(color.darkened(0.25)))
    b.pressed.connect(_click)
    return b


static func _click() -> void:
    Game.play_sfx("button")


static func slider_row(title: String, value: float, cb: Callable) -> HBoxContainer:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 14)
    var l := label(title, 22)
    l.custom_minimum_size = Vector2(130, 0)
    row.add_child(l)
    var s := HSlider.new()
    s.min_value = 0.0
    s.max_value = 1.0
    s.step = 0.05
    s.value = value
    s.custom_minimum_size = Vector2(260, 40)
    s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    s.value_changed.connect(cb)
    row.add_child(s)
    return row


static func spacer(h: float) -> Control:
    var c := Control.new()
    c.custom_minimum_size = Vector2(0, h)
    return c
