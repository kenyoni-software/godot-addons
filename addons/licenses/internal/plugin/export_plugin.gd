extends EditorExportPlugin

const Licenses := preload("res://addons/licenses/licenses.gd")
const Component := preload("res://addons/licenses/component.gd")
const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")

func _get_name() -> String:
    return "kenyoni_licenses_exporter"

func _export_begin(_features: PackedStringArray, _is_debug: bool, _path: String, _flags: int) -> void:
    var catalog_path: String = PathUtils.resolve_res_path(Licenses.get_license_data_filepath())
    if catalog_path == "" || !FileAccess.file_exists(catalog_path):
        return
    var res: Licenses.LoadResult = Licenses.load(catalog_path)
    if res.err_msg != "":
        push_error("Failed to export license catalog: " + res.err_msg)
        return
    var files: PackedStringArray = collect_license_files(res.components, PackedStringArray([catalog_path]))
    self._add_file(catalog_path)
    for license_file: String in files:
        self._add_file(license_file)

static func is_project_contained(path: String) -> bool:
    return PathUtils.is_res_path(path)

static func collect_license_files(components: Array[Component], exclude_paths: PackedStringArray = PackedStringArray()) -> PackedStringArray:
    var files: PackedStringArray = []
    var seen: Dictionary = {}
    for excluded: String in exclude_paths:
        var resolved_excluded: String = PathUtils.resolve_res_path(excluded)
        if resolved_excluded != "":
            seen[resolved_excluded] = true
    for component: Component in components:
        for license: Component.License in component.licenses:
            if license.file == "":
                continue
            var resolved: String = PathUtils.resolve_res_path(license.file)
            if resolved == "":
                continue
            if seen.has(resolved):
                continue
            seen[resolved] = true
            if !FileAccess.file_exists(resolved):
                push_error("Failed to export license file '%s' of component '%s': file does not exist" % [resolved, component.name])
                continue
            var file: FileAccess = FileAccess.open(resolved, FileAccess.READ)
            if file == null:
                push_error("Failed to export license file '%s' of component '%s': could not open file (%s)" % [resolved, component.name, String.num_int64(FileAccess.get_open_error())])
                continue
            file = null
            files.append(resolved)
    return files

func _add_file(file_path: String) -> void:
    var resolved: String = PathUtils.resolve_res_path(file_path)
    if resolved == "":
        return
    var file: FileAccess = FileAccess.open(resolved, FileAccess.READ)
    if file == null:
        push_error("Could not open file (" + String.num_int64(FileAccess.get_open_error()) + "): " + resolved)
        return
    var content: PackedByteArray = file.get_buffer(file.get_length())
    file = null
    self.add_file(resolved, content, false)
