@tool
extends HBoxContainer

signal duplicate()

@export var component_name: String:
    set = set_component_name
@export var id: String:
    set = set_id
@export var category: String:
    set = set_category

@export var _name_label: Label
@export var _id_label: Label
@export var _category_label: Label
@export var _duplicate_button: Button
@export var _separator: Label

func set_component_name(new_name: String) -> void:
    component_name = new_name
    if self._name_label != null:
        self._name_label.text = new_name

func set_id(new_id: String) -> void:
    id = new_id
    if self._id_label != null:
        self._id_label.text = new_id

func set_category(new_category: String) -> void:
    category = new_category
    if self._category_label != null:
        self._category_label.text = new_category
        self._separator.visible = self.category != ""

func _ready() -> void:
    self._name_label.add_theme_font_override(&"font", self.get_theme_font(&"title", &"EditorFonts"))
    self._name_label.add_theme_font_size_override(&"font_size", 1.2 * self.get_theme_font(&"title", &"EditorFonts").get_height())
    self._id_label.add_theme_font_override(&"font", self.get_theme_font(&"source", &"EditorFonts"))
    self._duplicate_button.icon = self.get_theme_icon(&"Duplicate", &"EditorIcons")
    self._duplicate_button.pressed.connect(self.duplicate.emit)

    self.component_name = self.component_name
    self.id = self.id
    self.category = self.category
