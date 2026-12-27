@tool
extends VBoxContainer

const Header := preload("res://addons/licenses/internal/component_view/header.gd")
const Metadata := preload("res://addons/licenses/internal/component_view/metadata.gd")
const ResourcePaths := preload("res://addons/licenses/internal/component_view/resource_paths.gd")
const CopyrightLicenses := preload("res://addons/licenses/internal/component_view/copyright_licenses.gd")
const Component := preload("res://addons/licenses/component.gd")
const Warn := preload("res://addons/licenses/internal/utils/warn.gd")
const LinkedTabBar := preload("res://addons/licenses/internal/utils/linked_tab_bar.gd")

signal component_edited(component: Component)
signal duplicate_requested(component: Component)

@export var _header: Header
@export var _metadata: Metadata
@export var _resource_paths: ResourcePaths
@export var _copyright_licenses: CopyrightLicenses
@export var _tab_bar: LinkedTabBar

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
    self._update_tab_warnings()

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
    self._update_tab_warnings()
    self.component_edited.emit(component)

func _update_tab_warnings() -> void:
    if self._tab_bar == null or self._tab_bar.tab_container == null:
        return
    var tab_container: TabContainer = self._tab_bar.tab_container
    var tab_count: int = mini(self._tab_bar.tab_count, tab_container.get_tab_count())
    for tab_idx: int in range(tab_count):
        var tab_control: Control = tab_container.get_tab_control(tab_idx)
        self._tab_bar.set_tab_warning(tab_idx, self._get_tab_warning(tab_control))

func _get_tab_warning(tab_control: Node) -> Warn.Warning:
    var warn_nodes: Array[Warn] = []
    self._collect_warn_nodes(tab_control, warn_nodes)
    var state: int = Warn.State.NONE
    var descriptions: PackedStringArray = []
    for warn_node: Warn in warn_nodes:
        state = state | int(warn_node.state)
        if warn_node.state != Warn.State.NONE && warn_node.description != "":
            for description: String in warn_node.description.split("\n"):
                if description != "" && !descriptions.has(description):
                    descriptions.append(description)
    if tab_control == self._copyright_licenses && self._component != null:
        if self._component.copyright.is_empty():
            state = state | int(Warn.State.WARNING)
            if !descriptions.has("no copyright"):
                descriptions.append("no copyright")
        if self._component.licenses.is_empty():
            state = state | int(Warn.State.WARNING)
            if !descriptions.has("no license"):
                descriptions.append("no license")
    if state == Warn.State.NONE:
        return null
    return Warn.Warning.new(state, "\n".join(descriptions))

func _collect_warn_nodes(node: Node, warn_nodes: Array[Warn]) -> void:
    if node is Warn:
        warn_nodes.append(node)
    for child: Node in node.get_children():
        self._collect_warn_nodes(child, warn_nodes)

func _on_duplicate() -> void:
    if self._component != null:
        self.duplicate_requested.emit(self._component)
