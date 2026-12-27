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
@export var is_selected: bool = false:
    set = set_is_selected

@export var _name_label: Label
@export var _warn_icon: Warn
@export var _delete_button: Button

var _hovered: bool = false
var _pressed: bool = false
static var _normal_stylebox: StyleBox = null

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

func set_is_selected(new_is_selected: bool) -> void:
    is_selected = new_is_selected
    if self.is_node_ready():
        self._update_ui()

func _ready() -> void:
    self.focus_mode = Control.FOCUS_ALL
    if _normal_stylebox == null:
        _normal_stylebox = get_theme_stylebox(&"normal", &"FlatButton").duplicate()
        var pressed := get_theme_stylebox(&"pressed", &"FlatButton")

        for side in [Side.SIDE_LEFT, Side.SIDE_RIGHT, Side.SIDE_TOP, Side.SIDE_BOTTOM]:
            _normal_stylebox.set_content_margin(side, pressed.get_margin(side))

    self._setup_ui()
    self.mouse_entered.connect(self._on_mouse_entered)
    self.mouse_exited.connect(self._on_mouse_exited)
    self._connect_child_hover_signals()

    self._delete_button.pressed.connect(self.delete.emit)
    self.gui_input.connect(self._on_gui_input)

    self.component_name = self.component_name
    self.warning = self.warning
    self.warning_description = self.warning_description
    self.readonly = self.readonly
    self._update_ui()

func _setup_ui() -> void:
    self._delete_button.icon = self.get_theme_icon(&"Remove", &"EditorIcons")

func _update_ui() -> void:
    var stylebox: StyleBox
    var selectable: bool = !self.readonly
    if self._pressed && self._hovered:
        stylebox = self.get_theme_stylebox(&"hover_pressed", &"FlatButton")
        selectable = selectable && true
    elif self._pressed || self.is_selected:
        stylebox = self.get_theme_stylebox(&"pressed", &"FlatButton")
        selectable = selectable && true
    elif self._hovered:
        stylebox = self.get_theme_stylebox(&"hover", &"FlatButton")
        selectable = selectable && true
    else:
        stylebox = _normal_stylebox
        selectable = false
    self.add_theme_stylebox_override(&"panel", stylebox)
    self._delete_button.visible = selectable

func _connect_child_hover_signals() -> void:
    for child: Node in self.get_children():
        self._connect_hover_signals(child)

func _connect_hover_signals(node: Node) -> void:
    if node is Control:
        var control: Control = node as Control
        control.mouse_entered.connect(self._on_mouse_entered)
        control.mouse_exited.connect(self._on_mouse_exited)
    for child: Node in node.get_children():
        self._connect_hover_signals(child)

func _on_mouse_entered() -> void:
    self._hovered = true
    self._update_ui()

func _on_mouse_exited() -> void:
    var mouse_pos: Vector2 = get_local_mouse_position()
    var mouse_inside: bool = Rect2(Vector2.ZERO, size).has_point(mouse_pos)

    if !mouse_inside:
        self._hovered = false
        self._pressed = false
    self._update_ui()

func _on_gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        var mouse_event: InputEventMouseButton = event as InputEventMouseButton
        if mouse_event.button_index == MOUSE_BUTTON_LEFT:
            if mouse_event.pressed:
                self.grab_focus()
                self._pressed = true
                self._update_ui()
                self.selected.emit()
                self.accept_event()
            else:
                self._pressed = false
                self._update_ui()
