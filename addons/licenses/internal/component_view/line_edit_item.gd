@tool
extends HBoxContainer

const Warn := preload("res://addons/licenses/internal/utils/warn.gd")

signal remove()
signal text_changed(new_text: String)

@export var text: String:
    set = set_text
@export var readonly: bool = false:
    set = set_readonly

@export var _warn_icon: Warn
@export var _edit: LineEdit
@export var _remove_button: Button

func set_text(new_text: String) -> void:
    text = new_text
    if self._edit != null:
        self._edit.text = new_text

func set_readonly(new_readonly: bool) -> void:
    readonly = new_readonly
    if self._edit != null:
        self._edit.editable = !new_readonly
    if self._remove_button != null:
        self._remove_button.disabled = new_readonly

func set_warning(new_warning: Warn.Warning) -> void:
    if self._warn_icon != null:
        self._warn_icon.set_warning(new_warning)

func clear_warning() -> void:
    if self._warn_icon != null:
        self._warn_icon.clear_warning()

func _ready() -> void:
    self._remove_button.icon = self.get_theme_icon(&"Remove", &"EditorIcons")
    self._remove_button.tooltip_text = "Remove"

    self._remove_button.pressed.connect(self.remove.emit)
    self._edit.text_changed.connect(self.text_changed.emit)

    self.text = self.text
    self.readonly = self.readonly
