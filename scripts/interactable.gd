class_name Interactable
extends Node3D

var hint := "Interact"
var callback: Callable


func _ready() -> void:
    add_to_group("interactable")


func interact(player: Node) -> void:
    if callback.is_valid():
        callback.call(player)
