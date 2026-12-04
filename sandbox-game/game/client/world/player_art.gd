extends RefCounted
## Original placeholder character: 32 x 32 px = exactly 1 block. Drawn in code.
## To use your own art: replace texture() with load("res://art/player.png").

static var _tex: Texture2D


static func texture() -> Texture2D:
	if _tex:
		return _tex
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var skin := Color(0.96, 0.78, 0.62)
	var hair := Color(0.3, 0.18, 0.1)
	var shirt := Color(0.15, 0.62, 0.62)
	var pants := Color(0.2, 0.25, 0.45)
	var shoe := Color(0.15, 0.12, 0.1)
	var outline := Color(0.1, 0.08, 0.08)
	# head
	img.fill_rect(Rect2i(8, 1, 16, 15), outline)
	img.fill_rect(Rect2i(9, 2, 14, 13), skin)
	img.fill_rect(Rect2i(9, 2, 14, 4), hair)
	img.fill_rect(Rect2i(9, 6, 2, 3), hair)
	img.fill_rect(Rect2i(15, 8, 2, 3), outline)
	img.fill_rect(Rect2i(20, 8, 2, 3), outline)
	img.fill_rect(Rect2i(17, 12, 3, 1), Color(0.7, 0.35, 0.3))
	# body + arms
	img.fill_rect(Rect2i(9, 16, 14, 9), outline)
	img.fill_rect(Rect2i(10, 16, 12, 8), shirt)
	img.fill_rect(Rect2i(10, 16, 12, 2), shirt.lightened(0.2))
	img.fill_rect(Rect2i(6, 17, 3, 7), outline)
	img.fill_rect(Rect2i(7, 18, 1, 5), skin.darkened(0.1))
	img.fill_rect(Rect2i(23, 17, 3, 7), outline)
	img.fill_rect(Rect2i(24, 18, 1, 5), skin)
	# legs + shoes
	img.fill_rect(Rect2i(10, 25, 12, 4), outline)
	img.fill_rect(Rect2i(11, 25, 4, 4), pants)
	img.fill_rect(Rect2i(17, 25, 4, 4), pants)
	img.fill_rect(Rect2i(10, 29, 6, 3), shoe)
	img.fill_rect(Rect2i(17, 29, 7, 3), shoe)
	_tex = ImageTexture.create_from_image(img)
	return _tex
