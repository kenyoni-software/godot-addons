@tool
extends HBoxContainer

const Licenses := preload("res://addons/licenses/licenses.gd")
const Warn := preload("res://addons/licenses/internal/utils/warn.gd")

signal load_catalog_requested(path: String)
signal use_as_project_catalog_requested()
signal reload_catalog_requested()
signal indentation_changed()

enum MenuOptions {
    LOAD_LICENSE_CATALOG,
    USE_AS_PROJECT_CATALOG,
    RELOAD_CATALOG
}

enum Indentation {
    NONE,
    SPACES,
    TABS
}

@export var _menu_button: MenuButton
@export var _warn_icon: Warn
@export var _path_label: Label

@export var path: String:
    set = set_path
@export var is_project: bool:
    set = set_is_project

var _error: String = ""
var _indentation_menu: PopupMenu

func set_path(new_path: String) -> void:
    path = ResourceUID.ensure_path(new_path).simplify_path()
    if self._path_label != null:
        self._path_label.text = path
        self._update_tooltip()

func set_is_project(new_is_project: bool) -> void:
    is_project = new_is_project
    if self._menu_button != null:
        var menu: PopupMenu = self._menu_button.get_popup()
        var idx: int = menu.get_item_index(MenuOptions.USE_AS_PROJECT_CATALOG)
        if new_is_project:
            menu.set_item_text(idx, "Set as project catalog")
            menu.set_item_tooltip(idx, "This file is set as the project catalog and will be included in the project when exported.")
            menu.set_item_disabled(idx, true)
            menu.set_item_checked(idx, true)
        else:
            menu.set_item_text(idx, "Use as the project catalog")
            menu.set_item_tooltip(idx, "Set this file as the project catalog. It will be included in the project when exported.")
            menu.set_item_disabled(idx, false)
            menu.set_item_checked(idx, false)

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
    menu.add_check_item("Use as the project catalog", MenuOptions.USE_AS_PROJECT_CATALOG)
    menu.add_icon_item(self.get_theme_icon(&"Reload", &"EditorIcons"), "Reload catalog", MenuOptions.RELOAD_CATALOG)
    menu.add_separator()

    self._indentation_menu = PopupMenu.new()
    self._indentation_menu.name = "indentation"
    self._indentation_menu.add_radio_check_item("None", Indentation.NONE)
    self._indentation_menu.add_radio_check_item("Spaces", Indentation.SPACES)
    self._indentation_menu.add_radio_check_item("Tabs", Indentation.TABS)
    self._indentation_menu.id_pressed.connect(self._on_indentation_pressed)
    menu.add_child(self._indentation_menu)
    menu.add_submenu_item("Indentation", self._indentation_menu.name)

    menu.id_pressed.connect(self._on_menu_id_pressed)
    menu.about_to_popup.connect(self._update_indentation_menu)

    self.path = self.path
    self.is_project = self.is_project
    self.set_error(self._error)
    self._update_indentation_menu()

func _on_menu_id_pressed(id: int) -> void:
    match id:
        MenuOptions.LOAD_LICENSE_CATALOG:
            self._open_load_dialog()
        MenuOptions.USE_AS_PROJECT_CATALOG:
            if !self.is_project:
                self.use_as_project_catalog_requested.emit()
        MenuOptions.RELOAD_CATALOG:
            self.reload_catalog_requested.emit()

func _update_indentation_menu() -> void:
    var current: int = ProjectSettings.get_setting(Licenses.CFG_KEY_INDENTATION, Indentation.SPACES)
    for idx: int in range(self._indentation_menu.item_count):
        self._indentation_menu.set_item_checked(idx, self._indentation_menu.get_item_id(idx) == current)

func _on_indentation_pressed(id: int) -> void:
    ProjectSettings.set_setting(Licenses.CFG_KEY_INDENTATION, id)
    var save_err: Error = ProjectSettings.save()
    if save_err != OK:
        push_error("Licenses: failed to save project settings: " + error_string(save_err))
    self.indentation_changed.emit()

func _open_load_dialog() -> void:
    if !Engine.is_editor_hint():
        return
    var dialog: EditorFileDialog = EditorFileDialog.new()
    dialog.access = EditorFileDialog.ACCESS_RESOURCES
    dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
    dialog.filters = ["*.json ; JSON files"]
    dialog.canceled.connect(dialog.queue_free)
    dialog.confirmed.connect(dialog.queue_free)
    dialog.close_requested.connect(dialog.queue_free)
    dialog.file_selected.connect(self._on_file_selected)
    dialog.file_selected.connect(func(_path: String) -> void: dialog.queue_free())
    var resolved_path: String = ResourceUID.ensure_path(self.path).simplify_path()
    if resolved_path != "":
        dialog.current_path = resolved_path
    EditorInterface.popup_dialog_centered_ratio(dialog, 0.4)

func _on_file_selected(new_path: String) -> void:
    self.load_catalog_requested.emit(ResourceUID.ensure_path(new_path).simplify_path())
