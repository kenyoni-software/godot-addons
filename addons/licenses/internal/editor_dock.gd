@tool
extends EditorDock

const Component := preload("res://addons/licenses/component.gd")
const LicenseManager := preload("res://addons/licenses/internal/license_manager.gd")

@export var _license_manager: LicenseManager
@export var _panel_container: PanelContainer

func _init() -> void:
    self.available_layouts = EditorDock.DOCK_LAYOUT_ALL | EditorDock.DOCK_LAYOUT_MAIN_SCREEN
    self.closable = true
    self.default_slot = EditorDock.DOCK_SLOT_BOTTOM

func _ready() -> void:
    self._panel_container.add_theme_stylebox_override(&"panel", EditorInterface.get_editor_theme().get_stylebox(&"Background", &"EditorStyles"))

func show_component(comp: Component) -> void:
    self._license_manager.show_component(comp)

func flush_pending_save() -> bool:
    if self._license_manager == null:
        return true
    return self._license_manager.flush_pending_save()
