@tool
extends HBoxContainer

const Licenses := preload("res://addons/licenses/licenses.gd")
const Component := preload("res://addons/licenses/component.gd")
const ComponentTree := preload("res://addons/licenses/internal/components_tree.gd")

signal add_component(comp: Component)
signal show_engine_components(show: bool)

@export var _menu_button: Button = null
@export var _add_button: Button = null

var _menu: PopupMenu
var _add_menu: PopupMenu
var _add_plugin_menu: PopupMenu
var _add_engine_menu: PopupMenu

func _ready() -> void:
    self._menu_button.icon = self.get_theme_icon(&"GuiTabMenuHl", &"EditorIcons")
    self._menu_button.pressed.connect(self._on_menu_pressed)
    self._add_button.icon = self.get_theme_icon(&"Add", &"EditorIcons")
    self._add_button.pressed.connect(self._on_add_pressed)

    self._menu = PopupMenu.new()
    self._menu.add_check_item("Show Engine Components", 0)
    self._menu.id_pressed.connect(self._on_menu_id_pressed)
    self.add_child(self._menu)

    self._add_menu = PopupMenu.new()
    self._add_plugin_menu = PopupMenu.new()
    self._add_plugin_menu.id_pressed.connect(self._on_plugin_add_id_pressed)
    self._add_menu.add_child(self._add_plugin_menu)
    self._create_plugin_menu_items()
    self._create_engine_menu_items()
    self._add_menu.add_item("New Component", 0)
    self._add_menu.set_item_icon(0, get_theme_icon(&"New", &"EditorIcons"))
    self._add_menu.add_submenu_node_item("Generate from Addon", self._add_plugin_menu, 1)
    self._add_menu.set_item_icon(1, get_theme_icon(&"EditorPlugin", &"EditorIcons"))
    self._add_menu.add_submenu_node_item("Generate from Engine", self._add_engine_menu, 2)
    self._add_menu.set_item_icon(2, get_theme_icon(&"Godot", &"EditorIcons"))
    self._add_menu.id_pressed.connect(self._on_add_id_pressed)
    self.add_child(self._add_menu)

# get plugin config as dictionary
func _get_plugin_config(path: String) -> Dictionary:
    var config: ConfigFile = ConfigFile.new()
    var err: int = config.load(path)
    if err != OK:
        push_warning("Could not load " + path)
        return {}

    var cfg_data: Dictionary = {}
    for section: String in config.get_sections():
        var section_data: Dictionary = {}
        for key: String in config.get_section_keys(section):
            section_data[key] = config.get_value(section, key)
        cfg_data[section] = section_data
    return cfg_data

func _create_engine_menu_items() -> void:
    self._add_engine_menu = PopupMenu.new()
    self._add_engine_menu.id_pressed.connect(self._on_engine_add_id_pressed)
    self._add_menu.add_child(self._add_engine_menu)

    var idx: int = 0
    for info: Dictionary in Engine.get_copyright_info():
        self._add_engine_menu.add_item(info["name"])
        self._add_engine_menu.set_item_metadata(idx, info["name"])
        idx = idx + 1

    # set max size to ~10 items
    var min_size: Vector2 = self._add_engine_menu.get_contents_minimum_size()
    min_size.y = 280
    self._add_engine_menu.max_size = min_size

class _PluginItem:
    extends RefCounted

    var name: String
    var path: String

    func _init(name: String, path: String) -> void:
        self.name = name
        self.path = path

## will delete the existing menu and recreate it
func _create_plugin_menu_items() -> void:
    self._add_plugin_menu.clear(true)

    var plugins: Array[_PluginItem] = []
    for path: String in self._get_plugin_paths("res://addons/"):
        var cfg: Dictionary = self._get_plugin_config(path)
        var name: String = cfg.get("plugin", {}).get("name", "")
        if name == "":
            push_warning("Addon at " + path + " has no name, skipping...")
            continue
        plugins.append(_PluginItem.new(name, path))

    plugins.sort_custom(func(lhs: _PluginItem, rhs: _PluginItem) -> bool:
        return lhs.name.nocasecmp_to(rhs.name) == -1
    )

    for idx: int in range(len(plugins)):
        var item: _PluginItem = plugins[idx]
        self._add_plugin_menu.add_item(item.name)
        self._add_plugin_menu.set_item_tooltip(idx, item.path)
        self._add_plugin_menu.set_item_metadata(idx, item.path)
        idx = idx + 1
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
            plugins.append(cfg_path)
        plugins.append_array(self._get_plugin_paths(path.path_join(dir)))
    return plugins

func _on_add_pressed() -> void:
    self._add_menu.popup_on_parent(Rect2(self._add_button.global_position + Vector2(0.0, self._add_button.size.y), self._add_menu.get_contents_minimum_size()))

func _on_menu_pressed() -> void:
    self._menu.popup_on_parent(Rect2(self._menu_button.global_position + Vector2(0.0, self._menu_button.size.y), self._menu.get_contents_minimum_size()))

# add license entry based on engine entry
func _on_engine_add_id_pressed(id: int) -> void:
    var component: Component = Licenses.get_engine_component(self._add_engine_menu.get_item_metadata(id))
    if component == null:
        return
    component.readonly = false
    self.add_component.emit(component)

# add component entry based on plugin cfg
func _on_plugin_add_id_pressed(id: int) -> void:
    var cfg: Dictionary = self._get_plugin_config(self._add_plugin_menu.get_item_metadata(id))
    var component: Component = Component.new()
    component.name = cfg["plugin"]["name"]
    component.description = cfg["plugin"].get("description", "")
    component.copyright.append(cfg["plugin"].get("author", ""))
    component.version = cfg["plugin"].get("version", "")
    if cfg["plugin"].has("license"):
        var license: Component.License = Component.License.new()
        license.name = cfg["plugin"]["license"]
        component.licenses.append(license)
    component.paths.append(self._add_plugin_menu.get_item_metadata(id).get_base_dir())
    self.add_component.emit(component)

func _on_menu_id_pressed(id: int) -> void:
    match id:
        0:
            self._menu.toggle_item_checked(0)
            self.show_engine_components.emit(self._menu.is_item_checked(0))

func _on_add_id_pressed(id: int) -> void:
    match id:
        0:
            var component: Component = Component.new()
            self.add_component.emit(component)
