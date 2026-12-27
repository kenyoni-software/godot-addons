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
    if !self.files_dropped.get_connections().is_empty():
        self.files_dropped.emit(paths)
        return
    # Fallback for controls whose parent has not connected the signal yet.
    var ancestor: Node = self.get_parent()
    while ancestor != null:
        if ancestor.has_method(&"_on_files_dropped"):
            ancestor.call(&"_on_files_dropped", paths)
            return
        ancestor = ancestor.get_parent()
