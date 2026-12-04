extends SceneTree
## Склеивает фигуры Гарика: обычная текстура фигуры (уменьшенная, внизу) + седок поверх.
## Седоки — art/source/garik_riders/*.svg (холст 512×512, их можно перерисовать).
## Запуск: godot --headless --path . -s res://tools/compose_garik.gd, затем --import.

const SIZE := 512
const PIECE := 384  # обычная фигура 256 → 384, прижата к низу по центру
const RIDERS := {
	"king": "garik",
	"knight": "ginger",
	"bishop": "girl",
}


func _init() -> void:
	for piece in RIDERS:
		var svg := FileAccess.get_file_as_string("res://art/source/garik_riders/%s.svg" % RIDERS[piece])
		var rider := Image.new()
		rider.load_svg_from_string(svg, 1.0)
		rider.convert(Image.FORMAT_RGBA8)
		for side in ["white", "black"]:
			var base := Image.load_from_file("res://art/pieces/%s_%s.png" % [piece, side])
			base.convert(Image.FORMAT_RGBA8)
			base.resize(PIECE, PIECE, Image.INTERPOLATE_LANCZOS)
			var out := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
			# Седок — сзади фигуры: выглядывает из-за неё, низ закрыт фигурой.
			out.blend_rect(rider, Rect2i(0, 0, SIZE, SIZE), Vector2i.ZERO)
			out.blend_rect(base, Rect2i(0, 0, PIECE, PIECE), Vector2i((SIZE - PIECE) / 2, SIZE - PIECE))
			var path := "res://art/pieces/garik_%s_%s.png" % [piece, side]
			out.save_png(path)
			print("saved ", path)
	quit()
