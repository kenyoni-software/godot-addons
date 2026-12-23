extends PanelContainer

const Warn := preload("res://addons/licenses/internal_new/utils/warn.gd")

signal delete()

@export var component_name: String:
    set = set_component_name
@export var warning: Warn.State = Warn.State.NONE:
    set = set_warning

@export var _name_label: Label
@export var _warn_icon: Warn
@export var _delete_button: Button

func set_component_name(new_name: String) -> void:
    name = new_name
    if self._name_label != null:
        self._name_label.text = new_name

func set_warning(new_warning: Warn.State) -> void:
    warning = new_warning
    if self._warn_icon != null:
        self._warn_icon.state = new_warning 

func _ready() -> void:
    self._delete_button.pressed.connect(self.delete.emit)

    self.name = self.name
    self.warning = self.warning

func _setup_ui() -> void:
    self._delete_button.icon = self.get_theme_icon(&"Remove", &"EditorIcons")
