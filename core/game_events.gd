extends Node
## Глобальная шина событий уровня игры (UI, забег, звук).
## Внимание: правила партии (on_move, on_capture, on_death, on_turn_start)
## живут в модели (core/), а не здесь — иначе ИИ на копии доски дёргал бы UI.

signal run_started
signal run_ended(victory: bool)
signal battle_started
signal battle_finished(won: bool)
signal money_changed(amount: int)
