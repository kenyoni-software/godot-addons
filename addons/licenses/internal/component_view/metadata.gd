@tool
extends GridContainer

const Component := preload("res://addons/licenses/component.gd")
const ItemKey := preload("res://addons/licenses/internal/component_view/item_key.gd")
const Warn := preload("res://addons/licenses/internal/utils/warn.gd")

signal component_edited(component: Component)

@export var _identifier_key: ItemKey
@export var _identifier_edit: LineEdit
@export var _name_key: ItemKey
@export var _name_edit: LineEdit
@export var _category_key: ItemKey
@export var _category_edit: LineEdit
@export var _version_key: ItemKey
@export var _version_edit: LineEdit
@export var _contact_key: ItemKey
@export var _contact_edit: LineEdit
@export var _website_key: ItemKey
@export var _website_edit: LineEdit
@export var _open_website_button: Button
@export var _description_key: ItemKey
@export var _description_edit: TextEdit

var _component: Component:
    set = set_component
var _updating: bool = false

func set_component(new_component: Component) -> void:
    _component = new_component

func _ready() -> void:
    self._open_website_button.icon = self.get_theme_icon(&"ExternalLink", &"EditorIcons")
    self._open_website_button.pressed.connect(self._on_open_website_pressed)

    self._identifier_edit.text_changed.connect(self._on_line_edit_changed.bind(&"id"))
    self._name_edit.text_changed.connect(self._on_line_edit_changed.bind(&"name"))
    self._category_edit.text_changed.connect(self._on_line_edit_changed.bind(&"category"))
    self._version_edit.text_changed.connect(self._on_line_edit_changed.bind(&"version"))
    self._contact_edit.text_changed.connect(self._on_line_edit_changed.bind(&"contact"))
    self._website_edit.text_changed.connect(self._on_line_edit_changed.bind(&"web"))
    self._description_edit.text_changed.connect(self._on_description_changed)

func refresh() -> void:
    self._updating = true
    if self._component != null:
        var readonly: bool = self._component.readonly
        self._identifier_edit.text = self._component.id
        self._name_edit.text = self._component.name
        self._category_edit.text = self._component.category
        self._version_edit.text = self._component.version
        self._contact_edit.text = self._component.contact
        self._website_edit.text = self._component.web
        self._description_edit.text = self._component.description

        self._identifier_edit.editable = !readonly
        self._name_edit.editable = !readonly
        self._category_edit.editable = !readonly
        self._version_edit.editable = !readonly
        self._contact_edit.editable = !readonly
        self._website_edit.editable = !readonly
        self._description_edit.editable = !readonly
    else:
        self._identifier_edit.text = ""
        self._name_edit.text = ""
        self._category_edit.text = ""
        self._version_edit.text = ""
        self._contact_edit.text = ""
        self._website_edit.text = ""
        self._description_edit.text = ""

        self._identifier_edit.editable = true
        self._name_edit.editable = true
        self._category_edit.editable = true
        self._version_edit.editable = true
        self._contact_edit.editable = true
        self._website_edit.editable = true
        self._description_edit.editable = true
    self._updating = false

    self._update_website_button()
    self._update_warnings()

func _update_website_button() -> void:
    if self._component != null && self._component.web != "" && Component._is_allowed_website_url(self._component.web):
        self._open_website_button.visible = true
    else:
        self._open_website_button.visible = false

func _update_warnings() -> void:
    if self._component == null:
        self._identifier_key.clear_warning()
        self._name_key.clear_warning()
        self._category_key.clear_warning()
        self._version_key.clear_warning()
        self._contact_key.clear_warning()
        self._website_key.clear_warning()
        self._description_key.clear_warning()
        return

    var identifier_warning: String = Component._get_identifier_warning(self._component.id)
    if identifier_warning != "":
        self._identifier_key.set_warning(Warn.Warning.new(Warn.State.WARNING, identifier_warning))
    else:
        self._identifier_key.clear_warning()
    var name_warning: String = Component._get_name_warning(self._component.name)
    if name_warning != "":
        self._name_key.set_warning(Warn.Warning.new(Warn.State.WARNING, name_warning))
    else:
        self._name_key.clear_warning()
    self._category_key.clear_warning()
    self._version_key.clear_warning()
    self._contact_key.clear_warning()
    var website_warning: String = Component._get_website_warning(self._component.web)
    if website_warning != "":
        self._website_key.set_warning(Warn.Warning.new(Warn.State.WARNING, website_warning))
    else:
        self._website_key.clear_warning()
    self._description_key.clear_warning()

func _on_line_edit_changed(new_text: String, field: StringName) -> void:
    if self._updating || self._component == null || self._component.readonly:
        return
    self._component.set(field, new_text)
    self._update_website_button()
    self._update_warnings()
    self.component_edited.emit(self._component)

func _on_description_changed() -> void:
    if self._updating || self._component == null || self._component.readonly:
        return
    self._component.description = self._description_edit.text
    self.component_edited.emit(self._component)

func _on_open_website_pressed() -> void:
    if self._component == null || self._component.web == "":
        return
    var url: String = self._component.web.strip_edges()
    if !Component._is_allowed_website_url(url):
        push_warning("Refusing to open unsupported website URL: " + url)
        return
    OS.shell_open(url)
