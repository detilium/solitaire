extends Node2D

var suit := Utils.Suit.NONE
var value := -1

var pile_index := -1 # Index of the pile this card currently lies in
var foundation_index := -1 # Index of the foundation this card currently lies in

var is_stock := false # Whether this card is part of the stockpile
var is_flipped := false # Whether this card is flipped to show the value and suit

@onready var sprite := $Image

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	update_sprite()

# Flip the card, either showing the value and suit or the card back
func flip() -> void:
	is_flipped = !is_flipped
	update_sprite()

# Get other cards currently overlapping with this card
func get_overlapping_cards() -> Array[Node2D]:
	var result : Array[Node2D] = []
	var overlapping_areas = $Area2D.get_overlapping_areas()
	
	for area in overlapping_areas:
		if area.is_in_group("card"):
			var card = area.get_parent()
			result.append(card)
	
	return result

# Get foundations currently overlapping with this card
func get_overlapping_foundations() -> Array[Node2D]:
	var result : Array[Node2D] = []
	var overlapping_areas = $Area2D.get_overlapping_areas()
	
	for area in overlapping_areas:
		if area.is_in_group("foundation"):
			var card = area.get_parent()
			result.append(card)
	
	return result

# Update sprite texture
func update_sprite() -> void:
	if sprite:
		if suit == Utils.Suit.EMPTY:
			sprite.hide()
		else:
			sprite.texture = get_texture()

# Get the relevant texture for the card to display
func get_texture():
	# If not flipped, show back card
	if not is_flipped:
		return preload("res://art/cards/Back_Red.png")
	
	# Define apth and load card texture
	var res_path = "res://art/cards/{value}_{suit}.png".format({
		"value": value,
		"suit": Utils.get_suit_text(suit)
	})
	
	return load(res_path)
