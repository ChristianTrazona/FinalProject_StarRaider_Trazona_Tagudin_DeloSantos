extends PanelContainer
class_name StarPackCard

signal pack_pressed(pack_id: String, pack_name: String, stars: int, price: float)

@onready var pack_name_label: Label = %PackNameLabel
@onready var star_amount_label: Label = %StarAmountLabel
@onready var price_button: Button = %PriceButton

var pack_id: String = ""
var pack_name: String = ""
var star_count: int = 0
var pack_price: float = 0.0


# This connects the price button to this card's selected pack.
func _ready() -> void:
	price_button.pressed.connect(_on_price_pressed)
	_refresh_card()


# This fills the editor-authored pack card with one store catalog entry.
func set_pack(
	new_pack_id: String,
	new_pack_name: String,
	new_star_count: int,
	new_price: float
) -> void:
	pack_id = new_pack_id
	pack_name = new_pack_name
	star_count = new_star_count
	pack_price = new_price
	if is_node_ready():
		_refresh_card()


# This applies the stored pack data to the card's scene-authored controls.
func _refresh_card() -> void:
	pack_name_label.text = pack_name
	star_amount_label.text = "%d stars" % star_count
	price_button.text = "$%.2f" % pack_price


# This reports that the price button was pressed for this star pack.
func _on_price_pressed() -> void:
	pack_pressed.emit(pack_id, pack_name, star_count, pack_price)
