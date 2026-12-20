@tool
extends EditorPlugin

const Licenses := preload("res://addons/licenses/licenses.gd")
const ExportPlugin := preload("res://addons/licenses/internal/plugin/export_plugin.gd")
const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")
const ContextMenuFilesystem := preload("res://addons/licenses/internal/plugin/context_menu_filesystem.gd")
const FileSystemWatcher := preload("res://addons/licenses/internal/plugin/file_system_watcher.gd")
const LicensesDock := preload("res://addons/licenses/internal/editor_dock.gd")
const LicensesDockScene := preload("res://addons/licenses/internal/editor_dock.tscn")

var _export_plugin: ExportPlugin
var _context_menu_filesystem: ContextMenuFilesystem
var _file_watcher: FileSystemWatcher
var _editor_dock: LicensesDock = null

func _get_plugin_name() -> String:
    return "Licenses"

func _get_plugin_icon() -> Texture2D:
    return preload("res://addons/licenses/icon.svg")

func _enter_tree() -> void:
    # TODO: remove compatibility upgrade path later
    _migrate_project_setting(Licenses.LEGACY_CFG_KEY_DATA_FILE, Licenses.CFG_KEY_DATA_FILE)
    _migrate_project_setting(Licenses.LEGACY_CFG_KEY_INDENTATION, Licenses.CFG_KEY_INDENTATION)

    set_project_setting(Licenses.CFG_KEY_DATA_FILE, "res://licenses.json", TYPE_STRING, PROPERTY_HINT_FILE)
    ProjectSettings.set_as_basic(Licenses.CFG_KEY_DATA_FILE, true)
    set_project_setting(Licenses.CFG_KEY_INDENTATION, 1, TYPE_INT, PROPERTY_HINT_ENUM, "None,Spaces,Tabs")
    LicensesInterface.create_interface()
    LicensesInterface.get_interface().load_licenses(Licenses.get_license_data_filepath())
    self._file_watcher = FileSystemWatcher.new()

    self._export_plugin = ExportPlugin.new()
    self.add_export_plugin(self._export_plugin)

    self._editor_dock = LicensesDockScene.instantiate()
    self._editor_dock.title = self._get_plugin_name()
    self._editor_dock.dock_icon = self._get_plugin_icon()
    LicensesInterface.get_interface().set_editor_dock(self._editor_dock)
    self.add_dock(self._editor_dock)

    self._context_menu_filesystem = ContextMenuFilesystem.new()
    self.add_context_menu_plugin(EditorContextMenuPlugin.CONTEXT_SLOT_FILESYSTEM, self._context_menu_filesystem)
    EditorInterface.get_command_palette().add_command("Open Licenses", "docks/kenyoni/licenses/open", LicensesInterface.get_interface().show_dock)

func _exit_tree() -> void:
    EditorInterface.get_command_palette().remove_command("docks/kenyoni/licenses/open")
    self.remove_context_menu_plugin(self._context_menu_filesystem)
    self.remove_export_plugin(self._export_plugin)
    self._file_watcher = null
    if self._editor_dock != null:
        self.remove_dock(self._editor_dock)
        self._editor_dock.free()
        self._editor_dock = null
    LicensesInterface.remove_interface()

static func _migrate_project_setting(old_key: String, new_key: String) -> void:
    if !ProjectSettings.has_setting(old_key):
        return
    if !ProjectSettings.has_setting(new_key):
        ProjectSettings.set_setting(new_key, ProjectSettings.get_setting(old_key))
    ProjectSettings.set_setting(old_key, null)

static func set_project_setting(key: String, initial_value: Variant, type: Variant.Type, type_hint: PropertyHint, hint_string: String = "") -> void:
    if !ProjectSettings.has_setting(key):
        ProjectSettings.set_setting(key, initial_value)
    ProjectSettings.set_initial_value(key, initial_value)
    var props: Dictionary = {
        "name": key,
        "type": type,
        "hint": type_hint,
    }
    if hint_string != "":
        props["hint_string"] = hint_string
    ProjectSettings.add_property_info(props)
