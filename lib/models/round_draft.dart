/// Raw bid and actual values for one player in one round.
///
/// Drafts are kept separate from [RoundEntry] so partially entered rounds can be
/// saved and restored without inventing scores for missing values.
class RoundDraft {
  final String bidText;
  final String actualText;

  const RoundDraft({this.bidText = '', this.actualText = ''});

  int? get bid => int.tryParse(bidText.trim());
  int? get actual => int.tryParse(actualText.trim());
}
