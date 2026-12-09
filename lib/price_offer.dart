enum PriceOfferStatus { pending, accepted, declined, cancelled }

enum PriceOfferAction { make, asking, counter, accept, decline, cancel }

/// Prices use integer cents so neither parsing nor negotiation rounds money.
class PriceOffer {
  const PriceOffer(
      {required this.amountCents,
      required this.proposerUserId,
      required this.revision,
      this.status = PriceOfferStatus.pending});
  final int amountCents, revision;
  final String proposerUserId;
  final PriceOfferStatus status;
  Map<String, Object> toJson() => {
        'amountCents': amountCents,
        'proposerUserId': proposerUserId,
        'revision': revision,
        'status': status.name
      };
  factory PriceOffer.fromJson(Map<String, dynamic> json) => PriceOffer(
      amountCents: json['amountCents'] as int,
      proposerUserId: json['proposerUserId'] as String,
      revision: json['revision'] as int,
      status: PriceOfferStatus.values.byName(json['status'] as String));
}

int? parseOfferCents(String value) {
  final text = value.trim();
  if (!RegExp(r'^\d{1,7}(?:\.\d{1,2})?$').hasMatch(text)) return null;
  final parts = text.split('.');
  final cents = int.parse(parts[0]) * 100 +
      (parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0);
  return cents > 0 && cents <= 100000000 ? cents : null;
}

String offerMoney(int cents) => 'HK\$${cents ~/ 100}'
    '${cents % 100 == 0 ? '' : '.${(cents % 100).toString().padLeft(2, '0')}'}';

PriceOffer nextPriceOffer(
    {required PriceOffer? current,
    required PriceOfferAction action,
    required String userId,
    required String buyerId,
    required String sellerId,
    required int askingCents,
    required bool available,
    bool completed = false,
    bool isSwap = false,
    int? amountCents}) {
  if (completed ||
      isSwap ||
      buyerId == sellerId ||
      ![buyerId, sellerId].contains(userId) ||
      askingCents <= 0) {
    throw StateError('Not an open sale');
  }
  if (action == PriceOfferAction.asking && amountCents != askingCents) {
    throw StateError('Listed price changed');
  }
  final revision = (current?.revision ?? 0) + 1;
  if (action == PriceOfferAction.make ||
      action == PriceOfferAction.asking ||
      action == PriceOfferAction.counter) {
    final starting = current == null ||
        [PriceOfferStatus.declined, PriceOfferStatus.cancelled]
            .contains(current.status);
    final counter = current?.status == PriceOfferStatus.pending &&
        current!.proposerUserId != userId;
    if (!available ||
        (action == PriceOfferAction.counter
            ? !counter
            : (!starting || userId != buyerId))) {
      throw StateError('Offer changed');
    }
    final cents = action == PriceOfferAction.asking ? askingCents : amountCents;
    if (cents == null ||
        cents <= 0 ||
        cents > askingCents ||
        cents > 100000000 ||
        (action == PriceOfferAction.counter && cents == current!.amountCents)) {
      throw ArgumentError('Invalid offer amount');
    }
    return PriceOffer(
        amountCents: cents, proposerUserId: userId, revision: revision);
  }
  if (current == null) throw StateError('No offer');
  final cancelling = action == PriceOfferAction.cancel &&
      ((current.status == PriceOfferStatus.pending &&
              current.proposerUserId == userId) ||
          current.status == PriceOfferStatus.accepted);
  final responding = current.status == PriceOfferStatus.pending &&
      current.proposerUserId != userId &&
      [PriceOfferAction.accept, PriceOfferAction.decline].contains(action);
  if (!cancelling && !responding ||
      (action == PriceOfferAction.accept && !available)) {
    throw StateError('Offer changed');
  }
  return PriceOffer(
      amountCents: current.amountCents,
      proposerUserId: current.proposerUserId,
      revision: revision,
      status: switch (action) {
        PriceOfferAction.accept => PriceOfferStatus.accepted,
        PriceOfferAction.decline => PriceOfferStatus.declined,
        _ => PriceOfferStatus.cancelled,
      });
}
