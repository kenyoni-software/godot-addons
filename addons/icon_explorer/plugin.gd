@tool
extends EditorPlugin

const MainEditorDock := preload("res://addons/icon_explorer/internal/ui/editor_dock.gd")
const MainEditorDockScene := preload("res://addons/icon_explorer/internal/ui/editor_dock.tscn")
const IconDatabase := preload("res://addons/icon_explorer/internal/scripts/database.gd")

const CFG_KEY_LOAD_ON_STARTUP: String = "addons/icon_explorer/load_on_startup"
const CFG_KEY_PREVIEW_SIZE_EXP: String = "addons/icon_explorer/preview_size_exp"
## @deprecated: Use `CFG_KEY_LOAD_ON_STARTUP` instead.
const LEGACY_CFG_KEY_LOAD_ON_STARTUP: String = "plugins/icon_explorer/load_on_startup"
## @deprecated: Use `CFG_KEY_PREVIEW_SIZE_EXP` instead.
const LEGACY_CFG_KEY_PREVIEW_SIZE_EXP: String = "plugins/icon_explorer/preview_size_exp"

var _editor_dock: MainEditorDock = null

var _db: IconDatabase

func _get_plugin_name() -> String:
    return "Icon Explorer"

func _get_plugin_icon() -> Texture2D:
    return preload("res://addons/icon_explorer/icon.svg")

func _enter_tree() -> void:
    set_editor_setting(CFG_KEY_LOAD_ON_STARTUP, false, TYPE_BOOL, PROPERTY_HINT_NONE)
    # this could be actually window layout state, but this would be complicated to save back and forth
    set_editor_setting(CFG_KEY_PREVIEW_SIZE_EXP, 6, TYPE_INT, PROPERTY_HINT_RANGE, "4,8,1")

    # TODO: remove compatibility upgrade path later
    var settings: EditorSettings = EditorInterface.get_editor_settings()
    # Godot 4.8 moved to EditorDocks which can be floated.
    if settings.has_setting("plugins/icon_explorer/show_main_screen"):
        settings.set_setting("plugins/icon_explorer/show_main_screen", null)
    # Rename plugin settings to addon settings.
    if settings.has_setting(LEGACY_CFG_KEY_PREVIEW_SIZE_EXP):
        settings.set_setting(CFG_KEY_PREVIEW_SIZE_EXP, settings.get_setting(LEGACY_CFG_KEY_PREVIEW_SIZE_EXP))
        settings.set_setting(LEGACY_CFG_KEY_PREVIEW_SIZE_EXP, null)
    if settings.has_setting(LEGACY_CFG_KEY_LOAD_ON_STARTUP):
        settings.set_setting(CFG_KEY_LOAD_ON_STARTUP, settings.get_setting(LEGACY_CFG_KEY_LOAD_ON_STARTUP))
        settings.set_setting(LEGACY_CFG_KEY_LOAD_ON_STARTUP, null)
    # move settings to EditorSettings
    if ProjectSettings.has_setting(LEGACY_CFG_KEY_PREVIEW_SIZE_EXP):
        settings.set_setting(CFG_KEY_PREVIEW_SIZE_EXP, ProjectSettings.get_setting(LEGACY_CFG_KEY_PREVIEW_SIZE_EXP, 6))
        ProjectSettings.set_setting(LEGACY_CFG_KEY_PREVIEW_SIZE_EXP, null)
    if ProjectSettings.has_setting(LEGACY_CFG_KEY_LOAD_ON_STARTUP):
        settings.set_setting(CFG_KEY_LOAD_ON_STARTUP, ProjectSettings.get_setting(LEGACY_CFG_KEY_LOAD_ON_STARTUP, false))
        ProjectSettings.set_setting(LEGACY_CFG_KEY_LOAD_ON_STARTUP, null)
    if ProjectSettings.has_setting("plugins/icon_explorer/show_main_screen"):
        ProjectSettings.set_setting("plugins/icon_explorer/show_main_screen", null)

    self._db = IconDatabase.new(self.get_tree())
    self._db.collection_installed.connect(self._on_collection_changed.bind(true))
    self._db.collection_removed.connect(self._on_collection_changed.bind(false))

    self._editor_dock = MainEditorDockScene.instantiate()
    self._editor_dock.title = self._get_plugin_name()
    self._editor_dock.dock_icon = self._get_plugin_icon()
    self._editor_dock.set_icon_db(self._db)
    self.add_dock(self._editor_dock)

    if settings.get_setting(CFG_KEY_LOAD_ON_STARTUP):
        self._db.load()

func _exit_tree() -> void:
    if self._editor_dock != null:
        self.remove_dock(self._editor_dock)
        self._editor_dock.free()

func _on_collection_changed(id: int, status: Error, is_installation: bool):
    var msg: String = "[Icon Explorer] '" + self._db.get_collection(id).name + "' "
    if is_installation:
        if status == Error.OK:
            msg += "successfully installed."
        else:
            msg += "installation failed."
    else:
        if status == Error.OK:
            msg += "successfully removed."
        else:
            msg += "removing failed."
    print(msg)

static func set_editor_setting(key: String, initial_value: Variant, type: Variant.Type, type_hint: PropertyHint, hint_string: String = "") -> void:
    var settings: EditorSettings = EditorInterface.get_editor_settings()
    if !settings.has_setting(key):
        settings.set_setting(key, initial_value)
    settings.set_initial_value(key, initial_value, false)
    settings.add_property_info({
        "name": key,
        "type": type,
        "hint": type_hint,
        "hint_string": hint_string,
    })
