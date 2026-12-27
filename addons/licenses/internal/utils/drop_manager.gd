extends RefCounted

const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")

## Extracts normalized project paths from Godot's filesystem drag data.
## When allow_directories is false, existing directories and directory-like paths are ignored.
static func get_dropped_paths(data: Variant, allow_directories: bool = true) -> PackedStringArray:
    var result: PackedStringArray = []
    if typeof(data) != TYPE_DICTIONARY:
        return result
    var dict: Dictionary = data
    var type_value: Variant = dict.get("type")
    if type_value != null:
        if typeof(type_value) != TYPE_STRING and typeof(type_value) != TYPE_STRING_NAME:
            return result
        var type_name: String = str(type_value)
        if type_name != "files" && type_name != "files_and_dirs":
            return result
    var raw_files: Variant = dict.get("files")
    var files: Array = []
    if typeof(raw_files) == TYPE_PACKED_STRING_ARRAY:
        files.assign(raw_files)
    elif typeof(raw_files) == TYPE_ARRAY:
        files = raw_files
    else:
        return result
    for raw_path: Variant in files:
        if typeof(raw_path) != TYPE_STRING:
            continue
        var resolved: String = normalize_dropped_path(raw_path, allow_directories)
        if resolved != "":
            result.append(resolved)
    return result

static func normalize_dropped_path(path: String, allow_directories: bool = true) -> String:
    if path == "":
        return ""
    var local_path: String = path
    if !local_path.begins_with("res://") && !local_path.begins_with("uid://") && local_path.is_absolute_path():
        local_path = ProjectSettings.localize_path(local_path)
    var resolved: String = PathUtils.resolve_res_path(local_path)
    if resolved == "":
        return ""
    if !allow_directories:
        var looks_like_dir: bool = path.ends_with("/") || path.ends_with("\\")
        if looks_like_dir || DirAccess.dir_exists_absolute(resolved):
            return ""
    return resolved
