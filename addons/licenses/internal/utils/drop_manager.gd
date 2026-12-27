extends RefCounted

const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")

## Extracts normalized project paths from Godot's filesystem drag data.
## When allow_directories is false, existing directories and directory-like paths are ignored.
static func get_dropped_paths(data: Variant, allow_directories: bool = true) -> PackedStringArray:
    var result: PackedStringArray = []
    if typeof(data) != TYPE_DICTIONARY:
        return result
    var dict: Dictionary = data
    if dict.has("type"):
        var type_value: Variant = dict["type"]
        if typeof(type_value) != TYPE_STRING and typeof(type_value) != TYPE_STRING_NAME:
            return result
        var type_name: String = str(type_value)
        if type_name != "files" && type_name != "files_and_dirs":
            return result
    var raw_files: Variant = dict.get("files", null)
    if raw_files == null:
        return result
    if typeof(raw_files) == TYPE_PACKED_STRING_ARRAY:
        for raw_path: String in raw_files:
            var resolved: String = normalize_dropped_path(raw_path, allow_directories)
            if resolved != "":
                result.append(resolved)
    elif typeof(raw_files) == TYPE_ARRAY:
        var files_array: Array = raw_files
        for raw_path: Variant in files_array:
            if typeof(raw_path) == TYPE_STRING:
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
