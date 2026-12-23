@tool
extends PanelContainer

const Warn := preload("res://addons/licenses/internal/utils/warn.gd")

signal selected()
signal delete()

@export var component_name: String:
    set = set_component_name
@export var warning: Warn.State = Warn.State.NONE:
    set = set_warning
@export var warning_description: String:
    set = set_warning_description
@export var readonly: bool = false:
    set = set_readonly

@export var _name_label: Label
@export var _warn_icon: Warn
@export var _delete_button: Button

func set_component_name(new_name: String) -> void:
    component_name = new_name
    if self._name_label != null:
        self._name_label.text = new_name

func set_warning(new_warning: Warn.State) -> void:
    warning = new_warning
    if self._warn_icon != null:
        self._warn_icon.state = new_warning

func set_warning_description(new_description: String) -> void:
    warning_description = new_description
    if self._warn_icon != null:
        self._warn_icon.description = new_description

func set_readonly(new_readonly: bool) -> void:
    readonly = new_readonly
    if self._delete_button != null:
        self._delete_button.visible = !new_readonly
        self._delete_button.disabled = new_readonly

func _ready() -> void:
    self.mouse_filter = Control.MOUSE_FILTER_STOP
    self._setup_ui()

    self._delete_button.pressed.connect(self.delete.emit)
    self.gui_input.connect(self._on_gui_input)

    self.component_name = self.component_name
    self.warning = self.warning
    self.warning_description = self.warning_description
    self.readonly = self.readonly

func _setup_ui() -> void:
    self._delete_button.icon = self.get_theme_icon(&"Remove", &"EditorIcons")
    self._delete_button.tooltip_text = "Delete component"

func _on_gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        var mouse_event: InputEventMouseButton = event as InputEventMouseButton
        if mouse_event.pressed && mouse_event.button_index == MOUSE_BUTTON_LEFT:
            self.selected.emit()
            self.accept_event()
