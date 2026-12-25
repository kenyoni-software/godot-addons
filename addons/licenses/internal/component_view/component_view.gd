#@tool
extends VBoxContainer

const Header := preload("res://addons/licenses/internal/component_view/header.gd")
const Metadata := preload("res://addons/licenses/internal/component_view/metadata.gd")
const ResourcePaths := preload("res://addons/licenses/internal/component_view/resource_paths.gd")
const CopyrightLicenses := preload("res://addons/licenses/internal/component_view/copyright_licenses.gd")
const Component := preload("res://addons/licenses/component.gd")

signal component_edited(component: Component)
signal duplicate_requested(component: Component)

@export var _header: Header
@export var _metadata: Metadata
@export var _resource_paths: ResourcePaths
@export var _copyright_licenses: CopyrightLicenses

var _component: Component:
    set = set_component,
    get = get_component

func set_component(new_component: Component) -> void:
    _component = new_component
    self.refresh()

func get_component() -> Component:
    return _component

func _ready() -> void:
    self._header.duplicate.connect(self._on_duplicate)
    self._metadata.component_edited.connect(self._on_child_edited)
    self._resource_paths.component_edited.connect(self._on_child_edited)
    self._copyright_licenses.component_edited.connect(self._on_child_edited)
    self.refresh()

func refresh() -> void:
    self._metadata.set_component(self._component)
    self._resource_paths.set_component(self._component)
    self._copyright_licenses.set_component(self._component)
    self.refresh_header()
    self._metadata.refresh()
    self._resource_paths.refresh()
    self._copyright_licenses.refresh()

func refresh_header() -> void:
    if self._component != null:
        self._header.component_name = self._component.name
        self._header.id = self._component.id
        self._header.category = self._component.category
    else:
        self._header.component_name = ""
        self._header.id = ""
        self._header.category = ""

func _on_child_edited(component: Component) -> void:
    self.refresh_header()
    self.component_edited.emit(component)

func _on_duplicate() -> void:
    if self._component != null:
        self.duplicate_requested.emit(self._component)
