extends Control
## Экран партии (заглушка этапа 1). Доска и фигуры — этап 3.
## Кнопки «Победа/Поражение» — отладочные, уберём, когда появится настоящая партия.


func _ready() -> void:
	%StageLabel.text = RunState.stage_title()
	GameEvents.battle_started.emit()


func _finish(won: bool) -> void:
	RunState.report_battle_result(won)
	Screens.go(self, Screens.RESULT)


func _on_debug_win_pressed() -> void:
	_finish(true)


func _on_debug_lose_pressed() -> void:
	_finish(false)
