extends GridContainer

const Component := preload("res://addons/licenses/component.gd")
const ItemKey := preload("res://addons/licenses/internal_new/component_view/item_key.gd")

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

func set_component(new_component: Component) -> void:
    _component = new_component

func _ready() -> void:
    self._open_website_button.icon = self.get_theme_icon(&"ExternalLink", &"EditorIcons")

    self._open_website_button.pressed.connect(self._on_open_website_pressed)

func refresh() -> void:
    if self._component != null:
        self._identifier_edit.text = self._component.id
        self._name_edit.text = self._component.name
        self._category_edit.text = self._component.category
        self._version_edit.text = self._component.version
        self._contact_edit.text = self._component.contact
        self._website_edit.text = self._component.web
        if self._component.web != "":
            self._open_website_button.disabled = false
        else:
            self._open_website_button.disabled = true
        self._description_edit.text = self._component.description
    else:
        self._identifier_key.clear_warning()
        self._identifier_edit.text = ""
        self._name_key.clear_warning()
        self._name_edit.text = ""
        self._category_key.clear_warning()
        self._category_edit.text = ""
        self._version_key.clear_warning()
        self._version_edit.text = ""
        self._contact_key.clear_warning()
        self._contact_edit.text = ""
        self._website_key.clear_warning()
        self._website_edit.text = ""
        self._open_website_button.disabled = true
        self._description_key.clear_warning()
        self._description_edit.text = ""

func _on_open_website_pressed() -> void:
    OS.shell_open(self._component.web)
