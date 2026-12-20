@tool
extends EditorPlugin

const MenuScene := preload("res://addons/kenyoni/pot_generation/menu.tscn")
const Utils := preload("res://addons/kenyoni/pot_generation/utils.gd")

const CFG_KEY_PATHS: String = "addons/kenyoni/pot_generation/paths"
## @deprecated: Use `CFG_KEY_PATHS` instead.
const LEGACY_CFG_KEY_PATHS: String = "plugins/kenyoni/pot_generation/paths"

var _menu: Control

func _get_plugin_name() -> String:
    return "POT Generation"

func _migrate_project_settings() -> void:
    # TODO: remove compatibility upgrade path later
    if !ProjectSettings.has_setting(LEGACY_CFG_KEY_PATHS):
        return
    if !ProjectSettings.has_setting(CFG_KEY_PATHS):
        ProjectSettings.set_setting(CFG_KEY_PATHS, ProjectSettings.get_setting(LEGACY_CFG_KEY_PATHS))
    ProjectSettings.set_as_internal(CFG_KEY_PATHS, true)
    ProjectSettings.set_setting(LEGACY_CFG_KEY_PATHS, null)

func _enable_plugin() -> void:
    self._migrate_project_settings()
    if ProjectSettings.has_setting(CFG_KEY_PATHS):
        ProjectSettings.set_as_internal(CFG_KEY_PATHS, true)
        return
    var paths: PackedStringArray = ProjectSettings.get_setting("internationalization/locale/translations_pot_files", PackedStringArray())
    var tr_paths: Array[PackedStringArray] = []
    for path: String in paths:
        tr_paths.push_back([path, ""])
    ProjectSettings.set_setting(CFG_KEY_PATHS, tr_paths)
    ProjectSettings.set_as_internal(CFG_KEY_PATHS, true)

func _enter_tree() -> void:
    self._migrate_project_settings()
    Utils._init()
    self._menu = MenuScene.instantiate()
    var proj_settings: Node = EditorInterface.get_base_control().find_child("*ProjectSettingsEditor*", true, false)
    var localization: Control = proj_settings.get_child(0).get_child(2)
    var localization_tabs: TabContainer = localization.get_child(0) as TabContainer
    localization_tabs.add_child(self._menu)
    localization_tabs.set_tab_title(localization_tabs.get_tab_count() - 1, tr("Template Generation"))
    # hide original POT Generation menu
    localization_tabs.set_tab_hidden(2, true)

func _exit_tree() -> void:
    self._menu.get_parent().set_tab_hidden(2, false)
    self._menu.get_parent().remove_child(self._menu)
    self._menu.free()
