@tool
extends TabBar

const Warn := preload("res://addons/licenses/internal/utils/warn.gd")

@export var tab_container: TabContainer:
    set = set_tab_container

func set_tab_container(new_tab_container: TabContainer) -> void:
    if tab_container != null && is_instance_valid(tab_container):
        if self.tab_changed.is_connected(tab_container.set_current_tab):
            self.tab_changed.disconnect(tab_container.set_current_tab)
    tab_container = new_tab_container
    if new_tab_container == null:
        return
    if !self.tab_changed.is_connected(new_tab_container.set_current_tab):
        self.tab_changed.connect(new_tab_container.set_current_tab)
    if self.current_tab > new_tab_container.get_tab_count() - 1:
        self.current_tab = new_tab_container.get_tab_count() - 1
    new_tab_container.current_tab = self.current_tab

func _ready() -> void:
    if tab_container != null && !self.tab_changed.is_connected(tab_container.set_current_tab):
        self.tab_changed.connect(tab_container.set_current_tab)

func set_tab_warning(tab_idx: int, warning: Warn.Warning) -> void:
    if tab_idx < 0 || tab_idx >= self.tab_count:
        return
    if warning == null || warning.state == Warn.State.NONE:
        self.set_tab_icon(tab_idx, null)
        self.set_tab_tooltip(tab_idx, "")
        return
    var icon_name: StringName = Warn.get_icon_name(warning.state)
    var icon: Texture2D = null
    if icon_name != &"":
        icon = self.get_theme_icon(icon_name, &"EditorIcons")
    self.set_tab_icon(tab_idx, icon)
    self.set_tab_tooltip(tab_idx, warning.description)
