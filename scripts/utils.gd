extends Node

enum Suit {
	NONE = 0,
	HEARTS = 1,
	SPADES = 2,
	DIAMONDS = 3,
	CLUBS = 4,
	EMPTY = 5
}

# Get string representation of a given suit
func get_suit_text(suit: Suit) -> String:
	match suit:
		Suit.HEARTS: return "Hearts"
		Suit.SPADES: return "Spades"
		Suit.DIAMONDS: return "Diamonds"
		Suit.CLUBS: return "Clubs"
		_: return ""
