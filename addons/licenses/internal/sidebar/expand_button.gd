@tool
extends Button

static var _gui_arrow_left: Texture2D = null

func _ready() -> void:
    if _gui_arrow_left == null:
        var image: Image = self.get_theme_icon(&"GuiOptionArrow", &"EditorIcons").get_image()
        image.rotate_90(CLOCKWISE)
        _gui_arrow_left = ImageTexture.create_from_image(image)
    self.add_theme_color_override(&"icon_hover_pressed_color", self.get_theme_color(&"icon_normal_color", &"Button"))
    self.add_theme_color_override(&"icon_pressed_color", self.get_theme_color(&"icon_normal_color", &"Button"))

    self._update_icon(self.button_pressed)
    self.toggled.connect(self._on_toggled)

func set_expanded(expanded: bool) -> void:
    self.set_pressed_no_signal(expanded)
    self._update_icon(expanded)

func _on_toggled(button_pressed_: bool) -> void:
    self._update_icon(button_pressed_)

func _update_icon(expanded: bool) -> void:
    if expanded:
        self.icon = self.get_theme_icon(&"GuiOptionArrow", &"EditorIcons")
    else:
        self.icon = _gui_arrow_left
