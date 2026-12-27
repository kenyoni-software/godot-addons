@tool
extends HBoxContainer

const Component := preload("res://addons/licenses/component.gd")
const Licenses := preload("res://addons/licenses/licenses.gd")
const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")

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

signal add_component(component: Component)
signal show_engine_components(show: bool)
signal update_dependencies_requested()
signal collapse_all_requested()
signal expand_all_requested()

enum _MenuOptions {
    SHOW_ENGINE_COMPONENTS,
    UPDATE_DEPENDENCIES,
    COLLAPSE_ALL,
    EXPAND_ALL
}

enum _AddMenuOptions {
    NEW_COMPONENT,
    ADD_FROM_PLUGIN,
    ADD_FROM_ENGINE
}

@export var _add_menu: MenuButton
@export var _dep_label: Label
@export var _dep_count: Label
@export var _menu_button: MenuButton

@export var dependency_count: int = 0:
    set = set_dependency_count

var _li: LicensesInterface
var _add_plugin_menu: PopupMenu = PopupMenu.new()
var _add_engine_menu: PopupMenu = PopupMenu.new()

func set_dependency_count(new_count: int) -> void:
    dependency_count = new_count
    if self._dep_count != null:
        self._dep_count.text = str(new_count)

func _ready() -> void:
    self._li = LicensesInterface.get_interface()

    self._dep_label.add_theme_font_override("font", self.get_theme_font(&"title", &"EditorFonts"))
    self._add_menu.icon = self.get_theme_icon(&"Add", &"EditorIcons")
    self._menu_button.icon = self.get_theme_icon(&"GuiTabMenuHl", &"EditorIcons")
    var menu: PopupMenu = self._menu_button.get_popup()
    menu.add_check_item("Show Engine Components", _MenuOptions.SHOW_ENGINE_COMPONENTS)
    menu.add_item("Update Dependencies", _MenuOptions.UPDATE_DEPENDENCIES)
    menu.add_separator()
    menu.add_item("Collapse All", _MenuOptions.COLLAPSE_ALL)
    menu.add_item("Expand All", _MenuOptions.EXPAND_ALL)
    menu.id_pressed.connect(self._on_menu_id_pressed)

    var add_menu: PopupMenu = self._add_menu.get_popup()
    add_menu.add_child(self._add_plugin_menu)
    add_menu.add_child(self._add_engine_menu)
    add_menu.add_item("New Component", _AddMenuOptions.NEW_COMPONENT)
    add_menu.set_item_icon(0, get_theme_icon(&"New", &"EditorIcons"))
    add_menu.add_submenu_node_item("Generate from Addon", self._add_plugin_menu, _AddMenuOptions.ADD_FROM_PLUGIN)
    add_menu.set_item_icon(1, get_theme_icon(&"EditorPlugin", &"EditorIcons"))
    add_menu.add_submenu_node_item("Generate from Engine", self._add_engine_menu, _AddMenuOptions.ADD_FROM_ENGINE)
    add_menu.set_item_icon(2, get_theme_icon(&"Godot", &"EditorIcons"))
    add_menu.id_pressed.connect(self._on_add_id_pressed)

    self._add_plugin_menu.id_pressed.connect(self._on_plugin_add_id_pressed)
    self._add_plugin_menu.search_bar_enabled = true
    self._add_plugin_menu.search_bar_min_item_count = 10
    self._add_plugin_menu.search_bar_fuzzy_search_enabled = true
    self._create_plugin_menu_items()

    self._add_engine_menu.id_pressed.connect(self._on_engine_add_id_pressed)
    self._add_engine_menu.search_bar_enabled = true
    self._add_engine_menu.search_bar_fuzzy_search_enabled = true
    self._create_engine_menu_items()

    self.dependency_count = self.dependency_count

# get plugin config as dictionary
func _get_plugin_config(path: String) -> Dictionary:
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

func _create_engine_menu_items() -> void:
    self._add_engine_menu.clear(true)
    for info: Dictionary in Engine.get_copyright_info():
        var info_name: String = str(info.get("name", ""))
        if info_name == "":
            continue
        var idx: int = self._add_engine_menu.item_count
        self._add_engine_menu.add_item(info_name)
        self._add_engine_menu.set_item_metadata(idx, info_name)

    # set max size to ~10 items
    var min_size: Vector2 = self._add_engine_menu.get_contents_minimum_size()
    min_size.y = 280
    self._add_engine_menu.max_size = min_size

class _PluginItem:
    extends RefCounted

    var name: String
    var path: String

    func _init(name_: String, path_: String) -> void:
        self.name = name_
        self.path = path_

## will delete the existing menu and recreate it
func _create_plugin_menu_items() -> void:
    self._add_plugin_menu.clear(true)

    var plugins: Array[_PluginItem] = []
    for path: String in self._get_plugin_paths("res://addons/"):
        var cfg: Dictionary = self._get_plugin_config(path)
        var plugin_section: Variant = cfg.get("plugin", {})
        if typeof(plugin_section) != TYPE_DICTIONARY:
            push_warning("Addon at " + path + " has no plugin section, skipping...")
            continue
        var plugin_data: Dictionary = plugin_section
        var plugin_name: String = str(plugin_data.get("name", ""))
        if plugin_name.strip_edges() == "":
            push_warning("Addon at " + path + " has no name, skipping...")
            continue
        plugins.append(_PluginItem.new(plugin_name, ResourceUID.ensure_path(path).simplify_path()))

    plugins.sort_custom(func(lhs: _PluginItem, rhs: _PluginItem) -> bool:
        return lhs.name.nocasecmp_to(rhs.name) == -1
    )

    for item: _PluginItem in plugins:
        var idx: int = self._add_plugin_menu.item_count
        self._add_plugin_menu.add_item(item.name)
        self._add_plugin_menu.set_item_tooltip(idx, item.path)
        self._add_plugin_menu.set_item_metadata(idx, item.path)
    # set max size to ~10 items
    var min_size: Vector2 = self._add_plugin_menu.get_contents_minimum_size()
    min_size.y = 284
    self._add_plugin_menu.max_size = min_size

## Scans for plugins recursively
func _get_plugin_paths(path: String) -> PackedStringArray:
    var plugins: PackedStringArray = []
    for dir: String in DirAccess.get_directories_at(path):
        var plugin_path: String = path.path_join(dir)
        var cfg_path: String = plugin_path.path_join("plugin.cfg")
        if FileAccess.file_exists(cfg_path):
            plugins.append(ResourceUID.ensure_path(cfg_path).simplify_path())
        plugins.append_array(self._get_plugin_paths(plugin_path))
    return plugins

# add license entry based on engine entry
func _on_engine_add_id_pressed(id: int) -> void:
    if id < 0 || id >= self._add_engine_menu.item_count:
        return
    var engine_name: Variant = self._add_engine_menu.get_item_metadata(id)
    if engine_name == null:
        return
    var component: Component = Licenses.get_engine_component(str(engine_name))
    if component == null:
        return
    component.readonly = false
    self.add_component.emit(component)

# add component entry based on plugin cfg
func _on_plugin_add_id_pressed(id: int) -> void:
    if id < 0 || id >= self._add_plugin_menu.item_count:
        return
    var cfg_path_value: Variant = self._add_plugin_menu.get_item_metadata(id)
    if cfg_path_value == null:
        return
    var cfg_path: String = ResourceUID.ensure_path(str(cfg_path_value)).simplify_path()
    var cfg: Dictionary = self._get_plugin_config(cfg_path)
    var plugin_section: Variant = cfg.get("plugin", {})
    if typeof(plugin_section) != TYPE_DICTIONARY:
        push_warning("Addon at " + cfg_path + " has no plugin section, skipping...")
        return
    var plugin_data: Dictionary = plugin_section
    var plugin_name: String = str(plugin_data.get("name", ""))
    if plugin_name.strip_edges() == "":
        push_warning("Addon at " + cfg_path + " has no name, skipping...")
        return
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
    component.paths.append(ResourceUID.ensure_path(cfg_path.get_base_dir()).simplify_path())
    self.add_component.emit(component)

func _on_menu_id_pressed(id: int) -> void:
    var menu: PopupMenu = self._menu_button.get_popup()
    match id:
        _MenuOptions.SHOW_ENGINE_COMPONENTS:
            var idx: int = menu.get_item_index(_MenuOptions.SHOW_ENGINE_COMPONENTS)
            menu.toggle_item_checked(idx)
            self.show_engine_components.emit(menu.is_item_checked(idx))
        _MenuOptions.UPDATE_DEPENDENCIES:
            self._create_plugin_menu_items()
            self._create_engine_menu_items()
            self.update_dependencies_requested.emit()
        _MenuOptions.COLLAPSE_ALL:
            self.collapse_all_requested.emit()
        _MenuOptions.EXPAND_ALL:
            self.expand_all_requested.emit()

func _on_add_id_pressed(id: int) -> void:
    match id:
        _AddMenuOptions.NEW_COMPONENT:
            var component: Component = Component.new()
            self.add_component.emit(component)
