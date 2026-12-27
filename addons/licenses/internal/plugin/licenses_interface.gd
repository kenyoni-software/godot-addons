extends Node

const Licenses := preload("res://addons/licenses/licenses.gd")
const Component := preload("res://addons/licenses/component.gd")
const EditorDockScript := preload("res://addons/licenses/internal/editor_dock.gd")
const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")
const Warn := preload("res://addons/licenses/internal/utils/warn.gd")

signal components_changed()
signal cfg_path_changed(new_path: String)

const KNOWN_LICENSE_IDENTIFIERS: Dictionary = {
    "agpl-3.0": "AGPL-3.0",
    "apache-2.0": "Apache-2.0",
    "artistic-2.0": "Artistic-2.0",
    "bsd-2-clause": "BSD-2-Clause",
    "bsd-3-clause": "BSD-3-Clause",
    "bsl-1.0": "BSL-1.0",
    "cc0-1.0": "CC0-1.0",
    "epl-2.0": "EPL-2.0",
    "gpl-2.0": "GPL-2.0",
    "gpl-2.0-only": "GPL-2.0-only",
    "gpl-2.0-or-later": "GPL-2.0-or-later",
    "gpl-3.0": "GPL-3.0",
    "gpl-3.0-only": "GPL-3.0-only",
    "gpl-3.0-or-later": "GPL-3.0-or-later",
    "isc": "ISC",
    "lgpl-2.1": "LGPL-2.1",
    "lgpl-3.0": "LGPL-3.0",
    "mit": "MIT",
    "mpl-2.0": "MPL-2.0",
    "unlicense": "Unlicense",
    "zlib": "Zlib",
}

class AddonInfo:
    extends RefCounted

    var name: String
    var cfg_path: String

    func _init(name_: String = "", cfg_path_: String = "") -> void:
        self.name = name_
        self.cfg_path = cfg_path_

var _editor_dock: EditorDockScript

var _components: Array[Component] = []
var _last_load_error: String = ""
## Internal testing hook: when false, cfg path changes stay in memory.
var persist_project_settings: bool = true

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

static func get_license_warning_state(license: Component.License) -> int:
    if license == null:
        return Warn.State.NONE
    var warnings: PackedStringArray = license.get_warnings()
    if warnings.is_empty():
        return Warn.State.NONE
    var error_count: int = 0
    if _is_missing_res_file(license.file):
        error_count = 1
    return _warning_state_from_counts(warnings.size(), error_count)

static func get_component_warning_state(component: Component) -> int:
    if component == null:
        return Warn.State.NONE
    var warnings: PackedStringArray = component.get_warnings()
    if warnings.is_empty():
        return Warn.State.NONE
    var error_count: int = 0
    for path: String in component.paths:
        if _is_missing_res_path(path):
            error_count += 1
    for license: Component.License in component.licenses:
        if _is_missing_res_file(license.file):
            error_count += 1
    return _warning_state_from_counts(warnings.size(), error_count)

static func get_path_warning_state(path: String) -> int:
    if path == "":
        return Warn.State.WARNING
    var resolved_path: String = PathUtils.resolve_res_path(path)
    if resolved_path == "":
        return Warn.State.NONE
    if FileAccess.file_exists(resolved_path) || DirAccess.dir_exists_absolute(resolved_path):
        return Warn.State.NONE
    return Warn.State.ERROR

static func _warning_state_from_counts(warning_count: int, error_count: int) -> int:
    var state: int = Warn.State.NONE
    if warning_count > error_count:
        state = state | Warn.State.WARNING
    if error_count > 0:
        state = state | Warn.State.ERROR
    return state

static func _is_missing_res_file(file_path: String) -> bool:
    if file_path == "":
        return false
    var resolved_path: String = PathUtils.resolve_res_path(file_path)
    return resolved_path != "" && !FileAccess.file_exists(resolved_path)

static func _is_missing_res_path(path: String) -> bool:
    if path == "":
        return false
    var resolved_path: String = PathUtils.resolve_res_path(path)
    if resolved_path == "":
        return false
    return !(FileAccess.file_exists(resolved_path) || DirAccess.dir_exists_absolute(resolved_path))

func emit_components_changed() -> void:
    self.components_changed.emit()

func set_cfg_path(new_path: String) -> void:
    var resolved_path: String = ResourceUID.ensure_path(new_path).simplify_path()
    if self.persist_project_settings:
        Licenses.set_license_data_filepath(resolved_path)
    else:
        ProjectSettings.set_setting(Licenses.CFG_KEY_DATA_FILE, resolved_path)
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

func rename_category(old_category: String, new_name: String) -> bool:
    if new_name == old_category:
        return false
    var changed: bool = false
    for comp: Component in self._components:
        if comp.category == old_category:
            comp.category = new_name
            changed = true
    if changed:
        self.sort_custom(Licenses.compare_components_ascending)
        self.emit_components_changed()
    return changed

## Scans recursively for addon plugin.cfg files.
func get_addon_paths(path: String = "res://addons/") -> PackedStringArray:
    var plugin_paths: PackedStringArray = []
    for dir: String in DirAccess.get_directories_at(path):
        var plugin_path: String = path.path_join(dir)
        var cfg_path: String = plugin_path.path_join("plugin.cfg")
        if FileAccess.file_exists(cfg_path):
            plugin_paths.append(ResourceUID.ensure_path(cfg_path).simplify_path())
        plugin_paths.append_array(self.get_addon_paths(plugin_path))
    return plugin_paths

func get_addons(path: String = "res://addons/") -> Array[AddonInfo]:
    var addons: Array[AddonInfo] = []
    for cfg_path: String in self.get_addon_paths(path):
        var cfg: Dictionary = self.get_addon_config(cfg_path)
        if !cfg.has("plugin") || typeof(cfg["plugin"]) != TYPE_DICTIONARY:
            push_warning("Addon at " + cfg_path + " has no plugin section, skipping...")
            continue
        var plugin_data: Dictionary = cfg["plugin"]
        var plugin_name: String = str(plugin_data.get("name", ""))
        if plugin_name.strip_edges() == "":
            push_warning("Addon at " + cfg_path + " has no name, skipping...")
            continue
        addons.append(AddonInfo.new(plugin_name, cfg_path))
    addons.sort_custom(func(lhs: AddonInfo, rhs: AddonInfo) -> bool:
        return lhs.name.nocasecmp_to(rhs.name) == -1
    )
    return addons

func get_addon_config(path: String) -> Dictionary:
    var resolved_path: String = ResourceUID.ensure_path(path).simplify_path()
    var config: ConfigFile = ConfigFile.new()
    var err: int = config.load(resolved_path)
    if err != OK:
        push_warning("Could not load " + resolved_path)
        return {}

    var cfg_data: Dictionary = {}
    for section: String in config.get_sections():
        var section_data: Dictionary = {}
        for key: String in config.get_section_keys(section):
            section_data[key] = config.get_value(section, key)
        cfg_data[section] = section_data
    return cfg_data

func create_component_from_addon(cfg_path: String) -> Component:
    var resolved_cfg_path: String = ResourceUID.ensure_path(cfg_path).simplify_path()
    var cfg: Dictionary = self.get_addon_config(resolved_cfg_path)
    if !cfg.has("plugin") || typeof(cfg["plugin"]) != TYPE_DICTIONARY:
        push_warning("Addon at " + resolved_cfg_path + " has no plugin section, skipping...")
        return null
    var plugin_data: Dictionary = cfg["plugin"]
    var plugin_name: String = str(plugin_data.get("name", ""))
    if plugin_name.strip_edges() == "":
        push_warning("Addon at " + resolved_cfg_path + " has no name, skipping...")
        return null
    var component: Component = Component.new()
    component.name = plugin_name
    component.description = str(plugin_data.get("description", ""))
    var author: String = str(plugin_data.get("author", ""))
    if author.strip_edges() != "":
        component.copyright.append(author)
    component.version = str(plugin_data.get("version", ""))
    var license_value: String = str(plugin_data.get("license", ""))
    if license_value.strip_edges() != "":
        var license: Component.License = Component.License.new()
        license.name = license_value
        var known_identifier: String = str(KNOWN_LICENSE_IDENTIFIERS.get(license_value.strip_edges().to_lower(), ""))
        if known_identifier != "":
            license.identifier = known_identifier
        component.licenses.append(license)
    component.paths.append(ResourceUID.ensure_path(resolved_cfg_path.get_base_dir()).simplify_path())
    return component

func get_engine_component_names() -> PackedStringArray:
    var names: PackedStringArray = []
    for info: Dictionary in Engine.get_copyright_info():
        var info_name: String = str(info.get("name", ""))
        if info_name != "":
            names.append(info_name)
    return names

func get_engine_components() -> Array[Component]:
    return Licenses.get_engine_components()

func create_component_from_engine(engine_name: String) -> Component:
    var component: Component = Licenses.get_engine_component(engine_name)
    if component == null:
        return null
    component.readonly = false
    return component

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
