@tool
extends LineEdit

signal text_changed_debounced(new_text: String)

const DEBOUNCE_SECONDS: float = 0.2

var _debounce_timer: Timer = null

func _ready() -> void:
    self._debounce_timer = Timer.new()
    self._debounce_timer.one_shot = true
    self._debounce_timer.wait_time = DEBOUNCE_SECONDS
    self._debounce_timer.timeout.connect(self._on_debounce_timeout)
    self.add_child(self._debounce_timer)
    self.text_changed.connect(self._on_text_changed)
    self.text_submitted.connect(self._on_text_submitted)

func _on_text_submitted(_new_text: String) -> void:
    self.release_focus()

func _on_text_changed(_new_text: String) -> void:
    if self._debounce_timer == null:
        return
    self._debounce_timer.start()

func _on_debounce_timeout() -> void:
    self.text_changed_debounced.emit(self.text)

func reset_text(new_text: String = "") -> void:
    if self._debounce_timer != null:
        self._debounce_timer.stop()
    self.set_block_signals(true)
    self.text = new_text
    self.set_block_signals(false)
