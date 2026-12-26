@tool
extends TextureRect

enum State {
    NONE,
    WARNING,
    ERROR,
    WARNING_AND_ERROR
}

class Warning:
    extends RefCounted

    var state: State = State.NONE
    var description: String = ""

    func _init(new_state: State = State.NONE, new_description: String = "") -> void:
        self.state = new_state
        self.description = new_description

@export var state: State = State.NONE:
    set = set_state
@export var description: String = "":
    set = set_description
@export var hide_if_none: bool = false:
    set = set_hide_if_none

func set_state(new_state: State) -> void:
    state = new_state
    var icon_name: StringName = get_icon_name(new_state)
    if icon_name != &"":
        self.texture = self.get_theme_icon(icon_name, &"EditorIcons")
    else:
        self.texture = null
    self.visible = !(hide_if_none && new_state == State.NONE)

func set_description(new_description: String) -> void:
    description = new_description
    self.tooltip_text = new_description

func set_hide_if_none(new_hide_if_none: bool) -> void:
    hide_if_none = new_hide_if_none
    self.visible = !(hide_if_none && self.state == State.NONE)

func set_warning(warning: Warning) -> void:
    if warning == null:
        self.state = State.NONE
        self.description = ""
    else:
        self.state = warning.state
        self.description = warning.description

func clear_warning() -> void:
    self.set_warning(null)

static func get_icon_name(new_state: State) -> StringName:
    match new_state:
        State.WARNING:
            return &"Warning"
        State.ERROR:
            return &"Error"
        State.WARNING_AND_ERROR:
            return &"ErrorWarning"
        _:
            return &""
