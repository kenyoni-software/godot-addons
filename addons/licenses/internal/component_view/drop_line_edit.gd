@tool
extends LineEdit

const DropManager := preload("res://addons/licenses/internal/utils/drop_manager.gd")

signal files_dropped(paths: PackedStringArray)

@export var allow_directories: bool = true

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
    if !self.editable:
        return false
    return !DropManager.get_dropped_paths(data, self.allow_directories).is_empty()

func _drop_data(_at_position: Vector2, data: Variant) -> void:
    if !self.editable:
        return
    var paths: PackedStringArray = DropManager.get_dropped_paths(data, self.allow_directories)
    if paths.is_empty():
        return
    self.text = paths[0]
    self.files_dropped.emit(paths)
