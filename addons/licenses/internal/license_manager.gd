@tool
extends MarginContainer

const Licenses := preload("res://addons/licenses/licenses.gd")
const Component := preload("res://addons/licenses/component.gd")
const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")
const ComponentView := preload("res://addons/licenses/internal/component_view/component_view.gd")
const Sidebar := preload("res://addons/licenses/internal/sidebar/sidebar.gd")
const Toolbar := preload("res://addons/licenses/internal/toolbar.gd")

enum IndentationType {
    NONE,
    SPACES,
    TABS
}

@export var _component_view: ComponentView
@export var _sidebar: Sidebar
@export var _select_component_note: CenterContainer
@export var _toolbar: Toolbar

var _current_file: String = ""
var _project_path: String = ""
var _selected_component: Component = null
var _current_indentation: String = ""
var _loading: bool = false
var _emit_scheduled: bool = false
var _skip_component_refresh: bool = false
var _dirty: bool = false
var _last_error: String = ""

func _ready() -> void:
    var interface: Node = LicensesInterface.get_interface()
    self._current_file = ResourceUID.ensure_path(Licenses.get_license_data_filepath()).simplify_path()
    self._project_path = self._current_file
    self._toolbar.path = self._display_path(self._current_file)
    self._toolbar.is_project = self._current_file == self._project_path
    self._last_error = LicensesInterface.get_last_load_error()
    self._toolbar.set_error(self._last_error)
    self._toolbar.load_catalog_requested.connect(self._on_load_catalog_requested)
    self._toolbar.use_as_project_catalog_requested.connect(self._on_use_as_project_catalog_requested)
    self._toolbar.reload_catalog_requested.connect(self._on_reload_catalog_requested)

    self._sidebar.component_selected.connect(self._on_component_selected)
    self._sidebar.component_added.connect(self._on_component_added)
    self._sidebar.component_removed.connect(self._on_component_removed)

    self._component_view.component_edited.connect(self._on_component_edited)
    self._component_view.duplicate_requested.connect(self._on_component_duplicate_requested)

    interface.cfg_path_changed.connect(self._on_cfg_path_changed)
    interface.components_changed.connect(self._on_components_changed)

    self._current_indentation = _get_license_indentation()
    ProjectSettings.settings_changed.connect(self._on_project_settings_changed)

    self._sync_selection()
    self._sidebar.reload(self._selected_component)
    self._update_selection_note()

func _exit_tree() -> void:
    if ProjectSettings.settings_changed.is_connected(self._on_project_settings_changed):
        ProjectSettings.settings_changed.disconnect(self._on_project_settings_changed)
    if self._dirty && !self._loading && self._current_file != "":
        self.flush_pending_save()

func reload() -> void:
    self._load_catalog(self._current_file)

func show_component(comp: Component) -> void:
    if comp == null:
        return
    self._selected_component = comp
    self._sidebar.select_component(comp)
    self._sync_selection()

func flush_pending_save() -> bool:
    return self._flush_save()

func _flush_save() -> bool:
    if self._loading:
        return false
    if !self._dirty:
        return true
    if self._current_file == "":
        return true
    var err: Error = Licenses.save(LicensesInterface.components(), self._current_file, self._current_indentation)
    if err != OK:
        self._dirty = true
        self._set_error("Failed to save license catalog '%s': %s (%s)" % [self._current_file, error_string(err), str(err)])
        return false
    self._dirty = false
    self._set_error("")
    return true

func _load_catalog(path: String) -> void:
    var resolved_path: String = ResourceUID.ensure_path(path).simplify_path()
    # Reloading the current file intentionally reads from disk without writing pending edits first.
    if resolved_path != self._current_file && !self.flush_pending_save():
        return
    self._loading = true
    var res: Licenses.LoadResult = LicensesInterface.load_licenses(resolved_path)
    self._loading = false
    if res.err_msg != "":
        self._set_error(res.err_msg)
        return
    self._current_file = resolved_path
    self._dirty = false
    self._set_error("")
    self._update_toolbar_location()
    if self._selected_component != null && !self._sidebar.has_component(self._selected_component):
        self._selected_component = null
    self._sync_selection()
    self._sidebar.reload(self._selected_component)

func _on_load_catalog_requested(path: String) -> void:
    self._load_catalog(path)

func _on_reload_catalog_requested() -> void:
    self._load_catalog(self._current_file)

func _on_use_as_project_catalog_requested() -> void:
    if self._current_file == "":
        return
    if !self.flush_pending_save():
        return
    LicensesInterface.set_cfg_path(self._current_file)
    var err: Error = ProjectSettings.save()
    if err != OK:
        self._set_error("Failed to save project settings: " + error_string(err))

func _on_cfg_path_changed(new_path: String) -> void:
    var resolved_path: String = ResourceUID.ensure_path(new_path).simplify_path()
    var old_project_path: String = self._project_path
    self._project_path = resolved_path
    if self._current_file == old_project_path:
        self._current_file = resolved_path
    self._update_toolbar_location()

func _on_component_selected(comp: Component) -> void:
    self._selected_component = comp
    self._sync_selection()

func _on_component_added(comp: Component) -> void:
    if comp == null:
        return
    if LicensesInterface.components().has(comp):
        LicensesInterface.sort_custom(Licenses.compare_components_ascending)
        self._selected_component = comp
        self._sync_selection()
        LicensesInterface.emit_components_changed()
        return
    LicensesInterface.add_component(comp)
    LicensesInterface.sort_custom(Licenses.compare_components_ascending)
    self._selected_component = comp
    self._sync_selection()
    LicensesInterface.emit_components_changed()

func _on_component_removed(comp: Component) -> void:
    if comp == null:
        return
    if !LicensesInterface.components().has(comp):
        return
    LicensesInterface.remove_component(comp)
    LicensesInterface.sort_custom(Licenses.compare_components_ascending)
    if comp == self._selected_component:
        self._selected_component = null
        self._sync_selection()
    LicensesInterface.emit_components_changed()

func _on_component_duplicate_requested(comp: Component) -> void:
    if comp == null:
        return
    var new_comp: Component = comp.duplicate()
    new_comp.readonly = false
    new_comp.name = new_comp.name + " Copy"
    self._on_component_added(new_comp)

func _on_component_edited(comp: Component) -> void:
    if comp == null:
        return
    LicensesInterface.sort_custom(Licenses.compare_components_ascending)
    self._dirty = true
    self._flush_save()
    self._schedule_components_changed()

func _schedule_components_changed() -> void:
    if self._emit_scheduled:
        return
    self._emit_scheduled = true
    self._emit_components_changed.call_deferred()

func _emit_components_changed() -> void:
    if !self._emit_scheduled:
        return
    self._emit_scheduled = false
    self._skip_component_refresh = true
    LicensesInterface.emit_components_changed()

func _on_components_changed() -> void:
    if self._loading:
        return
    if !self._skip_component_refresh:
        self._dirty = true
        self._flush_save()
    if self._selected_component != null && !self._sidebar.has_component(self._selected_component):
        self._selected_component = null
        self._sync_selection()
    self._sidebar.reload(self._selected_component)
    if self._skip_component_refresh:
        self._skip_component_refresh = false
        self._component_view.refresh_header()
    else:
        self._component_view.refresh()
    self._update_selection_note()

func _sync_selection() -> void:
    if self._sidebar != null:
        self._sidebar.set_selected_component(self._selected_component)
    self._component_view.set_component(self._selected_component)
    self._update_selection_note()

func _update_selection_note() -> void:
    var has_selection: bool = self._selected_component != null
    self._component_view.visible = has_selection
    self._select_component_note.visible = !has_selection

func _set_error(message: String) -> void:
    self._last_error = message
    if self._toolbar != null:
        self._toolbar.set_error(message)

func _update_toolbar_location() -> void:
    self._toolbar.path = self._display_path(self._current_file)
    self._toolbar.is_project = self._current_file == self._project_path

func _on_project_settings_changed() -> void:
    # TODO: remove check at some point in the future when Godot 4.6 is the minimum required version
    if ProjectSettings.has_method("check_changed_settings_in_group") && !ProjectSettings.call("check_changed_settings_in_group", Licenses.CFG_KEY_INDENTATION):
        return
    var cur_indentation: String = _get_license_indentation()
    if self._current_indentation == cur_indentation:
        return
    self._current_indentation = cur_indentation
    if self._current_file == "" || self._loading:
        return
    var err: Error = Licenses.save(LicensesInterface.components(), self._current_file, self._current_indentation)
    if err != OK:
        self._dirty = true
        self._set_error("Failed to save license catalog '%s': %s (%s)" % [self._current_file, error_string(err), str(err)])
        return
    self._dirty = false
    self._set_error("")

func _display_path(path: String) -> String:
    return ResourceUID.ensure_path(path).simplify_path()

static func _get_license_indentation() -> String:
    var indentation: IndentationType = IndentationType.NONE
    # does not work due to https://github.com/godotengine/godot/issues/56598
    if ProjectSettings.has_setting(Licenses.CFG_KEY_INDENTATION):
        indentation = ProjectSettings.get_setting(Licenses.CFG_KEY_INDENTATION)
    else:
        indentation = IndentationType.NONE
    match indentation:
        IndentationType.NONE:
            return ""
        IndentationType.SPACES:
            return "    "
        IndentationType.TABS:
            return "\t"
    return ""
