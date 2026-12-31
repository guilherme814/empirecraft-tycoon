class_name ThumbsKey
extends RefCounted
## Chave das miniaturas (item + cor). Igual à de `ItemThumbs.key_of`, mantida aqui para a interface não depender do 3D.

static func of(item_id: String, color: String) -> String:
	return item_id + "|" + color
