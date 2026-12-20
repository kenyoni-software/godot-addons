@tool
extends EditorDock

const Explorer := preload("res://addons/icon_explorer/internal/ui/explorer/explorer.gd")
const IconDatabase := preload("res://addons/icon_explorer/internal/scripts/database.gd")

@export var _explorer: Explorer

var _db: IconDatabase
var _db_loaded: bool = false

func set_icon_db(db: IconDatabase) -> void:
    self._db = db
    self._explorer.set_icon_db(db)

func _init() -> void:
    self.available_layouts = EditorDock.DOCK_LAYOUT_ALL | EditorDock.DOCK_LAYOUT_MAIN_SCREEN
    self.closable = true
    self.default_slot = EditorDock.DOCK_SLOT_BOTTOM

func _ready() -> void:
    self.visibility_changed.connect(self._on_visibility_changed)

func _on_visibility_changed() -> void:
    if self.visible:
        if !self._db_loaded:
            self._db_loaded = true
            self._db.load()
        self._explorer.grab_focus()
