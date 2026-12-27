extends RefCounted

## Resolves UIDs and normalizes the path. Returns an empty string when the
## path is not a contained `res://` path.
static func resolve_res_path(path: String) -> String:
    var resolved_path: String = ResourceUID.ensure_path(path).simplify_path()
    if !resolved_path.begins_with("res://"):
        return ""
    if resolved_path.split("/", false).has(".."):
        return ""
    return resolved_path

## Returns whether `resolved_path` is `resolved_parent` or inside it.
## Both paths must already be resolved with `resolve_res_path()`.
static func _is_same_or_subdirectory_resolved(resolved_path: String, resolved_parent: String) -> bool:
    if resolved_path == resolved_parent:
        return true
    if resolved_parent == "res://":
        return true
    return resolved_path.begins_with(resolved_parent + "/")

static func is_res_path(path: String) -> bool:
    return resolve_res_path(path) != ""

static func equals(lhs: String, rhs: String) -> bool:
    var resolved_lhs: String = resolve_res_path(lhs)
    if resolved_lhs == "":
        return false
    return resolved_lhs == resolve_res_path(rhs)

static func is_subdirectory(path: String, parent_dir: String) -> bool:
    var resolved_path: String = resolve_res_path(path)
    var resolved_parent: String = resolve_res_path(parent_dir)
    if resolved_path == "" || resolved_parent == "":
        return false
    return _is_same_or_subdirectory_resolved(resolved_path, resolved_parent)

static func overlaps(lhs: String, rhs: String) -> bool:
    var resolved_lhs: String = resolve_res_path(lhs)
    var resolved_rhs: String = resolve_res_path(rhs)
    if resolved_lhs == "" || resolved_rhs == "":
        return false
    return _is_same_or_subdirectory_resolved(resolved_lhs, resolved_rhs) \
        || _is_same_or_subdirectory_resolved(resolved_rhs, resolved_lhs)

static func relative_to(path: String, base_dir: String) -> String:
    var resolved_path: String = resolve_res_path(path)
    var resolved_base: String = resolve_res_path(base_dir)
    if resolved_path == "" || resolved_base == "":
        return ""
    if !_is_same_or_subdirectory_resolved(resolved_path, resolved_base):
        return ""
    if resolved_path == resolved_base:
        return ""
    if resolved_base == "res://":
        return resolved_path.trim_prefix("res://")
    return resolved_path.trim_prefix(resolved_base + "/")

## Selects and reveals the given project path in the editor's FileSystemDock.
static func show_in_file_system(path: String) -> void:
    if !Engine.is_editor_hint():
        return
    var resolved_path: String = resolve_res_path(path)
    if resolved_path == "":
        return
    var file_system_dock: FileSystemDock = EditorInterface.get_file_system_dock()
    if file_system_dock == null:
        return
    file_system_dock.navigate_to_path(resolved_path)
