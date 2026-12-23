extends HBoxContainer

enum MenuOptions {
    LOAD_LICENSE_CATALOG,
    USE_AS_PROJECT_CATALOG
}

@export var _menu_button: MenuButton
@export var _path_label: Label
@export var _is_project_label: Label

@export var path: String:
    set = set_path
@export var is_project: bool:
    set = set_is_project

func set_path(new_path: String) -> void:
    path = new_path
    if self._path_label != null:
        self._path_label.text = new_path

func set_is_project(new_is_project: bool) -> void:
    is_project = new_is_project
    if self._is_project_label != null:
        var menu: PopupMenu = self._menu_button.get_popup()
        if new_is_project:
            self._is_project_label.text = "Project Catalog"
            self._is_project_label.tooltip_text = "This file is set as the project catalog and will be included in the project when exported."
            menu.set_item_disabled(menu.get_item_index(MenuOptions.USE_AS_PROJECT_CATALOG), true)
        else:
            self._is_project_label.text = ""
            self._is_project_label.tooltip_text = ""
            menu.set_item_disabled(menu.get_item_index(MenuOptions.USE_AS_PROJECT_CATALOG), false)

func _ready() -> void:
    self._menu_button.icon = self.get_theme_icon(&"GuiTabMenuHl", &"EditorIcons")
    var menu: PopupMenu = self._menu_button.get_popup()
    menu.add_icon_item(self.get_theme_icon(&"FolderBrowse", &"EditorIcons"), "Load another License catalog", MenuOptions.LOAD_LICENSE_CATALOG)
    menu.add_item("Use as the project catalog", MenuOptions.USE_AS_PROJECT_CATALOG)

    self.path = self.path
    self.is_project = self.is_project
