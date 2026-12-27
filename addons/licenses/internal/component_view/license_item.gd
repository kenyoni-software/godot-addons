@tool
extends VBoxContainer

const Component := preload("res://addons/licenses/component.gd")
const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")
const Warn := preload("res://addons/licenses/internal/utils/warn.gd")
const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")

signal remove()
signal changed()

@export var readonly: bool = false:
    set = set_readonly

@export var _name_edit: LineEdit
@export var _identifier_edit: LineEdit
@export var _web_edit: LineEdit
@export var _file_edit: LineEdit
@export var _browse_button: Button
@export var _text_edit: TextEdit
@export var _show_in_file_system_button: Button
@export var _remove_button: Button
@export var _warn_icon: Warn
@export var _open_website_button: Button

var license: Component.License:
    set = set_license

var _updating: bool = false

func set_license(new_license: Component.License) -> void:
    license = new_license
    if self._name_edit != null:
        self._refresh()

func set_readonly(new_readonly: bool) -> void:
    readonly = new_readonly
    if self._name_edit != null:
        self._name_edit.editable = !new_readonly
    if self._identifier_edit != null:
        self._identifier_edit.editable = !new_readonly
    if self._web_edit != null:
        self._web_edit.editable = !new_readonly
    if self._file_edit != null:
        self._file_edit.editable = !new_readonly
    self._update_text_edit_editable()
    if self._browse_button != null:
        self._browse_button.visible = !new_readonly
    if self._remove_button != null:
        self._remove_button.visible = !new_readonly

func _ready() -> void:
    self._remove_button.icon = self.get_theme_icon(&"Remove", &"EditorIcons")
    self._browse_button.icon = self.get_theme_icon(&"FolderBrowse", &"EditorIcons")
    self._show_in_file_system_button.icon = self.get_theme_icon(&"ShowInFileSystem", &"EditorIcons")
    self._open_website_button.icon = self.get_theme_icon(&"ExternalLink", &"EditorIcons")
    self._open_website_button.pressed.connect(self._on_open_website_pressed)

    self._name_edit.text_changed.connect(self._on_name_changed)
    self._identifier_edit.text_changed.connect(self._on_identifier_changed)
    self._web_edit.text_changed.connect(self._on_web_changed)
    self._file_edit.text_changed.connect(self._on_file_changed)
    self._text_edit.text_changed.connect(self._on_text_changed)
    self._browse_button.pressed.connect(self._on_browse_pressed)
    self._show_in_file_system_button.pressed.connect(self._on_show_in_file_system_pressed)
    self._remove_button.pressed.connect(self.remove.emit)
    if self._file_edit.has_signal(&"files_dropped"):
        self._file_edit.connect(&"files_dropped", self._on_files_dropped)

    self._refresh()
    self.readonly = self.readonly

func _refresh() -> void:
    self._updating = true
    if self.license != null:
        self._name_edit.text = self.license.name
        self._identifier_edit.text = self.license.identifier
        self._web_edit.text = self.license.web
        self._file_edit.text = ResourceUID.ensure_path(self.license.file).simplify_path()
    else:
        self._name_edit.text = ""
        self._identifier_edit.text = ""
        self._web_edit.text = ""
        self._file_edit.text = ""
    self._refresh_text_edit()
    self._updating = false
    self._update_show_in_file_system_button()
    self._update_website_button()
    self._update_warnings()

func _refresh_text_edit() -> void:
    if self._text_edit == null:
        return
    var was_updating: bool = self._updating
    self._updating = true
    if self.license == null:
        self._text_edit.text = ""
    elif self.license.file != "":
        self._text_edit.text = self.license.get_license_text()
    else:
        self._text_edit.text = self.license.text
    self._updating = was_updating
    self._update_text_edit_editable()

func _update_website_button() -> void:
    if self._web_edit.text != "" && Component._is_allowed_website_url(self._web_edit.text):
        self._open_website_button.visible = true
    else:
        self._open_website_button.visible = false

func _update_text_edit_editable() -> void:
    if self._text_edit == null:
        return
    var has_file: bool = self.license != null && self.license.file != ""
    self._text_edit.editable = !self.readonly && !has_file

func _update_show_in_file_system_button() -> void:
    if self._show_in_file_system_button == null:
        return
    var path: String = ""
    if self.license != null:
        path = self.license.file
    var resolved_path: String = PathUtils.resolve_res_path(path)
    self._show_in_file_system_button.visible = resolved_path != "" && FileAccess.file_exists(resolved_path)

func _update_warnings() -> void:
    if self._warn_icon == null:
        return
    if self.license == null:
        self._warn_icon.clear_warning()
        return
    var warnings: PackedStringArray = self.license.get_warnings()
    var state: int = LicensesInterface.get_license_warning_state(self.license)
    if warnings.is_empty() || state == Warn.State.NONE:
        self._warn_icon.clear_warning()
    else:
        var warning: Warn.Warning = Warn.Warning.new(state, "\n".join(warnings))
        self._warn_icon.set_warning(warning)

func _notify_changed() -> void:
    if self._updating || self.license == null || self.readonly:
        return
    self._update_warnings()
    self.changed.emit()

func _on_name_changed(new_text: String) -> void:
    if self._updating || self.license == null || self.readonly:
        return
    self.license.name = new_text
    self._notify_changed()

func _on_identifier_changed(new_text: String) -> void:
    if self._updating || self.license == null || self.readonly:
        return
    self.license.identifier = new_text
    self._notify_changed()

func _on_web_changed(new_text: String) -> void:
    if self._updating || self.license == null || self.readonly:
        return
    self.license.web = new_text
    self._update_website_button()
    self._notify_changed()

func _on_files_dropped(paths: PackedStringArray) -> void:
    if self.license == null || self.readonly || paths.is_empty():
        return
    self._on_file_changed(paths[0])

func _on_file_changed(new_text: String) -> void:
    if self._updating || self.license == null || self.readonly:
        return
    self.license.file = new_text
    if new_text != "":
        self.license.text = ""
    self._refresh_text_edit()
    self._update_website_button()
    self._notify_changed()

func _on_text_changed() -> void:
    if self._updating || self.license == null || self.readonly || self.license.file != "":
        return
    self.license.text = self._text_edit.text
    self._notify_changed()

func _on_browse_pressed() -> void:
    if self.license == null || self.readonly || !Engine.is_editor_hint():
        return
    var dialog: EditorFileDialog = EditorFileDialog.new()
    dialog.dialog_hide_on_ok = true
    dialog.access = EditorFileDialog.ACCESS_RESOURCES
    dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
    dialog.confirmed.connect(dialog.queue_free)
    dialog.canceled.connect(dialog.queue_free)
    dialog.close_requested.connect(dialog.queue_free)
    dialog.file_selected.connect(self._on_file_selected)
    dialog.file_selected.connect(func(_path: String): dialog.queue_free())
    var current_file: String = ResourceUID.ensure_path(self.license.file).simplify_path()
    if current_file != "":
        dialog.current_path = current_file
    EditorInterface.popup_dialog_centered_ratio(dialog, 0.4)

func _on_file_selected(path: String) -> void:
    if self.license == null || self.readonly:
        return
    var resolved_path: String = ResourceUID.ensure_path(path).simplify_path()
    self.license.file = resolved_path
    self.license.text = ""
    var was_updating: bool = self._updating
    self._updating = true
    self._file_edit.text = resolved_path
    self._updating = was_updating
    self._refresh_text_edit()
    self._update_show_in_file_system_button()
    self._update_warnings()
    self.changed.emit()

func _on_show_in_file_system_pressed() -> void:
    if self.license == null:
        return
    PathUtils.show_in_file_system(self.license.file)

func _on_open_website_pressed() -> void:
    if self._web_edit.text == "":
        return
    var url: String = self._web_edit.text.strip_edges()
    OS.shell_open(url)
