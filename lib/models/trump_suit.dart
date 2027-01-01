/// Quick-pick trump values for the per-round trump note.
///
/// Notes are persisted as free text, so these labels double as the stored
/// value and older free-text notes stay readable.
enum TrumpSuit {
  hearts('Hearts', '♥', isRed: true),
  diamonds('Diamonds', '♦', isRed: true),
  clubs('Clubs', '♣'),
  spades('Spades', '♠'),
  none('No trump', '–');

  const TrumpSuit(this.label, this.symbol, {this.isRed = false});

  final String label;
  final String symbol;
  final bool isRed;

  /// Matches a stored note to a suit, ignoring case and surrounding spaces.
  static TrumpSuit? fromNote(String note) {
    final normalized = note.trim().toLowerCase();
    for (final suit in values) {
      if (suit.label.toLowerCase() == normalized) {
        return suit;
      }
    }
    return null;
  }
}
