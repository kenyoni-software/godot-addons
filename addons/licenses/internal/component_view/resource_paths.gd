@tool
extends VBoxContainer

const Component := preload("res://addons/licenses/component.gd")
const Warn := preload("res://addons/licenses/internal/utils/warn.gd")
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
    self._add_button.tooltip_text = "Add resource path"
    self._add_button.pressed.connect(self._on_add_pressed)

func refresh() -> void:
    self._updating = true
    self._clear_items()
    if self._component != null:
        self._add_button.disabled = self._component.readonly
        for path: String in self._component.paths:
            self._add_item(path)
    else:
        self._add_button.disabled = true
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
    new_item.text = path
    new_item.readonly = self._component.readonly
    self._update_item_warning(new_item, path)

func _update_item_warning(item: ResourcePathItem, path: String) -> void:
    if path == "" || (!FileAccess.file_exists(path) && !DirAccess.dir_exists_absolute(path)):
        var warning: Warn.Warning = Warn.Warning.new()
        warning.state = Warn.State.WARNING
        if path == "":
            warning.description = "path is empty"
        else:
            warning.description = "path '" + path + "' does not exist"
        item.set_warning(warning)
    else:
        item.set_warning(null)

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
