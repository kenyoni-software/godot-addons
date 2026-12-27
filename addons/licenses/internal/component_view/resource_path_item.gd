@tool
extends "res://addons/licenses/internal/component_view/line_edit_item.gd"

const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")
const DropManager := preload("res://addons/licenses/internal/utils/drop_manager.gd")

signal path_changed(new_text: String)

@export var _open_dir_button: Button
@export var _show_in_file_system_button: Button

func set_text(new_text: String) -> void:
    super.set_text(new_text)
    self._update_show_in_file_system_button()

func set_readonly(new_readonly: bool) -> void:
    super.set_readonly(new_readonly)
    if self._open_dir_button != null:
        self._open_dir_button.visible = !new_readonly

func _ready() -> void:
    super._ready()
    self._open_dir_button.icon = self.get_theme_icon(&"FolderBrowse", &"EditorIcons")
    self._show_in_file_system_button.icon = self.get_theme_icon(&"ShowInFileSystem", &"EditorIcons")

    self._open_dir_button.pressed.connect(self._on_open_dir_pressed)
    self._show_in_file_system_button.pressed.connect(self._on_show_in_file_system_pressed)
    self._edit.text_changed.connect(self._on_edit_text_changed)
    if self._edit.has_signal(&"files_dropped"):
        self._edit.connect(&"files_dropped", self._on_files_dropped)

func _update_show_in_file_system_button() -> void:
    if self._show_in_file_system_button == null || self._edit == null:
        return
    var resolved_path: String = PathUtils.resolve_res_path(self._edit.text)
    self._show_in_file_system_button.visible = resolved_path != "" && (FileAccess.file_exists(resolved_path) || DirAccess.dir_exists_absolute(resolved_path))

func _on_edit_text_changed(new_text: String) -> void:
    self._update_show_in_file_system_button()
    self.path_changed.emit(new_text)

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
    if self.readonly:
        return false
    return !DropManager.get_dropped_paths(data).is_empty()

func _drop_data(_at_position: Vector2, data: Variant) -> void:
    if self.readonly:
        return
    var dropped_paths: PackedStringArray = DropManager.get_dropped_paths(data)
    if dropped_paths.is_empty():
        return
    self._on_files_dropped(dropped_paths)

func _on_files_dropped(paths: PackedStringArray) -> void:
    if self.readonly || paths.is_empty():
        return
    var resolved_path: String = paths[0]
    self.text = resolved_path
    self._update_show_in_file_system_button()
    self.path_changed.emit(resolved_path)

func _on_open_dir_pressed() -> void:
    if self.readonly || !Engine.is_editor_hint():
        return
    var dialog: EditorFileDialog = EditorFileDialog.new()
    dialog.access = EditorFileDialog.ACCESS_RESOURCES
    dialog.deleting_enabled = false
    dialog.display_mode = EditorFileDialog.DisplayMode.DISPLAY_LIST
    dialog.file_mode = EditorFileDialog.FileMode.FILE_MODE_OPEN_ANY
    dialog.folder_creation_enabled = false
    dialog.dialog_hide_on_ok = true
    dialog.file_selected.connect(self._on_open_path_dialog_path_selected)
    dialog.file_selected.connect(func(_path: String) -> void: dialog.queue_free())
    dialog.dir_selected.connect(self._on_open_path_dialog_path_selected)
    dialog.dir_selected.connect(func(_path: String) -> void: dialog.queue_free())
    dialog.canceled.connect(dialog.queue_free)
    dialog.confirmed.connect(dialog.queue_free)
    dialog.close_requested.connect(dialog.queue_free)
    EditorInterface.popup_dialog_centered_ratio(dialog, 0.4)

func _on_open_path_dialog_path_selected(path_: String) -> void:
    var resolved_path: String = ResourceUID.ensure_path(path_).simplify_path()
    self.text = resolved_path
    self.path_changed.emit(resolved_path)

func _on_show_in_file_system_pressed() -> void:
    PathUtils.show_in_file_system(self._edit.text)
