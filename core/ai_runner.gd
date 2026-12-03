class_name AIRunner
extends RefCounted
## Запускает поиск хода ИИ, не замораживая игру.
## Десктоп: в отдельном потоке (WorkerThreadPool).
## Веб (или force_main_thread): по кускам в основном потоке, несколько мс за кадр.

var search: AISearch
var uses_thread := false
var _task_id := -1


func _init(board: BoardState, side: int, level: int, force_main_thread: bool = false) -> void:
	search = AISearch.new(board, side, AIParams.from_level(level))
	uses_thread = not force_main_thread and not OS.has_feature("web")
	search.begin()
	if not search.done and uses_thread:
		_task_id = WorkerThreadPool.add_task(search.run_to_end, false, "AI search")


## Вызывать каждый кадр. Возвращает true, когда ход найден (search.result).
func poll(frame_budget_ms: int = 8) -> bool:
	if _task_id != -1:
		if not WorkerThreadPool.is_task_completed(_task_id):
			return false
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1
		return true
	var t0 := Time.get_ticks_msec()
	while not search.done and Time.get_ticks_msec() - t0 < frame_budget_ms:
		search.step()
	return search.done


## Прервать (уход со сцены). Дожидается потока.
func cancel() -> void:
	search.cancelled = true
	if _task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_task_id)
		_task_id = -1


func stats_text() -> String:
	var s := search
	var text := ""
	if s.reason != "search":
		text = "ИИ (ум %d): %s" % [s.params.level, {"random": "случайный ход", "crowned": "берёт коронованного", "only": "единственный ход", "none": "нет ходов", "cancelled": "прерван"}.get(s.reason, s.reason)]
	else:
		text = "ИИ (ум %d): %d позиций, %d мс, глубина %d/%d%s" % [
			s.params.level, s.nodes, s.elapsed_ms, s.reached_depth, s.params.depth,
			"" if uses_thread else ", без потока"]
	if s.missed_win:
		text += " — проморгал победу!"
	return text
