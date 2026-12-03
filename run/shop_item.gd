class_name ShopItem
extends RefCounted
## Товар магазина: фигура, заклинание, фигура с заклинанием или карточка статуса.

enum Kind { PIECE, SPELL, PIECE_SPELL, STATUS }

var kind: Kind
var piece: PieceData
var spell: SpellData
var status: StatusData
var sold: bool = false
## Уникальная фигура босса (дроп).
var is_drop: bool = false


static func make_piece(p: PieceData, s: SpellData = null) -> ShopItem:
	var item := ShopItem.new()
	item.kind = Kind.PIECE_SPELL if s != null else Kind.PIECE
	item.piece = p
	item.spell = s
	return item


static func make_spell(s: SpellData) -> ShopItem:
	var item := ShopItem.new()
	item.kind = Kind.SPELL
	item.spell = s
	return item


static func make_status(st: StatusData) -> ShopItem:
	var item := ShopItem.new()
	item.kind = Kind.STATUS
	item.status = st
	return item


## Цена = общая стоимость товара.
func price() -> int:
	match kind:
		Kind.SPELL:
			return spell.cost
		Kind.STATUS:
			return status.card_price()
		_:
			return piece.cost + (spell.cost if spell != null else 0)


func title() -> String:
	match kind:
		Kind.SPELL:
			return "Заклинание «%s»" % spell.display_name
		Kind.STATUS:
			return "Карточка «%s»" % status.display_name
		Kind.PIECE_SPELL:
			return "%s (%s)" % [piece.display_name, spell.display_name.to_lower()]
		_:
			return piece.display_name


func description() -> String:
	match kind:
		Kind.SPELL:
			return spell.description + "\nОдноразовая карточка: перетащите на фигуру без заклинания."
		Kind.STATUS:
			return status.description + "\nОдноразовая карточка: перетащите на фигуру без статуса. Если статус уже у другой фигуры — он перейдёт на новую."
		Kind.PIECE_SPELL:
			return piece.description + "\n" + spell.display_name + ": " + spell.description
		_:
			return piece.description


func icon() -> Texture2D:
	match kind:
		Kind.SPELL:
			return spell.icon
		Kind.STATUS:
			return status.icon
		_:
			return piece.get_texture(BoardState.PLAYER)
