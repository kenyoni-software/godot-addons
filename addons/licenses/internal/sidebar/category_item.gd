#@tool
extends HBoxContainer

signal category_renamed(category_name: String)

@export var category_name: String:
    set = set_category_name
@export var count: int = 0:
    set = set_count

@export var _category_edit: LineEdit
@export var _count_label: Label

func set_category_name(new_name: String) -> void:
    category_name = new_name
    if self._category_edit != null:
        self._category_edit.text = new_name
        if new_name == "":
            self._category_edit.placeholder_text = "Uncategorized"
        else:
            self._category_edit.placeholder_text = ""

func set_count(new_count: int) -> void:
    count = new_count
    if self._count_label != null:
        self._count_label.text = str(new_count)

func _ready() -> void:
    self._category_edit.text_submitted.connect(self._on_text_submitted)
    self._category_edit.focus_exited.connect(self._on_focus_exited)
    self.category_name = self.category_name
    self.count = self.count

func _on_text_submitted(_new_text: String) -> void:
    self._commit()

func _on_focus_exited() -> void:
    self._commit()

func _commit() -> void:
    var new_name: String = self._category_edit.text
    if new_name == self.category_name:
        return
    self.category_name = new_name
    self.category_renamed.emit(new_name)
