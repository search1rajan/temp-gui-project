import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_theme.dart';
import '../../controllers/buzz_controller.dart';
import '../../controllers/user_controller.dart';
import 'buzz_detail_screens.dart';

class BuzzFeedScreen extends StatefulWidget {
  const BuzzFeedScreen({super.key});

  @override
  State<BuzzFeedScreen> createState() => _BuzzFeedScreenState();
}

class _BuzzFeedScreenState extends State<BuzzFeedScreen> {
  final BuzzController _buzzController = BuzzController();
  final UserController _userController = UserController();
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _buzzController.addListener(_onChanged);
    ThemeController().addListener(_onChanged);
    _searchCtrl.addListener(() {
      setState(() => _searchQuery = _searchCtrl.text.trim().toLowerCase());
    });
  }

  @override
  void dispose() {
    _buzzController.removeListener(_onChanged);
    ThemeController().removeListener(_onChanged);
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  List<BuzzPost> get _filteredPosts {
    final all = _buzzController.posts;
    if (_searchQuery.isEmpty) return all;
    return all.where((p) {
      return p.content.toLowerCase().contains(_searchQuery) ||
          p.authorName.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  void _showCreatePostSheet() {
    final contentCtrl = TextEditingController();
    String selectedTag = '#EVLife';
    final tags = ['#EVLife', '#ChargingTip', '#HighwayReport', '#FastCharger', '#RangeTest'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + 20,
            ),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 16,
                        backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                        child: Text(
                          _userController.initials.isNotEmpty ? _userController.initials : 'EV',
                          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w800, fontSize: 12),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Share with Community',
                        style: TextStyle(color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                controller: contentCtrl,
                maxLines: 4,
                autofocus: true,
                style: TextStyle(color: AppColors.text, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Share real-world charging speed, station status, or an EV road trip tip...',
                  hintStyle: TextStyle(color: AppColors.secondaryText, fontSize: 13),
                  alignLabelWithHint: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.border)),
                  enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: AppColors.border)),
                ),
              ),
              const SizedBox(height: 14),
              Text('Topic Tag:', style: TextStyle(color: AppColors.secondaryText, fontSize: 12, fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: tags.map((t) {
                    final isSel = selectedTag == t;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(t, style: TextStyle(color: isSel ? Colors.white : AppColors.text, fontSize: 12)),
                        selected: isSel,
                        selectedColor: AppColors.primary,
                        onSelected: (s) => setSheet(() => selectedTag = t),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text('POST TO BUZZ FEED', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  onPressed: () {
                    final text = contentCtrl.text.trim();
                    if (text.isEmpty) return;
                    _buzzController.addPost(
                      authorName: _userController.username.isNotEmpty ? _userController.username : 'EV Commuter',
                      authorLogo: _userController.initials.isNotEmpty ? _userController.initials : 'EV',
                      content: '$text $selectedTag',
                    );
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Your post is now live on the ChargeNexx Buzz Feed!'),
                        backgroundColor: AppColors.success,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  void _showCommentsSheet(BuzzPost post) {
    final commentCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + MediaQuery.of(ctx).padding.bottom + 20,
            ),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(10)),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Comments (${post.comments.length})',
                    style: TextStyle(color: AppColors.text, fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: AppColors.secondaryText),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                constraints: const BoxConstraints(maxHeight: 220),
                child: post.comments.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Text(
                            'No comments yet. Be the first to join the conversation!',
                            style: TextStyle(color: AppColors.secondaryText, fontSize: 12.5),
                          ),
                        ),
                      )
                    : ListView.builder(
                        shrinkWrap: true,
                        itemCount: post.comments.length,
                        itemBuilder: (context, idx) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                                  child: Text(
                                    '${idx + 1}',
                                    style: TextStyle(color: AppColors.primary, fontSize: 10, fontWeight: FontWeight.w800),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    post.comments[idx],
                                    style: TextStyle(color: AppColors.text, fontSize: 12.5, height: 1.35),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: commentCtrl,
                      style: TextStyle(color: AppColors.text, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Add a helpful reply...',
                        hintStyle: TextStyle(color: AppColors.secondaryText, fontSize: 12.5),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.border)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.send_rounded),
                    color: AppColors.primary,
                    onPressed: () {
                      final text = commentCtrl.text.trim();
                      if (text.isEmpty) return;
                      _buzzController.addComment(post.id, text);
                      commentCtrl.clear();
                      setModal(() {});
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

  void _sharePost(BuzzPost post) {
    Clipboard.setData(ClipboardData(text: '${post.authorName} on ChargeNexx:\n\n"${post.content}"'));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Post copied to clipboard!'),
        backgroundColor: AppColors.cardElevated,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final posts = _filteredPosts;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.text, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('EV Community Buzz', style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_note_rounded, size: 26),
            color: AppColors.primary,
            onPressed: _showCreatePostSheet,
          ),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showCreatePostSheet,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_comment_rounded, color: Colors.white, size: 20),
        label: const Text('Share Tip', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Search Bar for community hub
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                child: TextField(
                  controller: _searchCtrl,
                  style: TextStyle(color: AppColors.text, fontSize: 14, fontWeight: FontWeight.w600),
                  cursorColor: AppColors.primary,
                  decoration: InputDecoration(
                    hintText: 'Search community tips & station alerts...',
                    hintStyle: TextStyle(color: AppColors.mutedText, fontSize: 13),
                    prefixIcon: Icon(Icons.search_rounded, color: AppColors.primary, size: 22),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear_rounded, color: AppColors.secondaryText, size: 18),
                            onPressed: () => _searchCtrl.clear(),
                          )
                        : null,
                    filled: false,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
            ),

            // Horizontal Categories list
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: SizedBox(
                height: 94,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _buildCategoryWidget('Top Rated Stations', Icons.star_rounded, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const TopRatedStationsScreen()),
                      );
                    }),
                    _buildCategoryWidget('Trips with Reviews', Icons.map_rounded, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const TripsReviewsScreen()),
                      );
                    }),
                    _buildCategoryWidget('Live Grid Updates', Icons.bolt_rounded, () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const LiveUpdatesScreen()),
                      );
                    }),
                  ],
                ),
              ),
            ),

            // Community Feed Scrollable
            Expanded(
              child: posts.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.forum_outlined, size: 48, color: AppColors.mutedText),
                          const SizedBox(height: 12),
                          Text(
                            _searchQuery.isNotEmpty
                                ? 'No posts matching "$_searchQuery"'
                                : 'No posts in community feed yet',
                            style: TextStyle(color: AppColors.secondaryText, fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4),
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        final post = posts[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 16),
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppColors.border),
                          ),
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Author header row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 18,
                                        backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                                        child: Text(
                                          post.authorLogo,
                                          style: TextStyle(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            post.authorName,
                                            style: TextStyle(color: AppColors.text, fontWeight: FontWeight.w700, fontSize: 14),
                                          ),
                                          Text(
                                            post.timeAgo,
                                            style: TextStyle(color: AppColors.secondaryText, fontSize: 11),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.more_horiz_rounded, color: AppColors.secondaryText, size: 20),
                                    onPressed: () => _sharePost(post),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Text content
                              Text(
                                post.content,
                                style: TextStyle(color: AppColors.text, fontSize: 14, height: 1.45),
                              ),
                              const SizedBox(height: 14),

                              // Media banner block
                              Container(
                                height: 140,
                                width: double.infinity,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(16),
                                  color: AppColors.surface,
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Stack(
                                  children: [
                                    Positioned.fill(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(16),
                                        child: Opacity(
                                          opacity: 0.25,
                                          child: Image.asset(
                                            post.imagePath,
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Positioned(
                                      bottom: 12,
                                      left: 12,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.7),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(color: AppColors.border),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(Icons.photo_camera_rounded, color: AppColors.primary, size: 14),
                                            const SizedBox(width: 6),
                                            Text(
                                              'Verified Station Update',
                                              style: TextStyle(color: AppColors.text, fontSize: 11, fontWeight: FontWeight.w700),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Actions Row (Like, Comment, Share)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      InkWell(
                                        onTap: () => _buzzController.toggleLike(post.id),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                          child: Row(
                                            children: [
                                              Icon(
                                                post.isLiked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                                                color: post.isLiked ? AppColors.error : AppColors.secondaryText,
                                                size: 19,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                '${post.likes}',
                                                style: TextStyle(
                                                  color: post.isLiked ? AppColors.error : AppColors.secondaryText,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 16),
                                      InkWell(
                                        onTap: () => _showCommentsSheet(post),
                                        borderRadius: BorderRadius.circular(8),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                                          child: Row(
                                            children: [
                                              Icon(Icons.chat_bubble_outline_rounded, color: AppColors.secondaryText, size: 18),
                                              const SizedBox(width: 6),
                                              Text('${post.comments.length}', style: TextStyle(color: AppColors.secondaryText, fontSize: 13, fontWeight: FontWeight.w600)),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.share_outlined, color: AppColors.secondaryText, size: 18),
                                    onPressed: () => _sharePost(post),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryWidget(String label, IconData icon, VoidCallback onTap) {
    return Container(
      width: 124,
      margin: const EdgeInsets.only(right: 10),
      child: Card(
        elevation: 0,
        color: Colors.transparent,
        margin: EdgeInsets.zero,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: AppColors.primary, size: 24),
                Text(
                  label,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
