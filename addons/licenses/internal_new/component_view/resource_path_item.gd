@tool
extends "res://addons/licenses/internal_new/component_view/line_edit_item.gd"

@export var _open_dir_button: Button

var _open_path_dialog: EditorFileDialog

func set_readonly(new_readonly: bool) -> void:
    super.set_readonly(new_readonly)
    self._open_dir_button.disabled = new_readonly

func _exit_tree() -> void:
    self._open_path_dialog.queue_free()

func _ready() -> void:
    super._ready()
    self._open_path_dialog = EditorFileDialog.new()
    self._open_path_dialog.access = EditorFileDialog.ACCESS_RESOURCES
    self._open_path_dialog.deleting_enabled = false
    self._open_path_dialog.display_mode = EditorFileDialog.DisplayMode.DISPLAY_LIST
    self._open_path_dialog.file_mode = EditorFileDialog.FileMode.FILE_MODE_OPEN_ANY
    self._open_path_dialog.folder_creation_enabled = false
    self._open_path_dialog.set_unparent_when_invisible(true)
    self._open_path_dialog.dialog_hide_on_ok = true

    self._open_dir_button.icon = self.get_theme_icon(&"FolderBrowse", &"EditorIcons")

    self._open_dir_button.pressed.connect(self._on_open_dir_pressed)
    self._open_path_dialog.file_selected.connect(self._on_open_path_dialog_path_selected)
    self._open_path_dialog.dir_selected.connect(self._on_open_path_dialog_path_selected)

func _on_open_dir_pressed() -> void:
    EditorInterface.popup_dialog_centered_ratio(self._open_path_dialog, 0.4)

func _on_open_path_dialog_path_selected(path_: String) -> void:
    self._edit.text = path_
    self.text_changed.emit(path_)
