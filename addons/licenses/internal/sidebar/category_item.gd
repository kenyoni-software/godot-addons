@tool
extends VBoxContainer

const ExpandButton := preload("res://addons/licenses/internal/sidebar/expand_button.gd")

signal category_renamed(category_name: String)
signal expanded_changed(expanded: bool)

@export var category_name: String:
    set = set_category_name
@export var count: int = 0:
    set = set_count
@export var expanded: bool = true:
    set = set_expanded

@export var _category_edit: LineEdit
@export var _count_label: Label
@export var _expand_button: ExpandButton
@export var _items: VBoxContainer

func set_category_name(new_name: String) -> void:
    category_name = new_name
    if self._category_edit != null:
        if new_name == "":
            self._category_edit.text = "Uncategorized"
            self._category_edit.placeholder_text = ""
            self._category_edit.editable = false
            self._category_edit.focus_mode = Control.FOCUS_NONE
        else:
            self._category_edit.text = new_name
            self._category_edit.placeholder_text = ""
            self._category_edit.editable = true
            self._category_edit.focus_mode = Control.FOCUS_ALL

func set_count(new_count: int) -> void:
    count = new_count
    if self._count_label != null:
        self._count_label.text = str(new_count)

func set_expanded(new_expanded: bool) -> void:
    expanded = new_expanded
    if self._expand_button != null:
        self._expand_button.set_expanded(new_expanded)
    if self._items != null:
        self._items.visible = new_expanded

func add_item(item: Control) -> void:
    self._items.add_child(item)

func get_items() -> Array[Node]:
    var result: Array[Node] = []
    if self._items != null:
        for child: Node in self._items.get_children():
            result.append(child)
    return result

func _ready() -> void:
    self._category_edit.add_theme_font_override(&"font", self.get_theme_font(&"title", &"EditorFonts"))

    self._category_edit.text_submitted.connect(self._on_text_submitted)
    self._category_edit.focus_exited.connect(self._on_focus_exited)
    self._expand_button.toggled.connect(self._on_expand_toggled)
    self.category_name = self.category_name
    self.count = self.count
    self.expanded = self.expanded

func _on_text_submitted(_new_text: String) -> void:
    self._category_edit.release_focus()
    self._commit()

func _on_focus_exited() -> void:
    self._commit()

func _on_expand_toggled(new_expanded: bool) -> void:
    self.expanded = new_expanded
    self.expanded_changed.emit(new_expanded)

func _commit() -> void:
    if self.category_name == "":
        return
    var new_name: String = self._category_edit.text
    if new_name == self.category_name:
        return
    self.category_name = new_name
    self.category_renamed.emit(new_name)
