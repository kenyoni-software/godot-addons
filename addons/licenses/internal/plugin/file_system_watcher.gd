extends RefCounted

const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")
const Component := preload("res://addons/licenses/component.gd")
const Licenses := preload("res://addons/licenses/licenses.gd")
const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")

var _fs_dock = null

func _init(fs_dock = null) -> void:
    _fs_dock = fs_dock
    if _fs_dock == null:
        _fs_dock = EditorInterface.get_file_system_dock()
    if _fs_dock == null:
        return
    if !_fs_dock.files_moved.is_connected(_on_file_moved):
        _fs_dock.files_moved.connect(_on_file_moved)
    if !_fs_dock.folder_moved.is_connected(_on_folder_moved):
        _fs_dock.folder_moved.connect(_on_folder_moved)

func shutdown() -> void:
    if _fs_dock == null:
        return
    if _fs_dock.files_moved.is_connected(_on_file_moved):
        _fs_dock.files_moved.disconnect(_on_file_moved)
    if _fs_dock.folder_moved.is_connected(_on_folder_moved):
        _fs_dock.folder_moved.disconnect(_on_folder_moved)
    _fs_dock = null

func _on_file_moved(old_file: String, new_file: String) -> void:
    if _fs_dock == null:
        return
    var old_path: String = PathUtils.resolve_res_path(old_file)
    var new_path: String = PathUtils.resolve_res_path(new_file)
    if old_path == "" || new_path == "" || old_path == new_path:
        return

    var cfg_file: String = PathUtils.resolve_res_path(Licenses.get_license_data_filepath())
    if cfg_file != "" && PathUtils.equals(cfg_file, old_path):
        var save_err: Error = LicensesInterface.set_cfg_path(new_path)
        if save_err != OK:
            push_error("Licenses: failed to save project settings: " + error_string(save_err))

    var changed: bool = false
    for comp: Component in LicensesInterface.components():
        for idx: int in range(comp.paths.size()):
            if PathUtils.equals(comp.paths[idx], old_path):
                comp.paths[idx] = new_path
                changed = true
        for license: Component.License in comp.licenses:
            if PathUtils.equals(license.file, old_path):
                license.file = new_path
                changed = true
    if changed:
        LicensesInterface.emit_components_changed()

func _on_folder_moved(old_folder: String, new_folder: String) -> void:
    if _fs_dock == null:
        return
    var old_path: String = PathUtils.resolve_res_path(old_folder)
    var new_path: String = PathUtils.resolve_res_path(new_folder)
    if old_path == "" || new_path == "" || old_path == new_path:
        return

    # check cfg file
    var cfg_file: String = PathUtils.resolve_res_path(Licenses.get_license_data_filepath())
    if cfg_file != "" && PathUtils.is_subdirectory(cfg_file, old_path):
        var cfg_relative: String = PathUtils.relative_to(cfg_file, old_path)
        var save_err: Error = LicensesInterface.set_cfg_path(new_path.path_join(cfg_relative).simplify_path())
        if save_err != OK:
            push_error("Licenses: failed to save project settings: " + error_string(save_err))

    var changed: bool = false
    for comp: Component in LicensesInterface.components():
        for idx: int in range(comp.paths.size()):
            var path: String = comp.paths[idx]
            if PathUtils.equals(path, old_path):
                comp.paths[idx] = new_path
                changed = true
            elif PathUtils.is_subdirectory(path, old_path):
                var relative: String = PathUtils.relative_to(path, old_path)
                comp.paths[idx] = new_path.path_join(relative).simplify_path()
                changed = true
        for license: Component.License in comp.licenses:
            var license_path: String = license.file
            if PathUtils.equals(license_path, old_path):
                license.file = new_path
                changed = true
            elif PathUtils.is_subdirectory(license_path, old_path):
                var license_relative: String = PathUtils.relative_to(license_path, old_path)
                license.file = new_path.path_join(license_relative).simplify_path()
                changed = true
    if changed:
        LicensesInterface.emit_components_changed()
