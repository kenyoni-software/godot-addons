@tool
extends EditorDock

const Component := preload("res://addons/licenses/component.gd")
const Licenses := preload("res://addons/licenses/internal/licenses.gd")

@export var _licenses: Licenses

func _init() -> void:
    self.available_layouts = EditorDock.DOCK_LAYOUT_ALL | EditorDock.DOCK_LAYOUT_MAIN_SCREEN
    self.closable = true
    self.default_slot = EditorDock.DOCK_SLOT_BOTTOM

func show_component(comp: Component) -> void:
    self._licenses.show_component(comp)
