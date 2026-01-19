// lib/social/screens/post_detail_screen.dart
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/utils/url_helper.dart';
import 'package:catuc/social/services/social_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:catuc/social/screens/user_profile_screen.dart';

class PostDetailScreen extends StatefulWidget {
  final Map<String, dynamic> post;
  final SocialService socialService;

  const PostDetailScreen({
    Key? key,
    required this.post,
    required this.socialService,
  }) : super(key: key);

  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late Map<String, dynamic> _post;
  bool _isLiked = false;
  int _likeCount = 0;
  bool _isFollowingAuthor = false;
  List<Map<String, dynamic>> _comments = [];
  bool _isLoadingComments = false;
  final TextEditingController _commentController = TextEditingController();
  bool _isSubmittingComment = false;
  final ScrollController _commentsScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _post = widget.post;
    _isLiked = _post['is_liked'] ?? false;
    _likeCount = _post['likes_count'] ?? 0;
    _isFollowingAuthor = _post['is_following_author'] ?? false;
    _loadComments();
    _recordView();
  }

  Future<void> _recordView() async {
    try {
      await widget.socialService.recordView(_post['id'], 0);
    } catch (e) {
      print('Error recording view: $e');
    }
  }

  Future<void> _loadComments() async {
    setState(() => _isLoadingComments = true);
    try {
      final comments = await widget.socialService.getComments(_post['id']);
      setState(() {
        _comments = comments;
        _isLoadingComments = false;
      });
    } catch (e) {
      print('Error loading comments: $e');
      setState(() => _isLoadingComments = false);
    }
  }

  Future<void> _toggleLike() async {
    try {
      if (_isLiked) {
        await widget.socialService.unlikePost(_post['id']);
        setState(() {
          _isLiked = false;
          _likeCount--;
        });
      } else {
        await widget.socialService.likePost(_post['id']);
        setState(() {
          _isLiked = true;
          _likeCount++;
        });
      }
    } catch (e) {
      print('Error toggling like: $e');
    }
  }

  Future<void> _toggleFollow() async {
    try {
      final authorId = _post['author']['user_id'];
      if (_isFollowingAuthor) {
        await widget.socialService.unfollowUser(authorId);
        setState(() {
          _isFollowingAuthor = false;
        });
      } else {
        await widget.socialService.followUser(authorId);
        setState(() {
          _isFollowingAuthor = true;
        });
      }
    } catch (e) {
      print('Error toggling follow: $e');
    }
  }

  Future<void> _addComment() async {
    if (_commentController.text.trim().isEmpty) return;

    setState(() => _isSubmittingComment = true);

    try {
      final comment = await widget.socialService.addComment(
        _post['id'],
        _commentController.text.trim(),
      );

      setState(() {
        _comments.insert(0, comment);
        _post['comments_count'] = (_post['comments_count'] ?? 0) + 1;
        _commentController.clear();
        _isSubmittingComment = false;
      });

      if (_commentsScrollController.hasClients) {
        _commentsScrollController.animateTo(
          0,
          duration: Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      }
    } catch (e) {
      print('Error adding comment: $e');
      setState(() => _isSubmittingComment = false);
    }
  }

  void _navigateToUserProfile(int userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => UserProfileScreen(
          userId: userId,
          socialService: widget.socialService,
        ),
      ),
    );
  }

  Widget _buildPostContentSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final author = _post['author'] ?? {};
    final displayName = author['nickname'] ?? author['username'] ?? 'User';

    return Container(
      color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                // Author info section
                Container(
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  ),
                  child: Row(
                    children: [
                      // Profile picture - CLICKABLE
                      GestureDetector(
                        onTap: () => _navigateToUserProfile(author['user_id']),
                        child: Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.primaryBlue,
                              width: 2,
                            ),
                          ),
                          child: author['profile_picture'] != null
                              ? CircleAvatar(
                                  backgroundImage: NetworkImage(
                                    UrlHelper.getFullImageUrl(author['profile_picture']),
                                  ),
                                )
                              : CircleAvatar(
                                  backgroundColor: isDark ? Colors.white10 : Colors.grey.shade200,
                                  child: Icon(
                                    Icons.person,
                                    color: isDark ? Colors.white70 : Colors.black54,
                                    size: 30,
                                  ),
                                ),
                        ),
                      ),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              '@${author['username'] ?? 'username'}',
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark ? Colors.white60 : Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        onPressed: _toggleFollow,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isFollowingAuthor
                              ? Colors.grey
                              : AppColors.primaryBlue,
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: Text(_isFollowingAuthor ? 'Following' : 'Follow'),
                      ),
                    ],
                  ),
                ),

                // Post media
                if (_post['media_url'] != null && _post['post_type'] != 'text')
                  Container(
                    height: 500,
                    width: double.infinity,
                    color: Colors.black,
                    child: _post['post_type'] == 'photo'
                        ? CachedNetworkImage(
                            imageUrl: UrlHelper.getFullImageUrl(_post['media_url']),
                            fit: BoxFit.contain,
                            placeholder: (context, url) => Center(
                              child: CircularProgressIndicator(
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            errorWidget: (context, url, error) => Center(
                              child: Icon(
                                Icons.broken_image,
                                size: 60,
                                color: Colors.grey.shade400,
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              Icons.play_circle_filled,
                              size: 80,
                              color: Colors.white,
                            ),
                          ),
                  ),

                // Post content
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title
                      Text(
                        _post['title'] ?? '',
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: isDark ? Colors.white : Colors.black87,
                        ),
                      ),
                      SizedBox(height: 20),

                      // Description
                      if (_post['description'] != null && _post['description'].isNotEmpty)
                        Text(
                          _post['description'],
                          style: TextStyle(
                            fontSize: 18,
                            color: isDark ? Colors.white70 : Colors.black54,
                            height: 1.6,
                          ),
                        ),
                      SizedBox(height: 30),

                      // Stats and actions
                      Container(
                        padding: EdgeInsets.symmetric(vertical: 20),
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(
                              color: isDark ? Colors.white24 : Colors.grey.shade200,
                            ),
                            bottom: BorderSide(
                              color: isDark ? Colors.white24 : Colors.grey.shade200,
                            ),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _buildStatButton(
                              icon: Icons.favorite,
                              count: _likeCount,
                              label: 'Likes',
                              isActive: _isLiked,
                              onTap: _toggleLike,
                            ),
                            _buildStatButton(
                              icon: Icons.comment,
                              count: _post['comments_count'] ?? 0,
                              label: 'Comments',
                              isActive: false,
                              onTap: () {},
                            ),
                            _buildStatButton(
                              icon: Icons.remove_red_eye,
                              count: _post['views_count'] ?? 0,
                              label: 'Views',
                              isActive: false,
                              onTap: () {},
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentsSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: [
        // Comments header
        Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            border: Border(
              bottom: BorderSide(
                color: isDark ? Colors.white24 : Colors.grey.shade200,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Comments',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_comments.length}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Comments list
        Expanded(
          child: _isLoadingComments
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        color: AppColors.primaryBlue,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Loading comments...',
                        style: TextStyle(
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                    ],
                  ),
                )
              : _comments.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.comment_outlined,
                            size: 80,
                            color: isDark ? Colors.white30 : Colors.grey.shade300,
                          ),
                          SizedBox(height: 16),
                          Text(
                            'No comments yet',
                            style: TextStyle(
                              color: isDark ? Colors.white60 : Colors.black54,
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          SizedBox(height: 8),
                          Text(
                            'Be the first to comment!',
                            style: TextStyle(
                              color: isDark ? Colors.white30 : Colors.grey.shade400,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: _commentsScrollController,
                      padding: EdgeInsets.zero,
                      itemCount: _comments.length,
                      itemBuilder: (context, index) {
                        final comment = _comments[index];
                        final commentAuthor = comment['author'] ?? {};
                        final displayName = commentAuthor['nickname'] ?? 
                                          commentAuthor['username'] ?? 'User';
                        
                        return Container(
                          padding: EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: isDark ? Colors.white12 : Colors.grey.shade100,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Comment author avatar - CLICKABLE
                              GestureDetector(
                                onTap: () => _navigateToUserProfile(commentAuthor['user_id']),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.primaryBlue,
                                      width: 1,
                                    ),
                                  ),
                                  child: commentAuthor['profile_picture'] != null
                                      ? CircleAvatar(
                                          backgroundImage: NetworkImage(
                                            UrlHelper.getFullImageUrl(commentAuthor['profile_picture']),
                                          ),
                                        )
                                      : CircleAvatar(
                                          backgroundColor: isDark ? Colors.white10 : Colors.grey.shade200,
                                          child: Icon(
                                            Icons.person,
                                            color: isDark ? Colors.white70 : Colors.black54,
                                            size: 20,
                                          ),
                                        ),
                                ),
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          displayName,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 15,
                                            color: isDark ? Colors.white : Colors.black87,
                                          ),
                                        ),
                                        Text(
                                          _formatDateTime(comment['created_at']),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isDark ? Colors.white30 : Colors.grey.shade400,
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      comment['text'] ?? '',
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: isDark ? Colors.white70 : Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
        ),

        // Comment input
        Container(
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
            border: Border(
              top: BorderSide(
                color: isDark ? Colors.white24 : Colors.grey.shade200,
              ),
            ),
          ),
          child: Row(
            children: [
              // User avatar
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark ? Colors.white10 : Colors.grey.shade200,
                ),
                child: Icon(
                  Icons.person,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ),
              SizedBox(width: 12),
              
              // Comment input field
              Expanded(
                child: TextField(
                  controller: _commentController,
                  decoration: InputDecoration(
                    hintText: 'Write a comment...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25),
                      borderSide: BorderSide.none,
                    ),
                    filled: true,
                    fillColor: isDark ? Colors.white10 : Colors.grey.shade100,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    suffixIcon: _isSubmittingComment
                        ? Padding(
                            padding: EdgeInsets.all(12),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primaryBlue,
                            ),
                          )
                        : IconButton(
                            onPressed: _addComment,
                            icon: Icon(Icons.send),
                            color: AppColors.primaryBlue,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatButton({
    required IconData icon,
    required int count,
    required String label,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: isDark ? Colors.white10 : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              color: isActive ? Colors.red : AppColors.primaryBlue,
              size: 28,
            ),
            SizedBox(height: 8),
            Text(
              _formatCount(count),
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count < 1000) return count.toString();
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '${(count / 1000000).toStringAsFixed(1)}M';
  }

  String _formatDateTime(String? dateTime) {
    if (dateTime == null) return '';
    try {
      final date = DateTime.parse(dateTime);
      final now = DateTime.now();
      final difference = now.difference(date);
      
      if (difference.inSeconds < 60) return 'Just now';
      if (difference.inMinutes < 60) return '${difference.inMinutes}m ago';
      if (difference.inHours < 24) return '${difference.inHours}h ago';
      if (difference.inDays < 7) return '${difference.inDays}d ago';
      
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return dateTime;
    }
  }

  Widget _buildMobileLayout() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back,
            color: isDark ? Colors.white : Colors.black87,
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Post',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ),
      body: Column(
        children: [
          // Post content
          Expanded(
            child: _buildPostContentSection(),
          ),
          
          // Comments section
          Container(
            height: MediaQuery.of(context).size.height * 0.5,
            child: _buildCommentsSection(),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopLayout() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: isDark ? Colors.black : AppColors.lightBackground,
      body: Column(
        children: [
          // Desktop App Bar
          Container(
            height: 70,
            padding: EdgeInsets.symmetric(horizontal: 32),
            decoration: BoxDecoration(
              color: isDark ? Colors.black : Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? Colors.white24 : Colors.grey.shade200,
                ),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    color: isDark ? Colors.white : Colors.black87,
                    size: 28,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                SizedBox(width: 20),
                Image.asset(
                  'assets/images/catuc_logo.png',
                  height: 32,
                  width: 32,
                ),
                SizedBox(width: 12),
                Text(
                  'CATUC Social',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                Spacer(),
                // Add any desktop actions here
              ],
            ),
          ),
          
          // Split Screen Content
          Expanded(
            child: Container(
              width: double.infinity,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // LEFT SIDE - POST CONTENT (50% width)
                  Container(
                    width: screenWidth * 0.5, // Exactly 50% of screen
                    color: isDark ? Colors.black : AppColors.lightBackground,
                    child: _buildPostContentSection(),
                  ),
                  
                  // RIGHT SIDE - COMMENTS (50% width)
                  Container(
                    width: screenWidth * 0.5, // Exactly 50% of screen
                    decoration: BoxDecoration(
                      color: isDark ? Color(0xFF0A0A0A) : Colors.white,
                      border: Border(
                        left: BorderSide(
                          color: isDark ? Colors.white24 : Colors.grey.shade200,
                          width: 1,
                        ),
                      ),
                    ),
                    child: _buildCommentsSection(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Check if we're on a desktop/large screen (width > 1000)
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1000;
    
    return isDesktop ? _buildDesktopLayout() : _buildMobileLayout();
  }

  @override
  void dispose() {
    _commentController.dispose();
    _commentsScrollController.dispose();
    super.dispose();
  }
}