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
    # The addon is distributed as "License Manager"; the dock keeps the shorter "Licenses" title.
    return "Licenses"

func _get_plugin_icon() -> Texture2D:
    return preload("res://addons/licenses/icon.svg")

func _enter_tree() -> void:
    var settings_changed: bool = false
    # TODO: remove compatibility upgrade path later
    settings_changed = _migrate_project_setting(Licenses.LEGACY_CFG_KEY_DATA_FILE, Licenses.CFG_KEY_DATA_FILE) || settings_changed
    settings_changed = _migrate_project_setting(Licenses.LEGACY_CFG_KEY_INDENTATION, Licenses.CFG_KEY_INDENTATION) || settings_changed

    settings_changed = set_project_setting(Licenses.CFG_KEY_DATA_FILE, "res://licenses.json", TYPE_STRING, PROPERTY_HINT_FILE) || settings_changed
    ProjectSettings.set_as_basic(Licenses.CFG_KEY_DATA_FILE, true)
    settings_changed = set_project_setting(Licenses.CFG_KEY_INDENTATION, 1, TYPE_INT, PROPERTY_HINT_ENUM, "None,Spaces,Tabs") || settings_changed
    if settings_changed:
        var save_err: Error = ProjectSettings.save()
        if save_err != OK:
            push_error("Licenses: failed to save project settings: " + error_string(save_err))

    var interface: LicensesInterface = LicensesInterface.create_interface()
    if interface == null:
        push_error("Licenses: failed to create LicensesInterface")
        EditorInterface.set_plugin_enabled("licenses", false)
        return
    interface.load_licenses(get_resolved_catalog_path())
    self._file_watcher = FileSystemWatcher.new(interface)

    self._export_plugin = ExportPlugin.new()
    self.add_export_plugin(self._export_plugin)

    self._editor_dock = LicensesDockScene.instantiate()
    self._editor_dock.title = self._get_plugin_name()
    self._editor_dock.dock_icon = self._get_plugin_icon()
    if interface != null:
        interface.set_editor_dock(self._editor_dock)
    self.add_dock(self._editor_dock)

    self._context_menu_filesystem = ContextMenuFilesystem.new()
    self.add_context_menu_plugin(EditorContextMenuPlugin.CONTEXT_SLOT_FILESYSTEM, self._context_menu_filesystem)
    if interface != null:
        EditorInterface.get_command_palette().add_command("Show License Manager", "docks/kenyoni/licenses/open", interface.show_dock)

static func get_resolved_catalog_path() -> String:
    return ResourceUID.ensure_path(Licenses.get_license_data_filepath()).simplify_path()

func _exit_tree() -> void:
    if self._editor_dock != null:
        self._editor_dock.flush_pending_save()
    EditorInterface.get_command_palette().remove_command("docks/kenyoni/licenses/open")
    if self._context_menu_filesystem != null:
        self.remove_context_menu_plugin(self._context_menu_filesystem)
        self._context_menu_filesystem = null
    if self._export_plugin != null:
        self.remove_export_plugin(self._export_plugin)
        self._export_plugin = null
    if self._file_watcher != null:
        self._file_watcher.shutdown()
        self._file_watcher = null
    if self._editor_dock != null:
        self.remove_dock(self._editor_dock)
        self._editor_dock.free()
        self._editor_dock = null
    LicensesInterface.remove_interface()

static func _migrate_project_setting(old_key: String, new_key: String) -> bool:
    if !ProjectSettings.has_setting(old_key):
        return false
    var changed: bool = false
    if !ProjectSettings.has_setting(new_key):
        ProjectSettings.set_setting(new_key, ProjectSettings.get_setting(old_key))
        changed = true
    ProjectSettings.set_setting(old_key, null)
    changed = true

    return changed

static func set_project_setting(key: String, initial_value: Variant, type: Variant.Type, type_hint: PropertyHint, hint_string: String = "") -> bool:
    var changed: bool = false
    if !ProjectSettings.has_setting(key):
        ProjectSettings.set_setting(key, initial_value)
        changed = true
    ProjectSettings.set_initial_value(key, initial_value)
    var props: Dictionary = {
        "name": key,
        "type": type,
        "hint": type_hint,
    }
    if hint_string != "":
        props["hint_string"] = hint_string
    ProjectSettings.add_property_info(props)

    return changed
