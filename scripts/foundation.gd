extends Node2D

var cards : Array[Node2D] # All cards in this foundation
var suit := Utils.Suit.NONE # Suit of the foundation

# Add card to foundation. Will return false if not valid
func add_card(card: Node2D) -> bool:
	if not can_add_card(card):
		return false
	
	# First card in foundation -> set the suit and hode the border
	if cards.size() == 0:
		suit = card.suit
		$Image.hide()
	
	cards.append(card)
	card.position = position
	card.z_index = cards.size() # Ensure it's on top of the other cards
	
	return true

# Whether the given card can be placed in this foundation
func can_add_card(card: Node2D) -> bool:
	# No cards have yet been added to the foundation - must be an ace
	if cards.size() == 0:
		return card.value == 1
	
	# Must be same suit
	if suit != Utils.Suit.NONE and card.suit != suit:
		return false
	
	var top_card = cards[-1]
	# Must be exacctly one value higher than the current top card
	if card.value == top_card.value + 1:
		return true
	
	return false
