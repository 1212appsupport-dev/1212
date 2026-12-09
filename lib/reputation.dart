import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionReview {
  const TransactionReview(
      {required this.id,
      required this.itemId,
      required this.conversationId,
      required this.authorUserId,
      required this.recipientUserId,
      required this.authorName,
      required this.rating,
      required this.note,
      this.createdAt,
      this.reply = '',
      this.commentHidden = false,
      this.hidden = false});
  final String id, itemId, conversationId, authorUserId, recipientUserId;
  final String authorName, note, reply;
  final int rating;
  final DateTime? createdAt;
  final bool hidden, commentHidden;

  factory TransactionReview.fromJson(String id, Map<String, dynamic> data) {
    final time = data['createdAt'];
    return TransactionReview(
        id: id,
        itemId: data['itemId'] as String,
        conversationId: data['conversationId'] as String,
        authorUserId: data['authorUserId'] as String,
        recipientUserId: data['recipientUserId'] as String,
        authorName: data['authorName'] as String? ?? '',
        rating: data['rating'] as int,
        note: data['note'] as String? ?? '',
        createdAt: time is Timestamp
            ? time.toDate()
            : time is String
                ? DateTime.tryParse(time)
                : null,
        reply: data['reply'] as String? ?? '',
        commentHidden: data['commentHidden'] == true,
        hidden: data['hidden'] == true);
  }
}

class UserReputation {
  UserReputation(
      {required Iterable<String> completedItemIds,
      required Iterable<TransactionReview> reviews})
      : completedItemIds = Set.unmodifiable(completedItemIds),
        reviews = List.unmodifiable(
            reviews.where((r) => !r.hidden && r.rating >= 0 && r.rating <= 5));
  final Set<String> completedItemIds;
  final List<TransactionReview> reviews;
  int get completedCount => completedItemIds.length;
  int get reviewCount => reviews.length;
  int get qualifyingCount =>
      reviews.where((r) => r.rating >= 4).map((r) => r.itemId).toSet().length;
  double? get average => reviews.isEmpty
      ? null
      : reviews.fold<int>(0, (total, r) => total + r.rating) / reviews.length;
  int starCount(int rating) => reviews.where((r) => r.rating == rating).length;
}
