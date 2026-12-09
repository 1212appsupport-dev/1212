/// Public totals only. Follow relationships remain in private account documents.
class SocialCounts {
  const SocialCounts({this.followers = 0, this.following = 0});
  final int followers, following;
  factory SocialCounts.fromJson(Map<String, dynamic> data) => SocialCounts(
      followers: data['followerCount'] is int && data['followerCount'] >= 0
          ? data['followerCount']
          : 0,
      following: data['followingCount'] is int && data['followingCount'] >= 0
          ? data['followingCount']
          : 0);
}
