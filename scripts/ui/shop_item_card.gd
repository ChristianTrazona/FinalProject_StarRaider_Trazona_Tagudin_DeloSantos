extends PanelContainer
class_name ShopItemCard

signal action_pressed
signal selected

@export_range(0.0, 100.0, 1.0) var tap_distance: float = 12.0

@onready var item_swatch: ColorRect = %ItemSwatch
@onready var name_label: Label = %NameLabel
@onready var state_tag: Label = %StateTag
@onready var desc_label: Label = %DescLabel
@onready var price_label: Label = %PriceLabel
@onready var progress_bar: ProgressBar = %ProgressBar
@onready var action_button: Button = %ActionButton
@onready var ship_icon: TextureRect = $Row/ItemIcon/ShipIcon

@export var available_card_style: StyleBoxFlat
@export var selected_card_style: StyleBoxFlat
@export var equipped_tag_style: StyleBox
@export var owned_tag_style: StyleBox
@export var locked_tag_style: StyleBox

var display_name: String = "Item Name"
var display_price: String = "0 stars"
var display_color: Color = Color("#f26b35")
var display_action: String = "Buy"
var disable_action: bool = false
var display_texture: Texture2D = null
var display_material: Material = null
var display_desc: String = ""
var rarity_color: Color = Color(0.28, 0.57, 0.79)
var display_state: String = "available"
var progress_value: float = -1.0
var is_selected: bool = false
var press_position: Vector2 = Vector2.ZERO


# This connects the card's buttons and tap detection.
func _ready() -> void:
	action_button.pressed.connect(_on_action_pressed)
	gui_input.connect(_on_gui_input)
	_refresh_card()


# This fills the scene-authored card with one catalog item's display values.
func set_item(
	item_name: String,
	price_text: String,
	icon_color: Color,
	action_text: String,
	action_disabled: bool
) -> void:
	display_name = item_name
	display_price = price_text
	display_color = icon_color
	display_action = action_text
	disable_action = action_disabled
	if is_node_ready():
		_refresh_card()


# This adds the description line and the rarity border color.
func set_details(description: String, border_color: Color) -> void:
	display_desc = description
	rarity_color = border_color
	if is_node_ready():
		_refresh_card()


# This sets the state tag: "equipped", "owned", "locked" or "available".
# Progress (0.0 to 1.0) shows a bar toward an item the player can't afford yet.
func set_state(state: String, progress: float = -1.0) -> void:
	display_state = state
	progress_value = progress
	if is_node_ready():
		_refresh_card()


# This highlights the card the player tapped to preview.
func set_selected(value: bool) -> void:
	is_selected = value
	if is_node_ready():
		_refresh_card()


# This shows a rocket picture (with its paint) instead of a plain color swatch.
func set_icon_texture(texture: Texture2D, paint_material: Material) -> void:
	display_texture = texture
	display_material = paint_material
	if is_node_ready():
		_refresh_card()


# This applies the stored item values to the card's scene-authored controls.
func _refresh_card() -> void:
	name_label.text = display_name
	price_label.text = display_price
	desc_label.text = display_desc
	desc_label.visible = display_desc != ""
	item_swatch.color = display_color
	if display_texture != null:
		item_swatch.color = Color(0.0, 0.0, 0.0, 0.3)
	ship_icon.texture = display_texture
	ship_icon.material = display_material
	ship_icon.visible = display_texture != null
	action_button.text = display_action
	action_button.disabled = disable_action
	_apply_state()
	_apply_border()


# This shows the state tag, progress bar, and dimming for locked items.
func _apply_state() -> void:
	var tag_style: StyleBox
	match display_state:
		"equipped":
			state_tag.text = "EQUIPPED"
			tag_style = equipped_tag_style
		"owned":
			state_tag.text = "OWNED"
			tag_style = owned_tag_style
		"locked":
			state_tag.text = "LOCKED"
			tag_style = locked_tag_style
	state_tag.visible = tag_style != null
	if state_tag.visible:
		state_tag.add_theme_stylebox_override("normal", tag_style)
	progress_bar.visible = display_state == "locked" and progress_value >= 0.0
	progress_bar.value = clampf(progress_value, 0.0, 1.0)
	modulate = Color(1, 1, 1, 0.65) if display_state == "locked" else Color.WHITE


# This draws a rarity-colored border; a tapped card gets a thicker, brighter one.
func _apply_border() -> void:
	var style := (selected_card_style if is_selected else available_card_style).duplicate() as StyleBoxFlat
	style.border_color = rarity_color if is_selected else rarity_color.darkened(0.25)
	add_theme_stylebox_override("panel", style)


# This tells the shop that the player pressed this card's action button.
func _on_action_pressed() -> void:
	action_pressed.emit()


# This counts a short press-and-release on the card as a tap (not a scroll drag).
func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.button_index != MOUSE_BUTTON_LEFT:
			return
		if mouse.pressed:
			press_position = mouse.global_position
		elif mouse.global_position.distance_to(press_position) < tap_distance:
			selected.emit()
