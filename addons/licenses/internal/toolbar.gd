#@tool
extends HBoxContainer

const Warn := preload("res://addons/licenses/internal/utils/warn.gd")

signal load_catalog_requested(path: String)
signal use_as_project_catalog_requested()
signal reload_catalog_requested()

enum MenuOptions {
    LOAD_LICENSE_CATALOG,
    USE_AS_PROJECT_CATALOG,
    RELOAD_CATALOG
}

@export var _menu_button: MenuButton
@export var _warn_icon: Warn
@export var _path_label: Label
@export var _is_project_label: Label

@export var path: String:
    set = set_path
@export var is_project: bool:
    set = set_is_project

var _error: String = ""
var _load_dialog: EditorFileDialog = null

func set_path(new_path: String) -> void:
    path = ResourceUID.ensure_path(new_path).simplify_path()
    if self._path_label != null:
        self._path_label.text = path
        self._update_tooltip()

func set_is_project(new_is_project: bool) -> void:
    is_project = new_is_project
    if self._is_project_label != null:
        var menu: PopupMenu = self._menu_button.get_popup()
        var idx: int = menu.get_item_index(MenuOptions.USE_AS_PROJECT_CATALOG)
        if new_is_project:
            self._is_project_label.text = "Project Catalog"
            self._is_project_label.tooltip_text = "This file is set as the project catalog and will be included in the project when exported."
            if idx != -1:
                menu.set_item_disabled(idx, true)
        else:
            self._is_project_label.text = ""
            self._is_project_label.tooltip_text = ""
            if idx != -1:
                menu.set_item_disabled(idx, false)

func set_error(new_error: String) -> void:
    _error = new_error
    if self._warn_icon != null:
        if new_error == "":
            self._warn_icon.clear_warning()
        else:
            var warning: Warn.Warning = Warn.Warning.new(Warn.State.ERROR, new_error)
            self._warn_icon.set_warning(warning)
    self._update_tooltip()

func _update_tooltip() -> void:
    if self._path_label == null:
        return
    if self._error != "":
        self._path_label.tooltip_text = self._error
    else:
        self._path_label.tooltip_text = self.path

func _ready() -> void:
    self._menu_button.icon = self.get_theme_icon(&"GuiTabMenuHl", &"EditorIcons")
    var menu: PopupMenu = self._menu_button.get_popup()
    menu.add_icon_item(self.get_theme_icon(&"FolderBrowse", &"EditorIcons"), "Load another license catalog", MenuOptions.LOAD_LICENSE_CATALOG)
    menu.add_item("Use as the project catalog", MenuOptions.USE_AS_PROJECT_CATALOG)
    menu.add_item("Reload catalog", MenuOptions.RELOAD_CATALOG)
    menu.id_pressed.connect(self._on_menu_id_pressed)

    self.path = self.path
    self.is_project = self.is_project
    self.set_error(self._error)

func _exit_tree() -> void:
    if self._load_dialog != null && is_instance_valid(self._load_dialog):
        if self._load_dialog.file_selected.is_connected(self._on_file_selected):
            self._load_dialog.file_selected.disconnect(self._on_file_selected)
        if self._load_dialog.canceled.is_connected(self._on_dialog_canceled):
            self._load_dialog.canceled.disconnect(self._on_dialog_canceled)
        if self._load_dialog.close_requested.is_connected(self._on_dialog_close_requested):
            self._load_dialog.close_requested.disconnect(self._on_dialog_close_requested)
        self._load_dialog.queue_free()
        self._load_dialog = null

func _on_menu_id_pressed(id: int) -> void:
    match id:
        MenuOptions.LOAD_LICENSE_CATALOG:
            self._open_load_dialog()
        MenuOptions.USE_AS_PROJECT_CATALOG:
            if !self.is_project:
                self.use_as_project_catalog_requested.emit()
        MenuOptions.RELOAD_CATALOG:
            self.reload_catalog_requested.emit()

func _ensure_load_dialog() -> EditorFileDialog:
    if self._load_dialog != null && is_instance_valid(self._load_dialog):
        return self._load_dialog
    self._load_dialog = EditorFileDialog.new()
    if self._load_dialog == null:
        return null
    self.add_child(self._load_dialog)
    self._load_dialog.access = EditorFileDialog.ACCESS_RESOURCES
    self._load_dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
    self._load_dialog.filters = ["*.json ; JSON files"]
    self._load_dialog.close_requested.connect(self._on_dialog_close_requested)
    self._load_dialog.canceled.connect(self._on_dialog_canceled)
    self._load_dialog.file_selected.connect(self._on_file_selected)
    return self._load_dialog

func _open_load_dialog() -> void:
    if !Engine.is_editor_hint():
        return
    var dialog: EditorFileDialog = self._ensure_load_dialog()
    if dialog == null:
        return
    var resolved_path: String = ResourceUID.ensure_path(self.path).simplify_path()
    if resolved_path != "":
        dialog.current_path = resolved_path
    dialog.popup_centered_ratio(0.4)

func _on_dialog_canceled() -> void:
    if self._load_dialog != null && is_instance_valid(self._load_dialog):
        self._load_dialog.hide()

func _on_dialog_close_requested() -> void:
    if self._load_dialog != null && is_instance_valid(self._load_dialog):
        self._load_dialog.hide()

func _on_file_selected(new_path: String) -> void:
    if self._load_dialog != null && is_instance_valid(self._load_dialog):
        self._load_dialog.hide()
    self.load_catalog_requested.emit(ResourceUID.ensure_path(new_path).simplify_path())
