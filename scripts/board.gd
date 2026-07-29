extends Node2D

const SHUFFLE_SOUNDS : Array[AudioStream] = [
	preload("res://sound/sfx/shuffle_01.ogg"),
	preload("res://sound/sfx/shuffle_02.ogg"),
	preload("res://sound/sfx/shuffle_03.ogg"),
	preload("res://sound/sfx/shuffle_04.ogg")
]

const SELECT_CARD_SOUND : AudioStream = preload("res://sound/sfx/card.mp3")

const COLLISION_MASK_CARD = 1

const SCREEN_PADDING = Vector2(300, 325) # Padding of the board within the viewport
const PILE_SPACING = 30 # Horixontal spacing between piles
const CARD_SPACING = 50 # Vertical spacing between cards in the same pile
const CARD_WIDTH = 200
const NO_OF_PILES = 7

var screen_size
var has_won := false

var deck : Array[Node2D]
var piles : Array
var foundations : Array[Node2D]

var selected_card : Node2D # Card currently selected and dragged around
var previous_positions : Array # Original position of cards prior to moving

signal on_win

# Called once when the node is ready
func _init():
	for i in range(NO_OF_PILES):
		piles.append([])

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	screen_size = get_viewport_rect().size
	
	initialize_deck()
	deal_cards()
	place_stock_pile()
	initialize_foundations()

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	if selected_card:
		var mouse_pos = get_global_mouse_position()
		selected_card.position = mouse_pos

# Called whenever an input occurs
func _input(event) -> void:
	# Game has ended - ignore LMB clicks
	if has_won:
		return
	
	if Input.is_action_just_pressed("left_click"):
		# If the LMB was just clicked
		handle_click()
	elif event is InputEventMouseMotion and selected_card:
		# If we're dragging a card or a card set
		move_cards()
	elif Input.is_action_just_released("left_click") and selected_card:
		# If we've been dragging a card or a card set, and we let go of the LMB
		if !drop_card():
			reset_cards()
		
		selected_card = null

# Initialize the card deck and shuffle
func initialize_deck() -> void:
	for suit in range(1, 5):
		for value in range(1, 14):
			var card = preload("res://scenes/card.tscn").instantiate()
			card.value = value
			card.suit = suit as Utils.Suit
			deck.append(card)
	seed(1)
	deck.shuffle()

# Build piles
func deal_cards() -> void:
	for i in NO_OF_PILES:
		var pile = piles[i]
		
		# Add "empty" card as a hack to detect empty piles
		var empty_card = get_empty_card()
		empty_card.pile_index = i
		empty_card.position = get_card_position(i, 0)
		pile.append(empty_card)
		add_child(empty_card)
		
		# i + 1 to ensure pile 0 gets 1 card, pile 1 gets 2 card, pile 3 gets 4 cards, etc.
		for j in range(0, i + 1):
			var card = deck.pop_back()
			card.z_index = j + 1 # Add 1 because of "empty" cards with has z_index "0"
			card.pile_index = i
			card.position = get_card_position(i, j)
			
			# If j equals i it's the last card in the pile and therefore should be flipped
			if j == i:
				card.flip()
			
			pile.append(card)
			add_child(card)

# Instantiate an "empty" card (used as a hack to detect an empty pile)
func get_empty_card():
	var card = preload("res://scenes/card.tscn").instantiate()
	card.value = -1
	card.suit = Utils.Suit.EMPTY
	#card.flip()
	
	return card

# Place the stockpile and initialize the waste pile with the last card fro the deck
func place_stock_pile() -> void:
	for i in range(len(deck) - 1):
		var card = deck[i]
		card.is_stock = true
		card.position = get_stock_position(false)
		add_child(card)
	
	var last_card = deck[-1]
	last_card.is_stock = false
	last_card.flip()
	last_card.position = get_stock_position(true)
	add_child(last_card)

# Instantiate and place the foundations
func initialize_foundations() -> void:
	for i in range(0, 4):
		var foundation = preload("res://scenes/foundation.tscn").instantiate()
		foundation.position = get_foundation_position(i)
		foundations.append(foundation)
		add_child(foundation)

# Handle LMB input
func handle_click() -> void:
	var card = raycast_check_for_card()
	if not card:
		return
	
	# Can't select card from foundation
	if card.foundation_index != -1:
		return
	
	# Click on flipped card
	if card.is_flipped:
		select_cards(card)
		return
	
	# Click on stockpile
	if card.is_stock:
		update_waste_top()
		play_shuffle_sfx()

# Try select card based on LMB-click
func select_cards(card: Node2D) -> void:	
	if card and card.is_flipped:
		selected_card = card
		remember_card_position() # Save the original position of the card(s) prior to movement so we can reset later if the player performs andi nvalid move
		play_card_sfx()

# Move the currently selected card(s)
func move_cards() -> void:
	if not selected_card:
		return
	
	# If selected card comes from the waste pile
	if selected_card.pile_index == -1:
		selected_card.position = get_global_mouse_position()
		selected_card.z_index = 100 # Ensure this card is rendered above the rest
		return
	
	# If the selected card comes from a pile, we may need to move multiple cards
	if selected_card.pile_index >= 0:
		var pile = piles[selected_card.pile_index]
		var selected_card_index = pile.find(selected_card)
		
		# If we haven't selected the very top card from the pile, we need to move several cards
		if len(pile) > selected_card_index:
			var cards_to_move = pile.slice(selected_card_index, len(pile))
			for i in range(len(cards_to_move)):
				var card = cards_to_move[i]
				card.position = get_global_mouse_position()
				card.position.y += CARD_SPACING * i
				card.z_index = 100 + i # Ensure this card is rendered above the rest

# Try drop card
func drop_card() -> bool:
	# If overlapping with a foundation
	var overlapping_foundations = selected_card.get_overlapping_foundations()
	if overlapping_foundations.size() > 0:
		for foundation in overlapping_foundations:
			if is_valid_foundation_move(foundation):
				move_to_foundation(foundation)
				play_card_sfx()
				return true
	
	# If overlapping with another other cards in a pile
	var overlapping_cards = selected_card.get_overlapping_cards()
	if overlapping_cards.size() > 0:
		for card in overlapping_cards:
			if is_valid_pile_move(card):
				move_to_new_pile(card)
				play_card_sfx()
				return true
	
	return false

# Reset dragged card(s) to pre-drag positions
func reset_cards() -> void:
	# If the selected card came from the waste pile
	if selected_card.pile_index == -1:
		selected_card.position = previous_positions[0]['position']
		selected_card.z_index = 1
	
	# If the selected card came from a pile, and we potentially could be moving several cards
	else:
		var pile = piles[selected_card.pile_index]
		var selected_card_index = pile.find(selected_card)
		
		var cards_to_reset = pile.slice(selected_card_index, len(pile))
		
		# Reset card position and z-index
		for i in range(len(previous_positions)):
			var card = cards_to_reset[i]
			card.position = previous_positions[i]['position']
			card.z_index = pile[selected_card_index - 1].z_index + i + 1
	previous_positions = []

# Flip the top card from the stockpile to the wate pile
func update_waste_top() -> void:
	# Move the current top card in waste pile to the back on the stockpile
	var current_waste_top = deck.pop_back()
	current_waste_top.flip()
	current_waste_top.is_stock = true
	current_waste_top.position = get_stock_position(false)
	
	deck.insert(0, current_waste_top)
	
	# Show the next card from the stockpile
	if len(deck) > 1:
		var new_card = deck[-1]
		new_card.is_stock = false
		new_card.flip()
		new_card.position = get_stock_position(true)

# Get card under cursor if any
func raycast_check_for_card() -> Node2D:
	var space_state = get_world_2d().direct_space_state
	
	var parameters = PhysicsPointQueryParameters2D.new()
	parameters.canvas_instance_id = get_canvas_layer_node().get_instance_id()
	parameters.position = get_global_mouse_position()
	parameters.collide_with_areas = true
	parameters.collision_mask = COLLISION_MASK_CARD
	
	var result = space_state.intersect_point(parameters)
	
	if result.size() > 0:
		return get_top_card(result)
	
	return null

# Get the card with the highest Z index
func get_top_card(cards) -> Node2D:
	var highest_z = cards[0].collider.get_parent().z_index
	var highest_card = cards[0].collider.get_parent()
	
	for card in cards:
		var current_card_z = card.collider.get_parent().z_index
		if current_card_z > highest_z:
			highest_z = current_card_z
			highest_card = card.collider.get_parent()
	
	return highest_card

# Save card position(s) before moving, for resetting later if the player makes an invalid move
func remember_card_position() -> void:
	previous_positions = []
	
	# If the selected card comes from the waste pile
	if selected_card.pile_index == -1:
		previous_positions.append({
			"position": selected_card.position
		})
		return
	
	# If the selected card comes from a pile, we potentially need to store multiple positions
	# in case the selected card is not the topmost card from the pile
	var pile = piles[selected_card.pile_index]
	var selected_card_index = pile.find(selected_card)
	
	# If this isn't the topmost card from the pile, we need to save all following cards previous positions
	if len(pile) > selected_card_index:
		var cards_to_move = pile.slice(selected_card_index, len(pile))
		for card in cards_to_move:
			previous_positions.append({
				"position": card.position
			})

# Whether moving the selected card(s) to the pile of the given card is a valid move
func is_valid_pile_move(card: Node2D) -> bool:
	# If attempting to move the card(s) to the stock or waste pile, or the same pile as from which it originated
	if card.pile_index == null or selected_card.pile_index == card.pile_index:
		return false
	
	var pile = piles[card.pile_index]
	# Drop on "empty" card
	if len(pile) == 1 and card.suit == Utils.Suit.EMPTY:
		return true
	
	# We can't move the card(s) onto an unflipped card
	if not card.is_flipped:
		return false
	
	var topmost_pile_card = pile[-1]
	# If the value of the topmost card is exactly one higher than the selected cards value
	# and opposite coloured suit, the move is valid
	if selected_card.value == topmost_pile_card.value - 1 and selected_card.suit % 2 != topmost_pile_card.suit % 2:
		return true
	
	return false

# Move the selected card(s) to the pile of the given card
func move_to_new_pile(overlapping_card: Node2D) -> void:
	# If we're currently moving card(s) from a previous pile
	if selected_card.pile_index != -1:
		# Get current pile information
		var current_pile = piles[selected_card.pile_index]
		var selected_card_index = current_pile.find(selected_card)
		
		# Get new pile information from the given overlapping card
		var new_pile_index = overlapping_card.pile_index
		var new_pile = piles[new_pile_index]
		
		# Move card(s) to the new pile
		var cards_to_move = current_pile.slice(selected_card_index, len(current_pile))
		for i in range(len(cards_to_move)):
			var card = cards_to_move[i]
			card.position = get_card_position(new_pile_index, len(new_pile) - 1)
			card.z_index = new_pile[-1].z_index + 1
			card.pile_index = new_pile_index
			new_pile.append(card)
		
		# Remove cards from the current pile
		for i in range(len(cards_to_move)):
			current_pile.pop_back()
		
		# If we have more cards in the pile we're moving from, ensure the last card is flipped
		# (we're using > 1 because of "empty" cards)
		if len(current_pile) > 1:
			var topmost_pile_card = current_pile.back()
			if not topmost_pile_card.is_flipped:
				topmost_pile_card.flip()
	
	# If we're currently moving card(s) from the waste pile
	elif selected_card.pile_index == -1:
		var new_pile_index = overlapping_card.pile_index
		var new_pile = piles[new_pile_index]
		
		# Remove card from the stockpile
		var card = deck.pop_back()
		
		card.is_stock = false
		card.position = get_card_position(new_pile_index, len(new_pile) - 1)
		card.z_index = new_pile[-1].z_index + 1
		card.pile_index = new_pile_index
		new_pile.append(card)
		
		if len(deck) > 1:
			var card_on_stock = deck[-1]
			card_on_stock.is_stock = false
			card_on_stock.flip()
			card_on_stock.position = get_stock_position(true)
	
	previous_positions = []
	check_win()

# Whther moving the selected card(s) to the given foundation is a valid move
func is_valid_foundation_move(foundation: Node2D) -> bool:
	# If this is a card from the waste pile
	if selected_card.pile_index == -1:
		return foundation.can_add_card(selected_card)
	
	# Otherwise we're moving card(s) from piles
	var pile = piles[selected_card.pile_index]
	var selected_card_index = pile.find(selected_card)
	
	# When moving multiple cards we can drop into a foundation
	if len(pile) > selected_card_index + 1:
		return false
	
	return foundation.can_add_card(selected_card)

# Move the selected card to the given foundation
func move_to_foundation(foundation: Node2D) -> void:
	var foundation_index = foundations.find(foundation)	
	
	# If card was moved from the waste pile
	if selected_card.pile_index == -1:
		var card = deck.pop_back()
		foundation.add_card(card)
		card.foundation_index = foundation_index
		
		if len(deck) > 1:
			var card_on_stock = deck[-1]
			card_on_stock.is_stock = false
			card_on_stock.flip()
			card_on_stock.position = get_stock_position(true)
	
	# Otherwise, the card was moved from a pile
	else:
		var pile = piles[selected_card.pile_index]
		
		# Remvoe card from current pile
		var card = pile.pop_back()
		
		# Add card to foundation
		foundation.add_card(card)
		card.pile_index = -1
		card.foundation_index = foundation_index
	
		# If we have more cards in the pile we're moving from, ensure the last card is flipped
		# (we're using > 1 because of "empty" cards)
		if len(pile) > 1:
			var last_pile_card = pile.back()
			if not last_pile_card.is_flipped:
				last_pile_card.flip()
	
	# Check if the player has won
	check_win()

# Check win condition
func check_win() -> void:
	# If any of the foundations has less than 13 cards (all of a suit), we're not done
	for foundation in foundations:
		if foundation.cards.size() < 13:
			return
	
	# The player has won - emit signal
	has_won = true
	on_win.emit()

# Play card SFX
func play_card_sfx() -> void:
	Audio.play_stream(SELECT_CARD_SOUND)

# Play card SFX
func play_shuffle_sfx() -> void:
	var stream = SHUFFLE_SOUNDS.pick_random()
	Audio.play_stream(stream)

# Get card position given the pile index and the card index of that pile
func get_card_position(pile_index: int, card_index: int) -> Vector2:
	var x = get_column_x(pile_index)
	var y = (SCREEN_PADDING.y * 2 + PILE_SPACING) + card_index * CARD_SPACING
	
	return Vector2(x, y)

# Get stock position
func get_stock_position(is_waste: bool) -> Vector2:
	var stock_index = 1 if is_waste else 0
	var x = get_column_x(stock_index)
	var y = SCREEN_PADDING.y
	
	return Vector2(x, y)

# Get foundation position
func get_foundation_position(foundation_index) -> Vector2:
	var column_index = foundation_index + 3
	var x = get_column_x(column_index)
	var y = SCREEN_PADDING.y
	
	return Vector2(x, y)

# Get X position considering the given column index
func get_column_x(column_index: int) -> float:
	var board_width = CARD_WIDTH * NO_OF_PILES
	board_width += PILE_SPACING * (NO_OF_PILES - 1)
	
	var board_start_x = (screen_size.x - board_width) / 2.0
	
	return board_start_x + CARD_WIDTH / 2.0 + column_index * (CARD_WIDTH + PILE_SPACING)
