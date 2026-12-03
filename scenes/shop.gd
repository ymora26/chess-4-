extends Control
## Магазин (заглушка этапа 1). Товары, переброс, продажа — этап 7.


func _ready() -> void:
	%MoneyLabel.text = "Монеты: %d" % RunState.money


func _on_next_pressed() -> void:
	RunState.advance_blind()
	Screens.go(self, Screens.ARMY_EDITOR)
