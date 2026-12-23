@tool
extends HBoxContainer

const Warn := preload("res://addons/licenses/internal_new/utils/warn.gd")

@export var text: String:
    set = set_text

@export var _text_label: Label
@export var _warn_icon: Warn

func set_text(new_text: String) -> void:
    text = new_text
    if self._text_label != null:
        self._text_label.text = new_text

func set_warning(new_warning: Warn.Warning) -> void:
    if self._warn_icon != null:
        self._warn_icon.set_warning(new_warning)

func clear_warning() -> void:
    if self._warn_icon != null:
        self._warn_icon.clear_warning()

func _ready() -> void:
    self.text = self.text
