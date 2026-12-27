extends EditorContextMenuPlugin

const Component := preload("res://addons/licenses/component.gd")
const LicensesInterface := preload("res://addons/licenses/internal/plugin/licenses_interface.gd")

func _popup_menu(paths: PackedStringArray) -> void:
    if paths.size() != 1:
        return
    var comps: Array[Component] = LicensesInterface.get_components_in_path(paths[0])
    if comps.size() > 0:
        for comp: Component in comps:
            self.add_context_menu_item("Show license (" + comp.name + ")", self._on_single_ctx_menu_clicked.bind(comp))

func _on_single_ctx_menu_clicked(_paths: PackedStringArray, comp: Component) -> void:
    LicensesInterface.show_dock(comp)
