import 'package:flutter/material.dart';

class BuzzPost {
  final String id;
  final String authorName;
  final String authorLogo;
  final DateTime postedAt;
  final String content;
  final String imagePath;
  int likes;
  List<String> comments;
  bool isLiked;

  BuzzPost({
    required this.id,
    required this.authorName,
    required this.authorLogo,
    required this.postedAt,
    required this.content,
    required this.imagePath,
    required this.likes,
    required this.comments,
    this.isLiked = false,
  });

  String get timeAgo {
    final diff = DateTime.now().difference(postedAt);
    if (diff.inMinutes < 60) return '${diff.inMinutes} mins ago';
    if (diff.inHours < 24) return '${diff.inHours} hrs ago';
    return '${diff.inDays} days ago';
  }
}

class BuzzController extends ChangeNotifier {
  static final BuzzController _instance = BuzzController._internal();
  factory BuzzController() => _instance;
  BuzzController._internal();

  final List<BuzzPost> _posts = [
    BuzzPost(
      id: '1',
      authorName: 'Rahul Mehta',
      authorLogo: 'RM',
      postedAt: DateTime.now().subtract(const Duration(minutes: 8)),
      content: 'Just charged my Tata Nexon EV at the new 120kW hub in Sector 29. Went from 22% to 80% in just 28 minutes! Absolutely insane speed. #ChargeNexx #EVLife',
      imagePath: 'assets/logo.png',
      likes: 34,
      comments: [
        'Awesome speed! Was there any queue when you arrived?',
        'Charged there yesterday, the lounge with AC is super convenient.',
      ],
    ),
    BuzzPost(
      id: '2',
      authorName: 'Priya Sharma',
      authorLogo: 'PS',
      postedAt: DateTime.now().subtract(const Duration(hours: 2)),
      content: 'Delhi to Jaipur trip completed on my MG ZS EV with just one charging stop at Manesar. 18 mins DC fast charge was enough. Range anxiety is officially dead 🚗⚡',
      imagePath: 'assets/logo.png',
      likes: 89,
      comments: [
        'Great to know! Did you use the 60kW or 120kW gun?',
        'Planning same route this weekend, thanks for the confidence boost!',
      ],
    ),
    BuzzPost(
      id: '3',
      authorName: 'ChargeNexx Official',
      authorLogo: 'CN',
      postedAt: DateTime.now().subtract(const Duration(hours: 5)),
      content: '🎉 New 150kW ultra-fast charging station now LIVE at NH48 Dharuhera! 6 DC bays, 24/7 operations, café & restrooms on-site. Tap to navigate. #NewStation',
      imagePath: 'assets/logo.png',
      likes: 156,
      comments: [
        'Massive upgrade for highway commuters. Kudos team!',
      ],
    ),
    BuzzPost(
      id: '4',
      authorName: 'Amit Verma',
      authorLogo: 'AV',
      postedAt: DateTime.now().subtract(const Duration(hours: 11)),
      content: 'Pro tip: Always charge to 80% for daily use, save 100% for long trips. Your battery will thank you in 5 years. Sharing from 3 years of EV ownership experience 🔋',
      imagePath: 'assets/logo.png',
      likes: 212,
      comments: [
        '100% agreed, CC-CV tapering after 80% takes double the time anyway.',
      ],
    ),
    BuzzPost(
      id: '5',
      authorName: 'Neha Gupta',
      authorLogo: 'NG',
      postedAt: DateTime.now().subtract(const Duration(days: 1)),
      content: 'Bikanervala Sector 29 charger is the best in Gurgaon. Always clean, always available, staff is super helpful. 5 stars from me! ⭐⭐⭐⭐⭐',
      imagePath: 'assets/logo.png',
      likes: 67,
      comments: [
        'Plus you can grab breakfast while it tops up.',
      ],
    ),
  ];

  List<BuzzPost> get posts => List.unmodifiable(_posts);

  List<BuzzPost> getBuzzPosts() => List.unmodifiable(_posts);

  void toggleLike(String postId) {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx != -1) {
      final post = _posts[idx];
      if (post.isLiked) {
        post.likes--;
        post.isLiked = false;
      } else {
        post.likes++;
        post.isLiked = true;
      }
      notifyListeners();
    }
  }

  void addComment(String postId, String comment) {
    final idx = _posts.indexWhere((p) => p.id == postId);
    if (idx != -1 && comment.trim().isNotEmpty) {
      _posts[idx].comments.insert(0, comment.trim());
      notifyListeners();
    }
  }

  void addPost({
    required String authorName,
    required String authorLogo,
    required String content,
  }) {
    if (content.trim().isEmpty) return;
    final newPost = BuzzPost(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      authorName: authorName.isNotEmpty ? authorName : 'EV Enthusiast',
      authorLogo: authorLogo.isNotEmpty ? authorLogo : 'EV',
      postedAt: DateTime.now(),
      content: content.trim(),
      imagePath: 'assets/logo.png',
      likes: 1,
      comments: [],
      isLiked: true,
    );
    _posts.insert(0, newPost);
    notifyListeners();
  }
}
