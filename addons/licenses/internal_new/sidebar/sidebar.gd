extends MarginContainer

const Component := preload("res://addons/licenses/component.gd")
const Toolbar := preload("res://addons/licenses/internal_new/sidebar/toolbar.gd")

signal component_selected(component: Component)

@export var _categories: OptionButton
@export var _filter: LineEdit
@export var _toolbar: Toolbar
