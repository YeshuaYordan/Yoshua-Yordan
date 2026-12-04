extends RefCounted
## Original placeholder character (32 x 64 px), drawn in code.

static var _tex: Texture2D


static func texture() -> Texture2D:
	if _tex:
		return _tex
	var img := Image.create(32, 64, false, Image.FORMAT_RGBA8)
	var skin := Color(0.96, 0.78, 0.62)
	var hair := Color(0.3, 0.18, 0.1)
	var shirt := Color(0.15, 0.62, 0.62)
	var pants := Color(0.2, 0.25, 0.45)
	var shoe := Color(0.15, 0.12, 0.1)
	var outline := Color(0.1, 0.08, 0.08)
	# head
	img.fill_rect(Rect2i(7, 2, 18, 20), outline)
	img.fill_rect(Rect2i(8, 3, 16, 18), skin)
	img.fill_rect(Rect2i(8, 3, 16, 6), hair)
	img.fill_rect(Rect2i(8, 9, 3, 4), hair)
	img.fill_rect(Rect2i(16, 12, 2, 4), outline)   # eye
	img.fill_rect(Rect2i(21, 12, 2, 4), outline)   # eye
	img.fill_rect(Rect2i(18, 18, 4, 1), Color(0.7, 0.35, 0.3))  # mouth
	# body
	img.fill_rect(Rect2i(8, 22, 16, 20), outline)
	img.fill_rect(Rect2i(9, 23, 14, 18), shirt)
	img.fill_rect(Rect2i(9, 23, 14, 3), shirt.lightened(0.2))
	img.fill_rect(Rect2i(5, 24, 4, 14), outline)   # arm back
	img.fill_rect(Rect2i(6, 25, 2, 12), skin.darkened(0.1))
	img.fill_rect(Rect2i(23, 24, 4, 14), outline)  # arm front
	img.fill_rect(Rect2i(24, 25, 2, 12), skin)
	# legs
	img.fill_rect(Rect2i(9, 41, 14, 18), outline)
	img.fill_rect(Rect2i(10, 41, 5, 17), pants)
	img.fill_rect(Rect2i(17, 41, 5, 17), pants)
	img.fill_rect(Rect2i(8, 58, 8, 5), shoe)
	img.fill_rect(Rect2i(17, 58, 9, 5), shoe)
	_tex = ImageTexture.create_from_image(img)
	return _tex
