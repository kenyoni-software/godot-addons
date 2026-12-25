#@tool
extends TabBar

@export var tab_container: TabContainer:
    set = set_tab_container

func set_tab_container(new_tab_container: TabContainer) -> void:
    tab_container = new_tab_container
    if new_tab_container != null:
        if self.current_tab > new_tab_container.get_tab_count() - 1:
            self.current_tab = new_tab_container.get_tab_count() - 1
        new_tab_container.current_tab = self.current_tab

func _ready() -> void:
    if self.tab_container != null:
        self.tab_changed.connect(self.tab_container.set_current_tab)
