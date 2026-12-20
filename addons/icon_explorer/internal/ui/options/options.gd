@tool
extends PanelContainer

const Plugin := preload("res://addons/icon_explorer/plugin.gd")
const IconDatabase := preload("res://addons/icon_explorer/internal/scripts/database.gd")
const Collection := preload("res://addons/icon_explorer/internal/scripts/collection.gd")
const CollectionManagement := preload("res://addons/icon_explorer/internal/ui/options/collection_management.gd")

@export var _load_on_startup: CheckBox
@export var _reload_current_project: Label
@export var _collection_management: CollectionManagement
@export var _options_panel: PanelContainer
@export var _options_label: Label
@export var _collections_panel: PanelContainer
@export var _collections_label: Label

func set_db(db: IconDatabase) -> void:
    self._collection_management.db = db

func _ready() -> void:
    if Engine.is_editor_hint():
        self._options_label.add_theme_font_override(&"font", self.get_theme_font(&"title", &"EditorFonts"))
        self._collections_label.add_theme_font_override(&"font", self.get_theme_font(&"title", &"EditorFonts"))
        self.add_theme_stylebox_override(&"panel", self.get_theme_stylebox(&"Background", &"EditorStyles"))
        self._collections_panel.add_theme_stylebox_override(&"panel", self.get_theme_stylebox(&"PanelForeground", &"EditorStyles"))
        self._options_panel.add_theme_stylebox_override(&"panel", self.get_theme_stylebox(&"PanelForeground", &"EditorStyles"))
        self._reload_current_project.add_theme_color_override(&"font_color", self.get_theme_color(&"warning_color", &"Editor"))

    self._load_on_startup.toggled.connect(self._on_startup_changed)

    if Engine.is_editor_hint():
        EditorInterface.get_editor_settings().settings_changed.connect(func() -> void:
            if EditorInterface.get_editor_settings().check_changed_settings_in_group("plugins/icon_explorer"):
                self.update()
        )
    self.update()

func update() -> void:
    self._load_on_startup.set_pressed_no_signal(EditorInterface.get_editor_settings().get_setting(Plugin.CFG_KEY_LOAD_ON_STARTUP) as bool)

func _on_startup_changed(toggled: bool) -> void:
    EditorInterface.get_editor_settings().set_setting(Plugin.CFG_KEY_LOAD_ON_STARTUP, toggled)
