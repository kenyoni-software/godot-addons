extends RefCounted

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

    ## Either returns the license text or loads the text from file or a message that the text could not be loaded.
    func get_license_text() -> String:
        if self.text != "":
            return self.text
        if self.file == "":
            return "License text not available."

        var file: FileAccess = FileAccess.open(self.file, FileAccess.READ)
        if file == null:
            return "License text not available. (Could not load file '%s')" % self.file
        var text: String = file.get_as_text()
        file = null
        return text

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
    if self.name == "":
        res.append("no name")
    if self.licenses.is_empty():
        res.append("no license")
    for idx: int in range(self.licenses.size()):
        var license: License = self.licenses[idx]
        if license.name == "":
            res.append("license [%d] name is empty" % idx)
        if license.file != "" && !FileAccess.file_exists(license.file):
            res.append("license [%d] file '%s' does not exist" % [idx, license.file])
        if license.text == "" && license.file == "":
            res.append("license [%d] has no text or file" % idx)
    if self.copyright.is_empty():
        res.append("no copyright")
    for idx: int in range(self.copyright.size()):
        if self.copyright[idx] == "":
            res.append("copyright [%d] is empty" % idx)
    for idx: int in range(self.paths.size()):
        var path: String = self.paths[idx]
        if path == "":
            res.append("paths [%d] is empty" % idx)
            continue
        if FileAccess.file_exists(path) || DirAccess.dir_exists_absolute(path):
            continue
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
