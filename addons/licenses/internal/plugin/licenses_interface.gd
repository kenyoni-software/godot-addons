extends Node

const Licenses := preload("res://addons/licenses/licenses.gd")
const Component := preload("res://addons/licenses/component.gd")
const EditorDockScript := preload("res://addons/licenses/internal/editor_dock.gd")
const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")

signal components_changed()
signal cfg_path_changed(new_path: String)

var _editor_dock: EditorDockScript

var _components: Array[Component] = []
var _last_load_error: String = ""

func set_editor_dock(editor_dock: EditorDockScript) -> void:
    self._editor_dock = editor_dock

func show_dock(show_comp: Component = null) -> void:
    if show_comp != null:
        self._editor_dock.show_component(show_comp)
    self._editor_dock.make_visible()

func load_licenses(license_path: String) -> Licenses.LoadResult:
    var resolved_path: String = ResourceUID.ensure_path(license_path).simplify_path()
    var res: Licenses.LoadResult = Licenses.load(resolved_path)
    if res.err_msg != "":
        self._last_load_error = res.err_msg
        return res

    self._components = res.components
    self.sort_custom(Licenses.compare_components_ascending)
    self._last_load_error = ""
    self.emit_components_changed()
    return res

func get_last_load_error() -> String:
    return self._last_load_error

func emit_components_changed() -> void:
    self.components_changed.emit()

func set_cfg_path(new_path: String) -> void:
    var resolved_path: String = ResourceUID.ensure_path(new_path).simplify_path()
    Licenses.set_license_data_filepath(resolved_path)
    self.cfg_path_changed.emit(resolved_path)

func add_component(component: Component) -> void:
    self._components.append(component)
    self._components.sort_custom(Licenses.compare_components_ascending)

func components() -> Array[Component]:
    return self._components

func get_at(idx: int) -> Component:
    return self._components[idx]

func remove_at(idx: int) -> void:
    self._components.remove_at(idx)

func remove_component(component: Component) -> void:
    var idx: int = self._components.find(component)
    if idx == -1:
        return
    self.remove_at(idx)

func sort_custom(fn: Callable) -> void:
    self._components.sort_custom(fn)

func count() -> int:
    return len(self._components)

func find_by_id(id: String) -> Component:
    if id == "":
        return null
    for comp: Component in self._components:
        if comp.id == id:
            return comp
    return null

func get_components_in_path(path: String) -> Array[Component]:
    var res: Array[Component] = []
    var resolved_path: String = PathUtils.resolve_res_path(path)
    if resolved_path == "":
        return res
    for comp: Component in self._components:
        for idx: int in range(comp.paths.size()):
            if PathUtils.overlaps(comp.paths[idx], resolved_path):
                res.append(comp)
                break
    return res

static func create_interface() -> Node:
    var tree: SceneTree = Engine.get_main_loop() as SceneTree
    if tree == null:
        push_error("LicensesInterface: could not access the SceneTree")
        return null
    var root: Window = tree.get_root()
    var existing: Node = root.get_node_or_null("kenyoni_license_manager_interface")
    if existing != null:
        if is_instance_valid(existing) && !existing.is_queued_for_deletion():
            return existing
        root.remove_child(existing)
        if is_instance_valid(existing) && !existing.is_queued_for_deletion():
            existing.free()
    var li: Node = new()
    li.name = "kenyoni_license_manager_interface"
    # EditorInterface.get_base_control() is not used to avoid dependency on Godot editor
    root.add_child(li)
    return li

static func get_interface():
    var tree: SceneTree = Engine.get_main_loop() as SceneTree
    if tree == null:
        push_error("LicensesInterface: could not access the SceneTree")
        return null
    var node: Node = tree.get_root().get_node_or_null("kenyoni_license_manager_interface")
    if !is_instance_valid(node):
        push_error("LicensesInterface: interface node 'kenyoni_license_manager_interface' is missing")
        return null
    return node

static func remove_interface() -> void:
    var tree: SceneTree = Engine.get_main_loop() as SceneTree
    if tree == null:
        return
    var root: Window = tree.get_root()
    var node: Node = root.get_node_or_null("kenyoni_license_manager_interface")
    if !is_instance_valid(node):
        return
    root.remove_child(node)
    if !node.is_queued_for_deletion():
        node.free()
