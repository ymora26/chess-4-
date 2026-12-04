class_name AnteTheme
## Цвет экрана боя по анте: 1 — синий, 2 — зелёный, 3 — красный.
## Фон, каменная плита, медальон и свиток перекрашиваются шейдером tint.gdshader (светотень сохраняется), клетки доски — свои цвета.

const TINT_SHADER := preload("res://ui/tint.gdshader")

const THEMES := {
	1: {tint = Color(0.30, 0.50, 1.00), light = Color(0.84, 0.89, 0.96), dark = Color(0.38, 0.50, 0.70)},
	2: {tint = Color(0.35, 0.85, 0.40), light = Color(0.87, 0.93, 0.81), dark = Color(0.42, 0.60, 0.38)},
	3: {tint = Color(1.00, 0.32, 0.28), light = Color(0.96, 0.86, 0.81), dark = Color(0.68, 0.33, 0.29)},
}

## Свой фон у каждого анте (пути; нет в списке — общий фон подземелья из сцены). Шейдер действует и на него.
const BACKGROUNDS := {
	1: "res://art/ui/battle/background_ante1.webp",
	2: "res://art/ui/battle/background_ante2.png",
	3: "res://art/ui/battle/background_ante3.png",
}
## Пиксельные фоны: растягиваются без сглаживания, чтобы пиксели оставались чёткими.
const PIXEL_BACKGROUNDS := [3]

## Сила перекраски фона и плиты.
const BACKGROUND_AMOUNT := 0.55
const SLAB_AMOUNT := 0.45
## Свиток слабее, чтобы текст оставался читаемым.
const PARCHMENT_AMOUNT := 0.35
const MEDALLION_AMOUNT := 0.45
## Деревянные кнопки на экране боя («В меню»): перекрашиваются вместе с плитой.
const BUTTON_AMOUNT := 0.5


static func of(ante: int) -> Dictionary:
	return THEMES[clampi(ante, 1, 3)]


static func material(ante: int, amount: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TINT_SHADER
	m.set_shader_parameter("tint", of(ante).tint)
	m.set_shader_parameter("amount", amount)
	return m


## Фон анте или null (тогда остаётся фон из сцены).
static func background(ante: int) -> Texture2D:
	var path: String = BACKGROUNDS.get(clampi(ante, 1, 3), "")
	return load(path) if path != "" else null


## Одеть фон экрана в цвета анте: своя картинка анте (если есть), пиксельный фильтр, перекраска.
static func dress_background(rect: TextureRect, ante: int) -> void:
	var bg := background(ante)
	if bg != null:
		rect.texture = bg
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST if clampi(ante, 1, 3) in PIXEL_BACKGROUNDS else CanvasItem.TEXTURE_FILTER_PARENT_NODE
	rect.material = material(ante, BACKGROUND_AMOUNT)
