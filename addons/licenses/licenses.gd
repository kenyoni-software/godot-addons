extends RefCounted

const Component := preload("res://addons/licenses/component.gd")
const CommonLicenses := preload("res://addons/licenses/internal/common_licenses.gd")

## @deprecated: Use `CFG_KEY_DATA_FILE` instead.
const DATA_FILE: String = CFG_KEY_DATA_FILE
const CFG_KEY_DATA_FILE: String = "addons/licenses/data_file"
const CFG_KEY_INDENTATION: String = "addons/licenses/indentation"
## @deprecated: Use `CFG_KEY_DATA_FILE` instead.
const LEGACY_CFG_KEY_DATA_FILE: String = "plugins/licenses/data_file"
## @deprecated: Use `CFG_KEY_INDENTATION` instead.
const LEGACY_CFG_KEY_INDENTATION: String = "plugins/licenses/indentation"

static func compare_components_ascending(lhs: Component, rhs: Component) -> bool:
    var lhs_cat_lower: String = lhs.category.to_lower()
    var rhs_cat_lower: String = rhs.category.to_lower()
    return lhs_cat_lower < rhs_cat_lower || (lhs_cat_lower == rhs_cat_lower && lhs.name.to_lower() < rhs.name.to_lower())

static func get_engine_component(name: String) -> Component:
    var license_info: Dictionary = Engine.get_license_info()
    for info: Dictionary in Engine.get_copyright_info():
        if info["name"] == name:
            return _create_engine_component(info, license_info)
    return null

static func get_engine_components() -> Array[Component]:
    var engine_components: Array[Component] = []
    var license_info: Dictionary = Engine.get_license_info()

    for info: Dictionary in Engine.get_copyright_info():
        engine_components.append(_create_engine_component(info, license_info))

    engine_components.sort_custom(compare_components_ascending)
    return engine_components

## @deprecated: Use `get_engine_components()` instead.
static func get_required_engine_components() -> Array[Component]:
    return get_engine_components()

static func save(components: Array[Component], file_path: String, indent: String = "") -> Error:
    var raw: Array[Dictionary] = []
    for component: Component in components:
        raw.append(component.serialize())
    var json: String = JSON.stringify({"components": raw}, indent)
    var file: FileAccess = FileAccess.open(file_path, FileAccess.WRITE)
    if file == null:
        return FileAccess.get_open_error()
    if !file.store_line(json):
        return file.get_error()
    file = null
    return OK

class LoadResult:
    extends RefCounted

    var components: Array[Component]
    var err_msg: String = ""

    func _init(components: Array[Component], err_msg: String = "") -> void:
        self.components = components
        self.err_msg = err_msg

static func load(file_path: String) -> LoadResult:
    if !FileAccess.file_exists(file_path):
        return LoadResult.new([])

    var file: FileAccess = FileAccess.open(file_path, FileAccess.READ)
    if file == null:
        return LoadResult.new([], "could not open file (%s): '%s'" % [String.num_int64(FileAccess.get_open_error()), file_path])
    var parser: JSON = JSON.new()
    var res: int = parser.parse(file.get_as_text())
    file = null
    if res != OK:
        return LoadResult.new([], "'%s' could not parse: '%s'" % [file_path, parser.get_error_message()])
    if typeof(parser.data) != TYPE_DICTIONARY:
        return LoadResult.new([], "'%s' root must be a JSON object" % file_path)
    var data: Dictionary = parser.data
    if !data.has("components"):
        return LoadResult.new([], "'%s' does not have a 'components' field" % file_path)
    if typeof(data["components"]) != TYPE_ARRAY:
        return LoadResult.new([], "'%s' field 'components' must be an array" % file_path)

    var components: Array[Component] = []
    var raw_components: Array = data["components"]
    for idx: int in range(raw_components.size()):
        var raw_component: Variant = raw_components[idx]
        if typeof(raw_component) != TYPE_DICTIONARY:
            return LoadResult.new([], "'%s' component [%d] must be an object" % [file_path, idx])
        var component_data: Dictionary = raw_component
        components.append(Component.new().deserialize(component_data))
    return LoadResult.new(components)

static func set_license_data_filepath(path: String) -> Error:
    ProjectSettings.set_setting(CFG_KEY_DATA_FILE, path)
    return ProjectSettings.save()

static func get_license_data_filepath() -> String:
    # does not work due to https://github.com/godotengine/godot/issues/56598
    if ProjectSettings.has_setting(CFG_KEY_DATA_FILE):
        return ProjectSettings.get_setting(CFG_KEY_DATA_FILE)
    return "res://licenses.json"

static func _create_engine_component(info: Dictionary, license_info: Dictionary) -> Component:
    var component: Component = Component.new()
    component.readonly = true
    component.id = info["name"].to_snake_case()
    component.category = "Engine Components"
    component.name = info["name"]

    var license_keys: Array = license_info.keys()
    var seen_licenses: Dictionary = {}
    var parts: Array = info["parts"]
    for part: Dictionary in parts:
        var copyrights: Array = part["copyright"]
        for copyright_text: String in copyrights:
            if copyright_text != "" && !component.copyright.has(copyright_text):
                component.copyright.append(copyright_text)

        var license_str: String = part["license"]
        for license_key: String in license_keys:
            if seen_licenses.has(license_key) || !_contains_license_key(license_str, license_key):
                continue
            seen_licenses[license_key] = true
            var license: Component.License = _create_engine_license(license_key, license_info)
            component.licenses.append(license)

    if component.name == "Godot Engine":
        component.version = Engine.get_version_info().string
        component.web = "https://godotengine.org/"
        var godot_license: Component.License = null
        for existing: Component.License in component.licenses:
            if existing.identifier == "MIT":
                godot_license = existing
                break
        if godot_license == null:
            godot_license = Component.License.new()
            godot_license.name = "MIT License"
            godot_license.identifier = "MIT"
            component.licenses.append(godot_license)
        godot_license.text = Engine.get_license_text()
        godot_license.web = "https://godotengine.org/license"

    return component

static func _create_engine_license(license_key: String, license_info: Dictionary) -> Component.License:
    var license_identifier: String = "MIT" if license_key == "Expat" else license_key
    var common_license: Dictionary = CommonLicenses.find_by_identifier(license_identifier)
    var license: Component.License = Component.License.new()
    license.name = str(common_license.get("name", license_key))
    license.identifier = str(common_license.get("identifier", license_identifier))
    license.text = license_info[license_key]
    return license

static func _contains_license_key(expression: String, key: String) -> bool:
    var expression_lower: String = expression.to_lower()
    var key_lower: String = key.to_lower()
    var search_from: int = 0
    while true:
        var idx: int = expression_lower.find(key_lower, search_from)
        if idx == -1:
            return false
        var before_ok: bool = idx == 0 || !_is_license_id_character(expression_lower[idx - 1])
        var end_idx: int = idx + key_lower.length()
        var after_ok: bool = end_idx >= expression_lower.length() || !_is_license_id_character(expression_lower[end_idx])
        if before_ok && after_ok:
            return true
        search_from = idx + 1
    return false

static func _is_license_id_character(character: String) -> bool:
    var code: int = character.unicode_at(0)
    if (code >= 48 && code <= 57) || (code >= 65 && code <= 90) || (code >= 97 && code <= 122):
        return true
    return character == "." || character == "-" || character == "+"
