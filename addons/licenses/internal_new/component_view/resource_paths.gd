extends VBoxContainer

const Component := preload("res://addons/licenses/component.gd")
const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")
const ResourcePathItem := preload("res://addons/licenses/internal_new/component_view/resource_path_item.gd")
const ResourcePathItemScene: PackedScene = preload("res://addons/licenses/internal_new/component_view/resource_path_item.tscn")

@export var _add_button: Button
@export var _items: VBoxContainer

var _component: Component:
    set = set_component

func set_component(new_component: Component) -> void:
    _component = new_component

func _ready() -> void:
    self._add_button.icon = self.get_theme_icon(&"Add", &"EditorIcons")
    
    self._add_button.pressed.connect(self._on_add_pressed)

func _on_add_pressed() -> void:
    self._component.paths.append("")
    (LicensesInterface.get_interface() as LicensesInterface).emit_components_changed()
    var new_item: ResourcePathItem = ResourcePathItemScene.instantiate()
    new_item.path_changed.connect(self._on_path_changed.bind(new_item))
    new_item.remove.connect(self._on_remove.bind(new_item))
    self._items.add_child(new_item)

func _on_path_changed(path: String, item: ResourcePathItem) -> void:
    self._component.paths[item.get_index()] = path
    (LicensesInterface.get_interface() as LicensesInterface).emit_components_changed()

func _on_remove(item: ResourcePathItem) -> void:
    var index: int = item.get_index()
    self._component.paths.remove_at(index)
    self._items.remove_child(item)
    (LicensesInterface.get_interface() as LicensesInterface).emit_components_changed()
