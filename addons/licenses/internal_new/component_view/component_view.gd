extends VBoxContainer

const Header := preload("res://addons/licenses/internal_new/component_view/header.gd")
const Component := preload("res://addons/licenses/component.gd")

@export var _header: Header

var _component: Component:
    set = set_component,
    get = get_component

func set_component(new_component: Component) -> void:
    _component = new_component
    self.refresh()

func get_component() -> Component:
    return _component

func refresh() -> void:
    if _component != null:
        self._header.component_name = _component.name
        self._header.id = _component.id
        self._header.category = _component.category
