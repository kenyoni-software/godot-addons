extends MarginContainer

const ComponentView := preload("res://addons/licenses/internal_new/component_view/component_view.gd")
const Sidebar := preload("res://addons/licenses/internal_new/sidebar/sidebar.gd")
const Toolbar := preload("res://addons/licenses/internal_new/toolbar.gd")

@export var _component_view: ComponentView
@export var _sidebar: Sidebar
@export var _select_component_note: CenterContainer
@export var _toolbar: Toolbar
