extends RefCounted

const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")

## used to mark readonly components, like auto generated components
## not serialized
var readonly: bool = false

class License:
    extends RefCounted

    var name: String
    var identifier: String
    ## Use either license_text or license_file
    var text: String
    ## Will be loaded at runtime if license_text is not filled.
    var file: String
    ## Web present of the license
    var web: String

    func _get_property_list() -> Array[Dictionary]:
        return [
            {
                "name": "text",
                "type": TYPE_STRING,
                "hint": PROPERTY_HINT_MULTILINE_TEXT,
            },
            {
                "name": "file",
                "type": TYPE_STRING,
                "hint": PROPERTY_HINT_FILE,
            }
        ]

    ## Either returns the license text or loads the text from a project file or a message that the text could not be loaded.
    func get_license_text() -> String:
        if self.text != "":
            return self.text
        if self.file == "":
            return "License text not available."

        var resolved_file: String = PathUtils.resolve_res_path(self.file)
        if resolved_file == "":
            return "License text not available."
        var file: FileAccess = FileAccess.open(resolved_file, FileAccess.READ)
        if file == null:
            return "License text not available. (Could not load file '%s')" % self.file
        var text: String = file.get_as_text()
        file = null
        return text

    func get_warnings() -> PackedStringArray:
        var res: PackedStringArray = []
        if self.name == "":
            res.append("name is empty")
        if self.identifier == "":
            res.append("identifier is empty")
        if self.file != "":
            var resolved_file: String = PathUtils.resolve_res_path(self.file)
            if resolved_file != "" && !FileAccess.file_exists(resolved_file):
                res.append("file '%s' does not exist" % self.file)
        if self.text == "" && self.file == "":
            res.append("has no text or file")
        return res

    func serialize() -> Dictionary:
        return {
            "name": self.name,
            "identifier": self.identifier,
            "text": self.text,
            "file": self.file,
            "web": self.web,
        }

    func deserialize(data: Dictionary):
        self.name = _get_string(data, "name")
        self.identifier = _get_string(data, "identifier")
        self.text = _get_string(data, "text")
        self.file = _get_string(data, "file")
        self.web = _get_string(data, "web")
        return self

    func duplicate():
        var dup: License = new()
        dup.name = self.name
        dup.identifier = self.identifier
        dup.text = self.text
        dup.file = self.file
        dup.web = self.web

        return dup

    static func _get_string(data: Dictionary, key: String) -> String:
        var value: Variant = data.get(key, "")
        if typeof(value) == TYPE_STRING:
            return value
        return ""

## Identifier
var id: String
## Use to structure the licenses to top categories. E.g. Textures, Fonts, ...
var category: String

## Name of the software or component
var name: String
## Version of the software or component
var version: String
## Name of the copyrights
var copyright: PackedStringArray = []
## Contact to developer
var contact: String
## Additional description.
var description: String
## Web url to project page
var web: String
## Array of String, affected files or directories
var paths: PackedStringArray = []
var licenses: Array[License] = []

func _get_property_list() -> Array[Dictionary]:
    return [
        {
            "name": "paths",
            "type": TYPE_PACKED_STRING_ARRAY,
            "hint": PROPERTY_HINT_FILE,
            "hint_text": "*",
        },
        {
            "name": "description",
            "type": TYPE_STRING,
            "hint": PROPERTY_HINT_MULTILINE_TEXT,
        },
        {
            "name": "licenses",
            "type": TYPE_ARRAY,
            "constructor": func() -> License: return License.new(),
        },
    ]

func get_warnings() -> PackedStringArray:
    var res: PackedStringArray = []
    var identifier_warning: String = _get_identifier_warning(self.id)
    if identifier_warning != "":
        res.append(identifier_warning)
    var name_warning: String = _get_name_warning(self.name)
    if name_warning != "":
        res.append(name_warning)
    var website_warning: String = _get_website_warning(self.web)
    if website_warning != "":
        res.append(website_warning)
    if self.licenses.is_empty():
        res.append("no license")
    for idx: int in range(self.licenses.size()):
        var license: License = self.licenses[idx]
        for license_warning: String in license.get_warnings():
            res.append("license [%d] %s" % [idx, license_warning])
    if self.copyright.is_empty():
        res.append("no copyright")
    for idx: int in range(self.copyright.size()):
        var copyright_warning: String = _get_copyright_warning(self.copyright[idx])
        if copyright_warning != "":
            res.append("copyright [%d] is empty" % idx)
    for idx: int in range(self.paths.size()):
        var path: String = self.paths[idx]
        var path_warning: String = _get_path_warning(path)
        if path_warning == "":
            continue
        if path == "":
            res.append("paths [%d] is empty" % idx)
        else:
            res.append("paths [%d] '%s' does not exist" % [idx, path])
    return res

func serialize() -> Dictionary:
    var licenses: Array[Dictionary] = []
    for license: License in self.licenses:
        licenses.append(license.serialize())
    return {
        "id": self.id,
        "category": self.category,
        "name": self.name,
        "version": self.version,
        "copyright": self.copyright,
        "contact": self.contact,
        "description": self.description,
        "web": self.web,
        "paths": self.paths,
        "licenses": licenses,
    }

func deserialize(data: Dictionary):
    self.id = _get_string(data, "id")
    self.category = _get_string(data, "category")
    self.name = _get_string(data, "name")
    self.version = _get_string(data, "version")
    self.copyright = _get_string_array(data, "copyright")
    self.contact = _get_string(data, "contact")
    self.description = _get_string(data, "description")
    self.web = _get_string(data, "web")
    self.paths = _get_string_array(data, "paths")
    self.licenses.clear()
    var raw_licenses: Variant = data.get("licenses", [])
    if typeof(raw_licenses) == TYPE_ARRAY:
        var license_array: Array = raw_licenses
        for raw_license: Variant in license_array:
            if typeof(raw_license) == TYPE_DICTIONARY:
                var license_data: Dictionary = raw_license
                self.licenses.append(License.new().deserialize(license_data))
    return self

func duplicate():
    var dup = new()
    dup.id = self.id
    dup.category = self.category
    dup.name = self.name
    dup.version = self.version
    dup.copyright = self.copyright.duplicate()
    dup.contact = self.contact
    dup.description = self.description
    dup.web = self.web
    dup.paths = self.paths.duplicate()
    for license: License in self.licenses:
        dup.licenses.append(license.duplicate())

    return dup

static func _get_identifier_warning(component_id: String) -> String:
    if component_id == "":
        return "no identifier"
    return ""

static func _get_name_warning(component_name: String) -> String:
    if component_name == "":
        return "no name"
    return ""

static func _get_website_warning(website: String) -> String:
    if website != "" && !_is_allowed_website_url(website):
        return "website URL must start with http://, https:// or mailto:"
    return ""

static func _is_allowed_website_url(url: String) -> bool:
    var trimmed: String = url.strip_edges().to_lower()
    return trimmed.begins_with("http://") || trimmed.begins_with("https://") || trimmed.begins_with("mailto:")

static func _get_copyright_warning(copyright_text: String) -> String:
    if copyright_text == "":
        return "copyright is empty"
    return ""

static func _get_path_warning(path: String) -> String:
    if path == "":
        return "path is empty"
    var resolved_path: String = PathUtils.resolve_res_path(path)
    if resolved_path == "":
        return ""
    if FileAccess.file_exists(resolved_path) || DirAccess.dir_exists_absolute(resolved_path):
        return ""
    return "path does not exist"

static func _get_string(data: Dictionary, key: String) -> String:
    var value: Variant = data.get(key, "")
    if typeof(value) == TYPE_STRING:
        return value
    return ""

static func _get_string_array(data: Dictionary, key: String) -> PackedStringArray:
    var result: PackedStringArray = []
    var value: Variant = data.get(key, [])
    if typeof(value) == TYPE_PACKED_STRING_ARRAY:
        var packed: PackedStringArray = value
        return packed.duplicate()
    if typeof(value) != TYPE_ARRAY:
        return result
    var values: Array = value
    for item: Variant in values:
        if typeof(item) == TYPE_STRING:
            var text: String = item
            result.append(text)
    return result
