@tool
extends VBoxContainer

const Component := preload("res://addons/licenses/component.gd")
const Warn := preload("res://addons/licenses/internal/utils/warn.gd")
const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")
const DropManager := preload("res://addons/licenses/internal/utils/drop_manager.gd")
const ResourcePathItem := preload("res://addons/licenses/internal/component_view/resource_path_item.gd")
const ResourcePathItemScene: PackedScene = preload("res://addons/licenses/internal/component_view/resource_path_item.tscn")

signal component_edited(component: Component)

@export var _add_button: Button
@export var _items: VBoxContainer

var _component: Component:
    set = set_component
var _updating: bool = false

func set_component(new_component: Component) -> void:
    _component = new_component

func _ready() -> void:
    self._add_button.icon = self.get_theme_icon(&"Add", &"EditorIcons")
    self._add_button.pressed.connect(self._on_add_pressed)

func refresh() -> void:
    self._updating = true
    self._clear_items()
    if self._component != null:
        self._add_button.visible = !self._component.readonly
        for path: String in self._component.paths:
            self._add_item(path)
    else:
        self._add_button.visible = false
    self._updating = false

func _clear_items() -> void:
    for child: Node in self._items.get_children():
        self._items.remove_child(child)
        child.queue_free()

func _add_item(path: String) -> void:
    var new_item: ResourcePathItem = ResourcePathItemScene.instantiate()
    new_item.path_changed.connect(self._on_path_changed.bind(new_item))
    new_item.remove.connect(self._on_remove.bind(new_item))
    self._items.add_child(new_item)
    new_item.text = ResourceUID.ensure_path(path).simplify_path()
    new_item.readonly = self._component.readonly
    self._update_item_warning(new_item, path)

func _update_item_warning(item: ResourcePathItem, path: String) -> void:
    var description: String = Component._get_path_warning(path)
    var state: int = LicensesInterface.get_path_warning_state(path)
    if description != "" && state != Warn.State.NONE:
        item.set_warning(Warn.Warning.new(state, description))
    else:
        item.set_warning(null)

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
    if self._component == null || self._component.readonly:
        return false
    return !DropManager.get_dropped_paths(data).is_empty()

func _drop_data(_at_position: Vector2, data: Variant) -> void:
    if self._component == null || self._component.readonly:
        return
    var dropped_paths: PackedStringArray = DropManager.get_dropped_paths(data)
    if dropped_paths.is_empty():
        return
    for dropped_path: String in dropped_paths:
        self._component.paths.append(dropped_path)
        self._add_item(dropped_path)
    self.component_edited.emit(self._component)

func _on_add_pressed() -> void:
    if self._component == null || self._component.readonly:
        return
    self._component.paths.append("")
    self._add_item("")
    self.component_edited.emit(self._component)

func _on_path_changed(new_path: String, item: ResourcePathItem) -> void:
    if self._updating || self._component == null || self._component.readonly:
        return
    var index: int = item.get_index()
    if index < 0 || index >= self._component.paths.size():
        return
    self._component.paths[index] = new_path
    self._update_item_warning(item, new_path)
    self.component_edited.emit(self._component)

func _on_remove(item: ResourcePathItem) -> void:
    if self._updating || self._component == null || self._component.readonly:
        return
    var index: int = item.get_index()
    if index < 0 || index >= self._component.paths.size():
        return
    self._component.paths.remove_at(index)
    self._items.remove_child(item)
    item.queue_free()
    self.component_edited.emit(self._component)
