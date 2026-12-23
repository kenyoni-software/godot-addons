@tool
extends "res://addons/licenses/internal/component_view/line_edit_item.gd"

signal path_changed(new_text: String)

@export var _open_dir_button: Button

var _open_path_dialog: EditorFileDialog

func set_readonly(new_readonly: bool) -> void:
    super.set_readonly(new_readonly)
    if self._open_dir_button != null:
        self._open_dir_button.disabled = new_readonly

func _exit_tree() -> void:
    if self._open_path_dialog != null && is_instance_valid(self._open_path_dialog):
        self._open_path_dialog.queue_free()

func _ready() -> void:
    super._ready()
    self._open_dir_button.icon = self.get_theme_icon(&"FolderBrowse", &"EditorIcons")
    self._open_dir_button.tooltip_text = "Select resource path"

    self._open_dir_button.pressed.connect(self._on_open_dir_pressed)
    self._edit.text_changed.connect(self.path_changed.emit)
    if Engine.is_editor_hint():
        self._open_path_dialog = EditorFileDialog.new()
        if self._open_path_dialog != null:
            self._open_path_dialog.access = EditorFileDialog.ACCESS_RESOURCES
            self._open_path_dialog.deleting_enabled = false
            self._open_path_dialog.display_mode = EditorFileDialog.DisplayMode.DISPLAY_LIST
            self._open_path_dialog.file_mode = EditorFileDialog.FileMode.FILE_MODE_OPEN_ANY
            self._open_path_dialog.folder_creation_enabled = false
            self._open_path_dialog.dialog_hide_on_ok = true
            self.add_child(self._open_path_dialog)
            self._open_path_dialog.file_selected.connect(self._on_open_path_dialog_path_selected)
            self._open_path_dialog.dir_selected.connect(self._on_open_path_dialog_path_selected)

func _on_open_dir_pressed() -> void:
    if self.readonly || self._open_path_dialog == null:
        return
    EditorInterface.popup_dialog_centered_ratio(self._open_path_dialog, 0.4)

func _on_open_path_dialog_path_selected(path_: String) -> void:
    self._edit.set_block_signals(true)
    self.text = path_
    self._edit.set_block_signals(false)
    self.text_changed.emit(path_)
    self.path_changed.emit(path_)
