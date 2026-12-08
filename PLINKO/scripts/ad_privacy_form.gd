extends Control

const Eligibility = preload("res://scripts/teen_ad_eligibility.gd")

signal choice_submitted(market: String, attestation: Dictionary)
signal dismissed

var country: OptionButton
var month: LineEdit
var year: LineEdit
var status: Label
var confirm: Button
var skip: Button

func build(game_font: Font, current_market: String) -> void:
	position = Vector2(48, 240)
	size = Vector2(624, 800)
	z_index = 20
	var form_theme = Theme.new()
	form_theme.default_font = game_font
	form_theme.default_font_size = 29
	form_theme.set_color("font_color", "Label", Color("443b32"))
	theme = form_theme
	var panel = PanelContainer.new()
	var background = StyleBoxFlat.new()
	background.bg_color = Color("f9ecd5")
	background.border_color = Color("85684c")
	background.set_border_width_all(4)
	background.set_corner_radius_all(20)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		background.set_content_margin(side, 25)
	panel.add_theme_stylebox_override("panel", background)
	add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	var fields = VBoxContainer.new()
	fields.add_theme_constant_override("separation", 15)
	panel.add_child(fields)
	var title = _add_label(fields, "Age and country")
	title.add_theme_font_size_override("font_size", 39)
	_add_label(fields, "We use these details to choose your privacy settings. Your birth month and year stay on this device.")
	_add_label(fields, "Country you are in")
	country = OptionButton.new()
	country.custom_minimum_size.y = 58
	country.add_item("Choose your country")
	var markets = Eligibility.markets()
	for code in markets:
		country.add_item(markets[code])
		var index = country.item_count - 1
		country.set_item_metadata(index, code)
		if code == current_market:
			country.select(index)
	fields.add_child(country)
	var date_fields = HBoxContainer.new()
	date_fields.add_theme_constant_override("separation", 14)
	fields.add_child(date_fields)
	month = _number_field(date_fields, "Birth month", "MM", 2)
	year = _number_field(date_fields, "Birth year", "YYYY", 4)
	status = _add_label(fields, "")
	status.add_theme_color_override("font_color", Color("9c3c28"))
	confirm = _add_button(fields, "Save privacy settings")
	confirm.pressed.connect(_submit)
	skip = _add_button(fields, "Play without ads")
	skip.pressed.connect(func(): choice_submitted.emit("", {}))
	_add_button(fields, "Back").pressed.connect(func(): dismissed.emit())

func _add_label(parent: Container, value: String) -> Label:
	var label = Label.new()
	label.text = value
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func _add_button(parent: Container, value: String) -> Button:
	var button = Button.new()
	button.text = value
	button.custom_minimum_size.y = 62
	parent.add_child(button)
	return button

func _number_field(parent: Container, label: String, example: String, max_digits: int) -> LineEdit:
	var column = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(column)
	_add_label(column, label)
	var field = LineEdit.new()
	field.custom_minimum_size.y = 58
	field.placeholder_text = example
	field.max_length = max_digits
	field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	column.add_child(field)
	return field

func _submit() -> void:
	var selected_market = country.get_item_metadata(country.selected)
	if not selected_market is String:
		show_error("Choose the country you are in.")
		return
	if not month.text.is_valid_int() or year.text.length() != 4 or not year.text.is_valid_int():
		show_error("Enter your birth month and four-digit year.")
		return
	var selection = Eligibility.attest_birth_month(int(year.text), int(month.text))
	if selection.is_empty():
		show_error("Check your birth month and year.")
		return
	choice_submitted.emit(selected_market, selection)

func show_error(message: String) -> void:
	status.text = message

func show_saved() -> void:
	month.clear()
	year.clear()
	month.editable = false
	year.editable = false
	country.disabled = true
	confirm.disabled = true
	skip.disabled = true
	status.add_theme_color_override("font_color", Color("31584b"))
	status.text = "Saved. Reopen Sugarfall to apply your choices."
