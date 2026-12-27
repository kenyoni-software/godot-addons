@tool
extends MarginContainer

const Component := preload("res://addons/licenses/component.gd")
const Licenses := preload("res://addons/licenses/licenses.gd")
const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")
const Toolbar := preload("res://addons/licenses/internal/sidebar/toolbar.gd")
const ComponentItem := preload("res://addons/licenses/internal/sidebar/component_item.gd")
const ComponentItemScene: PackedScene = preload("res://addons/licenses/internal/sidebar/component_item.tscn")
const CategoryItem := preload("res://addons/licenses/internal/sidebar/category_item.gd")
const CategoryItemScene: PackedScene = preload("res://addons/licenses/internal/sidebar/category_item.tscn")
const Filter := preload("res://addons/licenses/internal/sidebar/filter.gd")
const Warn := preload("res://addons/licenses/internal/utils/warn.gd")

signal component_selected(component: Component)
signal component_added(component: Component)
signal component_removed(component: Component)

@export var _categories: OptionButton
@export var _filter: Filter
@export var _toolbar: Toolbar
@export var _items: VBoxContainer

var _li: LicensesInterface
var _show_engine_components: bool = false
var _readonly_components: Array[Component] = []
var _selected_component: Component = null
var _updating_categories: bool = false
var _collapsed_categories: Dictionary = {}

func _ready() -> void:
    self._li = LicensesInterface.get_interface()
    self._categories.item_selected.connect(self._on_category_selected)
    self._filter.text_changed_debounced.connect(self._on_filter_changed)
    self._toolbar.add_component.connect(self._on_toolbar_add_component)
    self._toolbar.show_engine_components.connect(self._on_show_engine_components)
    self._toolbar.update_dependencies_requested.connect(self._on_update_dependencies_requested)
    self._toolbar.collapse_all_requested.connect(self._on_collapse_all_requested)
    self._toolbar.expand_all_requested.connect(self._on_expand_all_requested)

func reload(select_component: Component = null) -> void:
    if select_component != null:
        self._selected_component = select_component
    self._refresh_dependency_count()
    var components: Array[Component] = self._get_all_components()
    self._populate_categories(components)
    self._rebuild_items(components)

func select_component(component: Component) -> void:
    self._selected_component = component
    if component != null:
        self._filter.reset_text()
        for idx: int in range(self._categories.item_count):
            if str(self._categories.get_item_metadata(idx)) == "":
                self._updating_categories = true
                self._categories.select(idx)
                self._updating_categories = false
                break
    self.reload()

func set_selected_component(component: Component) -> void:
    self._selected_component = component
    self._sync_item_selection()

func has_component(component: Component) -> bool:
    if component == null:
        return false
    if self._li.components().has(component):
        return true
    return self._show_engine_components && self._readonly_components.has(component)

func _get_all_components() -> Array[Component]:
    var components: Array[Component] = []
    for component: Component in self._li.components():
        components.append(component)
    for component: Component in self._readonly_components:
        components.append(component)
    components.sort_custom(Licenses.compare_components_ascending)
    return components

func _populate_categories(components: Array[Component]) -> void:
    var previous_category: Variant = null
    if self._categories.item_count > 0 && self._categories.selected > 0:
        previous_category = str(self._categories.get_item_metadata(self._categories.selected))

    self._updating_categories = true
    self._categories.clear()
    self._categories.add_item("All Categories")
    self._categories.set_item_metadata(0, "")
    var seen: Dictionary = {}
    for component: Component in components:
        if seen.has(component.category):
            continue
        seen[component.category] = true
        var idx: int = self._categories.item_count
        if component.category == "":
            self._categories.add_item("Uncategorized")
        else:
            self._categories.add_item(component.category)
        self._categories.set_item_metadata(idx, component.category)

    var selected_idx: int = 0
    if previous_category != null:
        for idx: int in range(1, self._categories.item_count):
            if str(self._categories.get_item_metadata(idx)) == previous_category:
                selected_idx = idx
                break
    self._categories.select(selected_idx)
    self._updating_categories = false

func _rebuild_items(components: Array[Component]) -> void:
    for child: Node in self._items.get_children():
        self._items.remove_child(child)
        child.queue_free()

    var selected_category: String = ""
    var filter_by_category: bool = false
    if self._categories.item_count > 0 && self._categories.selected > 0:
        filter_by_category = true
        selected_category = str(self._categories.get_item_metadata(self._categories.selected))
    var filter_text: String = self._filter.text.strip_edges().to_lower()

    var category_items: Dictionary = {}
    for component: Component in components:
        if filter_by_category && component.category != selected_category:
            continue
        if filter_text != "" && !self._matches_filter(component, filter_text):
            continue

        var category_item: CategoryItem = category_items.get(component.category)
        if category_item == null:
            category_item = CategoryItemScene.instantiate()
            category_item.category_renamed.connect(self._on_category_renamed.bind(component.category))
            category_item.expanded_changed.connect(self._on_category_expanded_changed.bind(component.category))
            self._items.add_child(category_item)
            category_item.category_name = component.category
            category_item.count = 0
            category_item.expanded = !self._collapsed_categories.has(component.category)
            category_items[component.category] = category_item
        category_item.count = category_item.count + 1

        var component_item: ComponentItem = ComponentItemScene.instantiate()
        component_item.set_meta(&"component", component)
        component_item.selected.connect(self._on_component_item_selected.bind(component))
        component_item.delete.connect(self._on_component_item_delete.bind(component))
        category_item.add_item(component_item)
        component_item.component_name = component.name
        var warnings: PackedStringArray = component.get_warnings()
        var warning_state: int = LicensesInterface.get_component_warning_state(component)
        if warnings.is_empty() || warning_state == Warn.State.NONE:
            component_item.warning = Warn.State.NONE
            component_item.warning_description = ""
        else:
            component_item.warning = warning_state
            component_item.warning_description = "\n".join(warnings)
        component_item.readonly = component.readonly
        component_item.is_selected = component == self._selected_component

func _sync_item_selection() -> void:
    for child: Node in self._items.get_children():
        if child is CategoryItem:
            var category_item: CategoryItem = child as CategoryItem
            for item: Node in category_item.get_items():
                if item is ComponentItem:
                    var component_item: ComponentItem = item as ComponentItem
                    component_item.is_selected = component_item.get_meta(&"component", null) == self._selected_component

func _matches_filter(component: Component, filter_text: String) -> bool:
    return component.name.to_lower().contains(filter_text) \
        || component.id.to_lower().contains(filter_text) \
        || component.category.to_lower().contains(filter_text)

func _refresh_dependency_count() -> void:
    self._toolbar.dependency_count = self._li.count()

func _on_category_selected(_idx: int) -> void:
    if self._updating_categories:
        return
    self.reload()

func _on_filter_changed(_new_text: String) -> void:
    self.reload()

func _on_component_item_selected(component: Component) -> void:
    self._selected_component = component
    self._sync_item_selection()
    self.component_selected.emit(component)

func _on_component_item_delete(component: Component) -> void:
    self.component_removed.emit(component)

func _on_toolbar_add_component(component: Component) -> void:
    self.component_added.emit(component)

func _set_readonly_components(new_components: Array[Component]) -> void:
    var previous: Component = self._selected_component
    var was_readonly: bool = previous != null && (previous.readonly || self._readonly_components.has(previous))
    self._readonly_components = new_components
    if !was_readonly:
        return
    var replacement: Component = null
    if previous.id != "":
        for candidate: Component in self._readonly_components:
            if candidate.id == previous.id:
                replacement = candidate
                break
    self._selected_component = replacement
    if replacement != previous || replacement == null:
        self.component_selected.emit(replacement)

func _on_show_engine_components(show_: bool) -> void:
    self._show_engine_components = show_
    if show_:
        self._set_readonly_components(Licenses.get_engine_components())
    else:
        self._set_readonly_components([])
    self._refresh_dependency_count()
    self.reload(self._selected_component)

func _on_update_dependencies_requested() -> void:
    if self._show_engine_components:
        self._set_readonly_components(Licenses.get_engine_components())
    else:
        self._set_readonly_components([])
    self._refresh_dependency_count()
    self.reload(self._selected_component)

func _on_collapse_all_requested() -> void:
    self._set_all_categories_expanded(false)

func _on_expand_all_requested() -> void:
    self._set_all_categories_expanded(true)

func _set_all_categories_expanded(expanded: bool) -> void:
    self._collapsed_categories.clear()
    if !expanded:
        for component: Component in self._get_all_components():
            self._collapsed_categories[component.category] = true
    for child: Node in self._items.get_children():
        if child is CategoryItem:
            var category_item: CategoryItem = child as CategoryItem
            category_item.expanded = expanded

func _on_category_expanded_changed(expanded: bool, category: String) -> void:
    if expanded:
        self._collapsed_categories.erase(category)
    else:
        self._collapsed_categories[category] = true

func _on_category_renamed(new_name: String, old_category: String) -> void:
    if old_category == "" || new_name == old_category || self._li == null:
        return
    if self._collapsed_categories.has(old_category):
        self._collapsed_categories.erase(old_category)
        self._collapsed_categories[new_name] = true
    # Engine components are readonly and intentionally keep their original category.
    var changed: bool = false
    for component: Component in self._li.components():
        if component.category == old_category:
            component.category = new_name
            changed = true
    if changed:
        self._li.sort_custom(Licenses.compare_components_ascending)
        self._li.emit_components_changed()
    else:
        self.reload()
