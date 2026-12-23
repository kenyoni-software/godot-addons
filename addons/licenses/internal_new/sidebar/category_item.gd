extends HBoxContainer

signal category_renamed(category_name: String)

@export var category_name: String:
    set = set_category_name
@export var count: int = 0:
    set = set_count

@export var _category_edit: LineEdit
@export var _count_label: Label

func set_category_name(new_name: String) -> void:
    name = new_name
    if self._category_edit != null:
        self._category_edit.text = new_name

func set_count(new_count: int) -> void:
    count = new_count
    if self._count_label != null:
        self._count_label.text = str(new_count)

func _ready() -> void:
    self.name = self.name
    self.count = self.count
