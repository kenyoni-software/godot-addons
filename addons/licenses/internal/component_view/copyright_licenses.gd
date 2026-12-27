@tool
extends VBoxContainer

const Component := preload("res://addons/licenses/component.gd")
const CommonLicenses := preload("res://addons/licenses/internal/common_licenses.gd")
const Warn := preload("res://addons/licenses/internal/utils/warn.gd")
const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")
const PathUtils := preload("res://addons/licenses/internal/path_utils.gd")
const LineEditItem := preload("res://addons/licenses/internal/component_view/line_edit_item.gd")
const LineEditItemScene: PackedScene = preload("res://addons/licenses/internal/component_view/line_edit_item.tscn")
const LicenseItem := preload("res://addons/licenses/internal/component_view/license_item.gd")
const LicenseItemScene: PackedScene = preload("res://addons/licenses/internal/component_view/license_item.tscn")

signal component_edited(component: Component)

@export var _add_copyright_button: Button
@export var _copyright_items: VBoxContainer
@export var _add_license_button: Button
@export var _license_items: VBoxContainer
@export var _license_suggestions: MenuButton
@export var _copyright_warn: Warn
@export var _license_warn: Warn

var _component: Component:
    set = set_component
var _updating: bool = false

func set_component(new_component: Component) -> void:
    _component = new_component

func _ready() -> void:
    self._add_copyright_button.icon = self.get_theme_icon(&"Add", &"EditorIcons")
    self._add_license_button.icon = self.get_theme_icon(&"Add", &"EditorIcons")
    self._license_suggestions.icon = self.get_theme_icon(&"GuiOptionArrow", &"EditorIcons")
    var license_suggestion_menu: PopupMenu = self._license_suggestions.get_popup()
    license_suggestion_menu.about_to_popup.connect(self._apply_suggestions_max_size)
    license_suggestion_menu.search_bar_enabled = true
    license_suggestion_menu.search_bar_fuzzy_search_enabled = true

    self._add_copyright_button.pressed.connect(self._on_add_copyright_pressed)
    self._add_license_button.pressed.connect(self._on_add_license_pressed)
    license_suggestion_menu.id_pressed.connect(self._on_license_suggestion_pressed)

func refresh() -> void:
    self._updating = true
    self._clear_items()
    if self._component != null:
        self._add_copyright_button.visible = !self._component.readonly
        self._add_license_button.visible = !self._component.readonly
        for copyright_text: String in self._component.copyright:
            self._add_copyright_item(copyright_text)
        for license: Component.License in self._component.licenses:
            self._add_license_item(license)
    else:
        self._add_copyright_button.visible = false
        self._add_license_button.visible = false
    self._refresh_license_suggestions()
    self._update_section_warnings()
    self._updating = false

func _update_section_warnings() -> void:
    if self._copyright_warn != null:
        self._copyright_warn.set_warning(self._get_copyright_section_warning())
    if self._license_warn != null:
        self._license_warn.set_warning(self._get_license_section_warning())

func _get_copyright_section_warning() -> Warn.Warning:
    if self._component == null:
        return null
    var descriptions: PackedStringArray = []
    if self._component.copyright.is_empty():
        descriptions.append("no copyright")
    else:
        for idx: int in range(self._component.copyright.size()):
            if Component._get_copyright_warning(self._component.copyright[idx]) != "":
                descriptions.append("copyright [%d] is empty" % idx)
    if descriptions.is_empty():
        return null
    return Warn.Warning.new(Warn.State.WARNING, "\n".join(descriptions))

func _get_license_section_warning() -> Warn.Warning:
    if self._component == null:
        return null
    var state: int = Warn.State.NONE
    var descriptions: PackedStringArray = []
    if self._component.licenses.is_empty():
        state = Warn.State.WARNING
        descriptions.append("no license")
    else:
        for idx: int in range(self._component.licenses.size()):
            var license: Component.License = self._component.licenses[idx]
            var warnings: PackedStringArray = license.get_warnings()
            if warnings.is_empty():
                continue
            state = state | LicensesInterface.get_license_warning_state(license)
            for warning: String in warnings:
                descriptions.append("license [%d] %s" % [idx, warning])
    if state == Warn.State.NONE || descriptions.is_empty():
        return null
    return Warn.Warning.new(state, "\n".join(descriptions))

func _clear_items() -> void:
    for child: Node in self._copyright_items.get_children():
        self._copyright_items.remove_child(child)
        child.queue_free()
    for child: Node in self._license_items.get_children():
        self._license_items.remove_child(child)
        child.queue_free()

func _add_copyright_item(copyright_text: String) -> void:
    var item: LineEditItem = LineEditItemScene.instantiate()
    item.text_changed.connect(self._on_copyright_changed.bind(item))
    item.remove.connect(self._on_copyright_remove.bind(item))
    self._copyright_items.add_child(item)
    item.text = copyright_text
    item.readonly = self._component.readonly
    self._update_copyright_warning(item, copyright_text)

func _update_copyright_warning(item: LineEditItem, copyright_text: String) -> void:
    var description: String = Component._get_copyright_warning(copyright_text)
    if description != "":
        item.set_warning(Warn.Warning.new(Warn.State.WARNING, description))
    else:
        item.set_warning(null)

func _add_license_item(license: Component.License) -> void:
    var item: LicenseItem = LicenseItemScene.instantiate()
    self._license_items.add_child(item)
    item.changed.connect(self._on_license_changed)
    item.remove.connect(self._on_license_remove.bind(item))
    item.readonly = self._component.readonly
    item.license = license

func _on_add_copyright_pressed() -> void:
    if self._component == null || self._component.readonly:
        return
    self._component.copyright.append("")
    self._add_copyright_item("")
    self._update_section_warnings()
    self.component_edited.emit(self._component)

func _on_copyright_changed(new_text: String, item: LineEditItem) -> void:
    if self._updating || self._component == null || self._component.readonly:
        return
    var index: int = item.get_index()
    if index < 0 || index >= self._component.copyright.size():
        return
    self._component.copyright[index] = new_text
    self._update_copyright_warning(item, new_text)
    self._update_section_warnings()
    self.component_edited.emit(self._component)

func _on_copyright_remove(item: LineEditItem) -> void:
    if self._updating || self._component == null || self._component.readonly:
        return
    var index: int = item.get_index()
    if index < 0 || index >= self._component.copyright.size():
        return
    self._component.copyright.remove_at(index)
    self._copyright_items.remove_child(item)
    item.queue_free()
    self._update_section_warnings()
    self.component_edited.emit(self._component)

func _apply_suggestions_max_size() -> void:
    var menu: PopupMenu = self._license_suggestions.get_popup()
    var max_size: Vector2i = Vector2i(menu.get_contents_minimum_size())
    max_size.y = 284
    menu.max_size = max_size

func _refresh_license_suggestions() -> void:
    var menu: PopupMenu = self._license_suggestions.get_popup()
    menu.clear()
    self._license_suggestions.disabled = self._component == null || self._component.readonly
    var suggestions: PackedStringArray = self._get_license_suggestions()
    for path: String in suggestions:
        self._add_license_suggestion_item(menu, path, path)
    if !suggestions.is_empty():
        menu.add_separator()
    for entry: Dictionary in CommonLicenses.LICENSES.values():
        self._add_license_suggestion_item(menu, str(entry["name"]), entry)

func _add_license_suggestion_item(menu: PopupMenu, label: String, metadata: Variant) -> void:
    var id: int = menu.item_count
    menu.add_item(label, id)
    menu.set_item_metadata(id, metadata)

func _get_license_suggestions() -> PackedStringArray:
    var suggestions: PackedStringArray = []
    if self._component == null || self._component.readonly:
        return suggestions
    for path: String in self._component.paths:
        var resolved_path: String = PathUtils.resolve_res_path(path)
        if resolved_path == "" || !DirAccess.dir_exists_absolute(resolved_path):
            continue
        var license_file: String = LicensesInterface.find_license_file(resolved_path)
        if license_file == "" || suggestions.has(license_file):
            continue
        var already_used: bool = false
        for license: Component.License in self._component.licenses:
            if PathUtils.equals(license.file, license_file):
                already_used = true
                break
        if already_used:
            continue
        suggestions.append(license_file)
    return suggestions

func _on_license_suggestion_pressed(id: int) -> void:
    if self._component == null || self._component.readonly:
        return
    var metadata: Variant = self._license_suggestions.get_popup().get_item_metadata(id)
    var license: Component.License = Component.License.new()
    if typeof(metadata) == TYPE_STRING:
        var file_path: String = metadata
        license.file = file_path
    elif typeof(metadata) == TYPE_DICTIONARY:
        var data: Dictionary = metadata
        license.name = str(data["name"])
        license.identifier = str(data["identifier"])
        if data.has("text"):
            license.text = str(data["text"])
    else:
        return
    self._component.licenses.append(license)
    self._add_license_item(license)
    self._refresh_license_suggestions()
    self._update_section_warnings()
    self.component_edited.emit(self._component)

func _on_add_license_pressed() -> void:
    if self._component == null || self._component.readonly:
        return
    var license: Component.License = Component.License.new()
    self._component.licenses.append(license)
    self._add_license_item(license)
    self._update_section_warnings()
    self.component_edited.emit(self._component)

func _on_license_changed() -> void:
    if self._updating || self._component == null || self._component.readonly:
        return
    self._refresh_license_suggestions()
    self._update_section_warnings()
    self.component_edited.emit(self._component)

func _on_license_remove(item: LicenseItem) -> void:
    if self._updating || self._component == null || self._component.readonly:
        return
    var index: int = self._component.licenses.find(item.license)
    if index < 0:
        return
    self._component.licenses.remove_at(index)
    self._license_items.remove_child(item)
    item.queue_free()
    self._refresh_license_suggestions()
    self._update_section_warnings()
    self.component_edited.emit(self._component)
