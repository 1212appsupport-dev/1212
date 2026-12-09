class PendingCirclePhotos {
  const PendingCirclePhotos(
      {required this.id,
      required this.circleId,
      required this.senderUid,
      required this.text,
      required this.paths});
  final String id, circleId, senderUid, text;
  final List<String> paths;
  Map<String, dynamic> toJson() => {
        'id': id,
        'circleId': circleId,
        'senderUid': senderUid,
        'text': text,
        'paths': paths
      };
  factory PendingCirclePhotos.fromJson(Map<String, dynamic> data) =>
      PendingCirclePhotos(
          id: data['id'] as String,
          circleId: data['circleId'] as String,
          senderUid: data['senderUid'] as String,
          text: data['text'] as String,
          paths: List<String>.from(data['paths']));
}

bool validCirclePhotoPath(
    String path, String circleId, String uid, String messageId) {
  final parts = path.split('/');
  return parts.length == 5 &&
      parts[0] == 'circle_photos' &&
      parts[1] == uid &&
      parts[2] == circleId &&
      parts[3] == messageId &&
      RegExp(r'^[a-f0-9]{64}\.jpg$').hasMatch(parts[4]);
}
