class Post {
  final String id;
  final String title;
  final String content;
  final String? mediaUrl;
  final String authorName;
  final String? authorAvatarUrl;
  final String authorId;

  Post({
    required this.id, 
    required this.title, 
    required this.content,
    this.mediaUrl, 
    required this.authorName, 
    this.authorAvatarUrl, 
    required this.authorId,
  });

  factory Post.fromJson(Map<String, dynamic> json) {
    return Post(
      id: json['id'].toString(),
      title: json['title'] ?? '',
      content: json['content'] ?? '',
      mediaUrl: json['media_url'],
      authorName: json['profiles']?['username'] ?? 'Unknown',
      authorAvatarUrl: json['profiles']?['avatar_url'],
      authorId: json['author_id'] ?? '',
    );
  }

  // --- ADD THIS METHOD TO FIX THE RED SCREEN ERROR ---
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'content': content,
      'media_url': mediaUrl,
      'author_id': authorId,
    };
  }
}