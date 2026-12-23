extends GutTest


func test_text_contrast() -> void:
	for bg: Color in [Ui.BG, Ui.PANEL, Ui.PANEL_HI, Ui.ENEMY_PLATE]:
		assert_gt(Ui.contrast(Ui.TEXT, bg), 4.5)
		assert_gt(Ui.contrast(Ui.GOLD, bg), 4.5)
	for bg: Color in [Ui.BG, Ui.PANEL]:
		assert_gt(Ui.contrast(Ui.MUTED, bg), 4.5)
		assert_gt(Ui.contrast(Ui.BAD, bg), 4.5)
		assert_gt(Ui.contrast(Ui.GOOD, bg), 4.5)


func test_button_ink_contrast() -> void:
	assert_gt(Ui.contrast(Ui.ON_ACCENT, Ui.ENEMY), 4.5)
	assert_gt(Ui.contrast(Ui.ON_ACCENT, Ui.GOLD), 4.5)
	assert_gt(Ui.contrast(Ui.ON_ACCENT, Ui.ALLY), 4.5)


func test_status_colours_stand_out() -> void:
	for c: Color in [Ui.ALLY, Ui.ENEMY, Ui.GOOD, Ui.BAD]:
		assert_gt(Ui.contrast(c, Ui.PANEL_HI), 3.0)


func test_sizes() -> void:
	assert_true(Ui.MIN_TOUCH >= 144)
	assert_true(Ui.BUTTON_H >= Ui.MIN_TOUCH)
	assert_true(Ui.FONT_CAPTION >= 36)


func test_safe_insets_scale_to_the_canvas() -> void:
	var canvas: Vector2 = Vector2(1080, 2400)
	var got: Vector4 = Ui.insets_from(Rect2i(0, 50, 720, 1510), Vector2i(720, 1600), canvas)
	assert_almost_eq(got, Vector4(0, 75, 0, 60), Vector4.ONE * 0.01)
	assert_eq(Ui.insets_from(Rect2i(), Vector2i(720, 1600), canvas), Vector4.ZERO)
	assert_eq(Ui.insets_from(Rect2i(0, 0, 720, 1600), Vector2i(720, 1600), canvas), Vector4.ZERO)
