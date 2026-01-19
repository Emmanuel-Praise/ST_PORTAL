// lib/screens/social_feed_screen.dart - COMPLETE CORRECTED VERSION
import 'dart:async';
import 'dart:io';
import 'package:catuc/providers/live_stream_provider.dart';
import 'package:catuc/student/screens/social/live_strem_screen.dart'
    hide AppColors;
import 'package:catuc/student/screens/social/simple_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/student/screens/social/social_profile_screen.dart';
import 'package:catuc/student/screens/social/create_post_screen.dart';
import '/providers/post_provider.dart';
import '/services/post_service.dart';
import '/services/user_service.dart';
import '/services/auth_service.dart';

// ============ VIDEO PRELOADING MANAGER ============
class VideoPreloadManager {
  static final VideoPreloadManager _instance = VideoPreloadManager._internal();
  factory VideoPreloadManager() => _instance;
  VideoPreloadManager._internal();

  final Map<String, VideoPlayerController> _preloadedVideos = {};
  final Map<String, ChewieController> _preloadedChewieControllers = {};
  final Set<String> _currentlyPreloading = {};

  Future<void> preloadVideo(String url, String postId) async {
    if (_preloadedVideos.containsKey(postId) ||
        _currentlyPreloading.contains(postId)) {
      return;
    }

    _currentlyPreloading.add(postId);

    try {
      final controller = VideoPlayerController.network(
        url,
        httpHeaders: {'Accept': '*/*'},
      );

      await controller.initialize();
      await controller.setVolume(0);

      final chewieController = ChewieController(
        videoPlayerController: controller,
        autoPlay: false,
        looping: true,
        showControls: false,
        allowFullScreen: false,
        allowMuting: true,
        autoInitialize: true,
        placeholder: Container(color: Colors.black),
        errorBuilder: (context, errorMessage) => Container(
          color: Colors.black,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline,
                    color: Colors.white54, size: 50),
                const SizedBox(height: 10),
                Text('Video failed: $errorMessage',
                    style: const TextStyle(color: Colors.white54)),
              ],
            ),
          ),
        ),
      );

      _preloadedVideos[postId] = controller;
      _preloadedChewieControllers[postId] = chewieController;
    } catch (e) {
      print("❌ Failed to preload video for post $postId: $e");
    } finally {
      _currentlyPreloading.remove(postId);
    }
  }

  VideoPlayerController? getPreloadedVideo(String postId) {
    return _preloadedVideos[postId];
  }

  ChewieController? getPreloadedChewieController(String postId) {
    return _preloadedChewieControllers[postId];
  }

  bool isVideoPreloaded(String postId) {
    return _preloadedVideos.containsKey(postId);
  }

  void disposeVideo(String postId) {
    final videoController = _preloadedVideos[postId];
    final chewieController = _preloadedChewieControllers[postId];

    if (videoController != null) {
      videoController.pause();
      videoController.dispose();
      _preloadedVideos.remove(postId);
    }

    if (chewieController != null) {
      chewieController.dispose();
      _preloadedChewieControllers.remove(postId);
    }
  }

  void disposeAll() {
    for (var controller in _preloadedVideos.values) {
      controller.pause();
      controller.dispose();
    }
    for (var controller in _preloadedChewieControllers.values) {
      controller.dispose();
    }
    _preloadedVideos.clear();
    _preloadedChewieControllers.clear();
    _currentlyPreloading.clear();
  }
}

// ============ MAIN FEED SCREEN ============
class SocialFeedScreen extends StatefulWidget {
  const SocialFeedScreen({super.key});

  @override
  State<SocialFeedScreen> createState() => _SocialFeedScreenState();
}

class _SocialFeedScreenState extends State<SocialFeedScreen> {
  final PostService _postService = PostService();
  final UserService _userService = UserService();
  final PageController _pageController = PageController();
  final VideoPreloadManager _videoPreloader = VideoPreloadManager();
  final Map<String, bool> _likedPosts = {};
  final Map<String, bool> _followingUsers = {};

  // Preloading management
  final List<String> _preloadedPostIds = [];
  final List<String> _preloadingInProgress = [];
  int _currentPage = 0;
  bool _isLoading = true;
  bool _hasError = false;
  String _errorMessage = '';
  bool _isInitialLoadComplete = false;
  String? _currentUsername;

  @override
  void initState() {
    super.initState();
    _getCurrentUser();
    _loadInitialFeed();
  }

  Future<void> _getCurrentUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _currentUsername = prefs.getString('username');
      print("✅ Current user: $_currentUsername");
    } catch (e) {
      print("❌ Error getting current user: $e");
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _videoPreloader.disposeAll();
    super.dispose();
  }

  // ============ INSTANT PRELOADING SYSTEM ============
  Future<void> _preloadContent(int currentIndex, List<dynamic> posts) async {
    // Preload next 3 posts
    for (int i = currentIndex + 1;
        i <= currentIndex + 3 && i < posts.length;
        i++) {
      final post = posts[i];
      final postId = post['id']?.toString() ?? '';

      if (postId.isEmpty || _preloadedPostIds.contains(postId)) continue;

      _preloadedPostIds.add(postId);

      final postType = post['post_type']?.toString() ?? 'text';
      final mediaUrl = post['media_url']?.toString() ?? '';

      // Preload video instantly
      if (postType == 'video' && mediaUrl.isNotEmpty) {
        if (!_preloadingInProgress.contains(postId)) {
          _preloadingInProgress.add(postId);
          _videoPreloader.preloadVideo(mediaUrl, postId).then((_) {
            if (mounted) {
              setState(() {
                _preloadingInProgress.remove(postId);
              });
            }
          });
        }
      }
      // Preload image
      else if (postType == 'image' && mediaUrl.isNotEmpty) {
        try {
          CachedNetworkImageProvider(mediaUrl)
              .resolve(ImageConfiguration.empty);
        } catch (e) {
          print("⚠️ Error preloading image: $e");
        }
      }
    }

    // Cleanup old preloaded posts (keep only next 5)
    if (_preloadedPostIds.length > 5) {
      final toRemove =
          _preloadedPostIds.sublist(0, _preloadedPostIds.length - 5);
      for (var id in toRemove) {
        if (_videoPreloader.isVideoPreloaded(id)) {
          _videoPreloader.disposeVideo(id);
        }
        _preloadedPostIds.remove(id);
      }
    }
  }

  Future<void> _loadInitialFeed() async {
    print("🔄 Loading feed with instant preloading...");

    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = '';
    });

    try {
      final postProvider = Provider.of<PostProvider>(context, listen: false);

      print("📡 Fetching feed from provider...");
      await postProvider.fetchFeed();

      if (postProvider.feedPosts.isEmpty) {
        print("ℹ️ No posts received from backend");
      } else {
        print("✅ Received ${postProvider.feedPosts.length} posts from backend");

        // Initialize states
        await _initializePostStates(postProvider.feedPosts);

        // INSTANT PRELOADING: Preload first 3 videos immediately
        for (int i = 0; i < 3 && i < postProvider.feedPosts.length; i++) {
          final post = postProvider.feedPosts[i];
          final postId = post['id']?.toString() ?? '';
          final postType = post['post_type']?.toString() ?? 'text';
          final mediaUrl = post['media_url']?.toString() ?? '';

          if (postId.isNotEmpty && !_preloadedPostIds.contains(postId)) {
            _preloadedPostIds.add(postId);

            if (postType == 'video' && mediaUrl.isNotEmpty) {
              print("⚡ INSTANT Preloading video for post $i");
              _videoPreloader.preloadVideo(mediaUrl, postId).then((_) {
                if (mounted && i == 0) {
                  setState(() {});
                }
              });
            } else if (postType == 'image' && mediaUrl.isNotEmpty) {
              CachedNetworkImageProvider(mediaUrl)
                  .resolve(ImageConfiguration.empty);
            }
          }
        }
      }

      setState(() {
        _isLoading = false;
        _isInitialLoadComplete = true;
      });
    } catch (e) {
      print("❌ Error loading feed: $e");
      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = e.toString();
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load feed: ${e.toString()}'),
            backgroundColor: AppColors.primaryBlue,
          ),
        );
      }
    }
  }

  Future<void> _initializePostStates(List<dynamic> posts) async {
    print("🔄 Initializing post states...");

    // Get current user ID
    final prefs = await SharedPreferences.getInstance();
    final currentUserId = prefs.getString('user_id');

    for (var post in posts) {
      final postId = post['id']?.toString() ?? '';
      final userId = post['user']?['id']?.toString() ?? '';
      final username = post['user']?['username']?.toString() ?? '';

      if (postId.isNotEmpty) {
        final hasLiked = post['has_liked'] ?? false;
        _likedPosts[postId] = hasLiked;
        print("   Post $postId: liked=$hasLiked (from API)");
      }

      if (userId.isNotEmpty && userId != currentUserId) {
        try {
          final followRelationship =
              await _userService.getFollowRelationship(userId);
          final isFollowing = followRelationship['is_following'] ?? false;
          _followingUsers[userId] = isFollowing;
          print("   User $username ($userId): following=$isFollowing");
        } catch (e) {
          print("⚠️ Error checking follow status for user $userId: $e");
          _followingUsers[userId] = false;
        }
      } else if (userId == currentUserId) {
        _followingUsers[userId] = true;
      }
    }

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _refreshFeed() async {
    print("🔄 Refreshing feed...");
    _videoPreloader.disposeAll();
    _preloadedPostIds.clear();
    _preloadingInProgress.clear();
    await _loadInitialFeed();
  }

  Future<void> _handleLike(Map<String, dynamic> post) async {
    final postId = post['id']?.toString() ?? '';
    if (postId.isEmpty) return;

    final isCurrentlyLiked = _likedPosts[postId] ?? false;
    final postProvider = Provider.of<PostProvider>(context, listen: false);

    // Optimistic update
    setState(() {
      _likedPosts[postId] = !isCurrentlyLiked;
    });

    // Update local count
    final index =
        postProvider.feedPosts.indexWhere((p) => p['id']?.toString() == postId);
    if (index != -1) {
      final currentLikes = postProvider.feedPosts[index]['likes_count'] ?? 0;
      postProvider.feedPosts[index]['likes_count'] =
          isCurrentlyLiked ? currentLikes - 1 : currentLikes + 1;
    }

    try {
      await postProvider.toggleLike(postId);
    } catch (e) {
      // Revert on error
      setState(() {
        _likedPosts[postId] = isCurrentlyLiked;
      });
      if (index != -1) {
        final currentLikes = postProvider.feedPosts[index]['likes_count'] ?? 0;
        postProvider.feedPosts[index]['likes_count'] =
            isCurrentlyLiked ? currentLikes + 1 : currentLikes - 1;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to like: ${e.toString()}'),
          backgroundColor: AppColors.primaryBlue,
        ),
      );
    }
  }

  Future<void> _handleFollow(String userId, String displayName) async {
    if (userId.isEmpty) return;

    final isCurrentlyFollowing = _followingUsers[userId] ?? false;

    // Show loading state
    setState(() {
      _followingUsers[userId] = !isCurrentlyFollowing;
    });

    try {
      if (isCurrentlyFollowing) {
        final followRelationship =
            await _userService.getFollowRelationship(userId);
        final followId = followRelationship['follow_id']?.toString();

        if (followId != null) {
          await _userService.unfollowUser(followId);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Unfollowed $displayName'),
              backgroundColor: Colors.grey,
            ),
          );
        } else {
          throw Exception('Could not find follow relationship');
        }
      } else {
        await _userService.followUser(userId);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Started following $displayName'),
            backgroundColor: AppColors.primaryBlue.withOpacity(0.8),
          ),
        );
      }

      setState(() {
        _followingUsers[userId] = !isCurrentlyFollowing;
      });
    } catch (e) {
      setState(() {
        _followingUsers[userId] = isCurrentlyFollowing;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to follow: ${e.toString()}'),
          backgroundColor: AppColors.primaryBlue,
        ),
      );
    }
  }

  Future<void> _handleComment(String postId) async {
    if (postId.isEmpty) return;

    final postProvider = Provider.of<PostProvider>(context, listen: false);
    final currentPost = postProvider.feedPosts.firstWhere(
      (p) => p['id']?.toString() == postId,
      orElse: () => <String, dynamic>{},
    );
    if (currentPost.isNotEmpty) {
      await _showCommentsBottomSheet(context, currentPost);
    }
  }

  void _openCreatePost() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreatePostScreen(),
      ),
    );
  }

  void _openMyProfile() {
    print("👤 Opening MY profile");
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const SimpleProfileScreen(),
      ),
    );
  }

  Future<void> _openUserProfile(Map<String, dynamic> user) async {
    final username = user['username']?.toString();

    print("👤 Opening profile for user: $username");

    if (username == null || username.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Cannot open profile'),
          backgroundColor: AppColors.primaryBlue,
        ),
      );
      return;
    }

    try {
      final authService = Provider.of<AuthService>(context, listen: false);
      final currentUser = await authService.getCurrentUser();
      final currentUsername = currentUser?['username']?.toString();

      if (username == currentUsername) {
        _openMyProfile();
        return;
      }

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SocialProfileScreen(username: username),
        ),
      );
    } catch (e) {
      print('❌ Error opening profile: $e');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SocialProfileScreen(username: username),
        ),
      );
    }
  }

  // ============ SEARCH FUNCTIONALITY ============
  void _openSearchScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchScreen(userService: _userService),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 600;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.black : Colors.white,
      body: Stack(
        children: [
          // Main content area
          Consumer<PostProvider>(
            builder: (context, postProvider, child) {
              if (_isLoading && !_isInitialLoadComplete) {
                return _buildLoadingScreen();
              }

              if (_hasError) {
                return _buildErrorScreen();
              }

              if (postProvider.feedPosts.isEmpty && _isInitialLoadComplete) {
                return _buildEmptyState();
              }

              return isDesktop
                  ? _buildDesktopFeed(postProvider.feedPosts)
                  : _buildMobileFeed(postProvider.feedPosts);
            },
          ),

          // Top Bar
          if (!_isLoading || _isInitialLoadComplete)
            Positioned(
              top: MediaQuery.of(context).padding.top,
              left: 0,
              right: 0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      (isDarkMode ? Colors.black : Colors.white)
                          .withOpacity(0.8),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Row(
                  children: [
                    // My Profile button
                    GestureDetector(
                      onTap: _openMyProfile,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: (isDarkMode ? Colors.white : Colors.black)
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                              color: (isDarkMode ? Colors.white : Colors.black)
                                  .withOpacity(0.3)),
                        ),
                        child: Icon(
                          Icons.person,
                          color: isDarkMode ? Colors.white : Colors.black,
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Search bar
                    Expanded(
                      child: GestureDetector(
                        onTap: _openSearchScreen,
                        child: Container(
                          height: 32,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: (isDarkMode ? Colors.white : Colors.black)
                                .withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color:
                                    (isDarkMode ? Colors.white : Colors.black)
                                        .withOpacity(0.2)),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.search,
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.black54,
                                size: 14,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Search users and live streams...',
                                style: TextStyle(
                                  color: isDarkMode
                                      ? Colors.white54
                                      : Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Create post button
                    GestureDetector(
                      onTap: _openCreatePost,
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlue,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDesktopFeed(List<dynamic> posts) {
    return GridView.builder(
      padding: const EdgeInsets.only(top: 70, bottom: 20),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 9 / 16,
      ),
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        final postId = post['id']?.toString() ?? '';
        final userId = post['user']?['id']?.toString() ?? '';
        final displayName = _getDisplayName(post['user']);
        final username = post['user']?['username']?.toString();

        return Container(
          margin: const EdgeInsets.all(8),
          child: TikTokPost(
            key: ValueKey(postId),
            post: post,
            isCurrent: false,
            isLiked: _likedPosts[postId] ?? false,
            isFollowing: _followingUsers[userId] ?? false,
            onLike: () => _handleLike(post),
            onComment: () => _handleComment(postId),
            onFollow: () => _handleFollow(userId, displayName),
            onProfileTap: () => _openUserProfile(post['user'] ?? {}),
            isDarkMode: Theme.of(context).brightness == Brightness.dark,
            isVideoPreloaded: _videoPreloader.isVideoPreloaded(postId),
            videoPreloader: _videoPreloader,
            displayName: displayName,
          ),
        );
      },
    );
  }

  Widget _buildMobileFeed(List<dynamic> posts) {
    return PageView.builder(
      controller: _pageController,
      scrollDirection: Axis.vertical,
      onPageChanged: (index) {
        setState(() {
          _currentPage = index;
          _preloadContent(index, posts);
        });
      },
      itemCount: posts.length,
      itemBuilder: (context, index) {
        final post = posts[index];
        final postId = post['id']?.toString() ?? '';
        final userId = post['user']?['id']?.toString() ?? '';
        final displayName = _getDisplayName(post['user']);
        final username = post['user']?['username']?.toString();

        return TikTokPost(
          key: ValueKey(postId),
          post: post,
          isCurrent: index == _currentPage,
          isLiked: _likedPosts[postId] ?? false,
          isFollowing: _followingUsers[userId] ?? false,
          onLike: () => _handleLike(post),
          onComment: () => _handleComment(postId),
          onFollow: () => _handleFollow(userId, displayName),
          onProfileTap: () => _openUserProfile(post['user'] ?? {}),
          isDarkMode: Theme.of(context).brightness == Brightness.dark,
          isVideoPreloaded: _videoPreloader.isVideoPreloaded(postId),
          videoPreloader: _videoPreloader,
          displayName: displayName,
        );
      },
    );
  }

  Widget _buildLoadingScreen() {
    return Container(
      color: Theme.of(context).brightness == Brightness.dark
          ? Colors.black
          : Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
            ),
            const SizedBox(height: 20),
            Text(
              "Loading your feed...",
              style: TextStyle(
                color: Theme.of(context).brightness == Brightness.dark
                    ? Colors.white
                    : Colors.black,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorScreen() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      color: isDarkMode ? Colors.black : Colors.white,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 70,
                color: AppColors.primaryBlue,
              ),
              const SizedBox(height: 20),
              Text(
                'Connection Error',
                style: TextStyle(
                  color: isDarkMode ? Colors.white : Colors.black,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _errorMessage.isNotEmpty
                    ? _errorMessage
                    : 'Failed to connect to server',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDarkMode ? Colors.white70 : Colors.black54,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _refreshFeed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: const Text(
                  'Retry',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Container(
      color: isDarkMode ? Colors.black : Colors.white,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.videocam_outlined,
              size: 80,
              color: isDarkMode ? Colors.white54 : Colors.black54,
            ),
            const SizedBox(height: 20),
            Text(
              'No Posts Yet',
              style: TextStyle(
                color: isDarkMode ? Colors.white : Colors.black,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                'Be the first to share something amazing!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDarkMode ? Colors.white54 : Colors.black54,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: _openCreatePost,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                padding:
                    const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: const Text(
                'Create Your First Post',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCommentsBottomSheet(
      BuildContext context, Map<String, dynamic> post) async {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDarkMode ? Colors.black : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => CommentsBottomSheet(
        post: post,
        isDarkMode: isDarkMode,
      ),
    );
  }

  String _getDisplayName(Map<String, dynamic>? user) {
    if (user == null) return 'User';

    final firstName = user['first_name']?.toString() ?? '';
    final lastName = user['last_name']?.toString() ?? '';
    final fullName = '$firstName $lastName'.trim();

    return fullName.isNotEmpty ? fullName : 'User';
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}

// ============ SEARCH SCREEN ============
class SearchScreen extends StatefulWidget {
  final UserService userService;
  final PostService? postService;

  const SearchScreen({
    super.key,
    required this.userService,
    this.postService,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  List<dynamic> _liveStreams = [];
  bool _isLoading = false;
  bool _hasSearched = false;
  Timer? _searchDebounce;
  final FocusNode _searchFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _searchFocusNode.requestFocus();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _search(String query) {
    if (_searchDebounce?.isActive ?? false) _searchDebounce!.cancel();

    _searchDebounce = Timer(const Duration(milliseconds: 500), () async {
      if (query.isEmpty) {
        setState(() {
          _searchResults = [];
          _liveStreams = [];
          _hasSearched = false;
        });
        return;
      }

      setState(() {
        _isLoading = true;
        _hasSearched = true;
      });

      try {
        // Search for users
        final userResults = await widget.userService.searchUsers(query);

        // Search for live streams
        final liveStreams = await _searchLiveStreams(query);

        setState(() {
          _searchResults = userResults;
          _liveStreams = liveStreams;
          _isLoading = false;
        });
      } catch (e) {
        print('❌ Search error: $e');
        setState(() {
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Search failed: ${e.toString()}'),
            backgroundColor: AppColors.primaryBlue,
          ),
        );
      }
    });
  }

  Future<List<dynamic>> _searchLiveStreams(String query) async {
    try {
      // In a real app, you would call an API endpoint for searching live streams
      // For now, we'll return an empty list
      return [];
    } catch (e) {
      print('❌ Live stream search error: $e');
      return [];
    }
  }

  Future<void> _joinLiveStream(Map<String, dynamic> post) async {
    try {
      final postId = post['id']?.toString() ?? '';
      final title = post['content']?.toString() ?? 'Live Stream';
      final user = post['user'] ?? {};
      final firstName = user['first_name']?.toString() ?? '';
      final lastName = user['last_name']?.toString() ?? '';
      final hostName = '$firstName $lastName'.trim().isNotEmpty
          ? '$firstName $lastName'.trim()
          : 'User';
      final hostUsername = post['user']?['username']?.toString() ?? '';

      if (postId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Cannot join stream - invalid post'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.black.withOpacity(0.9),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(
                  color: Color.fromARGB(255, 12, 49, 255)),
              const SizedBox(height: 20),
              Text(
                'Joining $hostName\'s live stream...',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      );

      // USE THE SIMPLE JOIN METHOD
      final liveProvider =
          Provider.of<LiveStreamProvider>(context, listen: false);
      await liveProvider.joinSimpleLiveStream(
        context,
        postId,
        {
          'host': hostName,
          'username': hostUsername,
          'title': title,
          'viewers': post['live_viewers'] ?? 0,
          'started_at': post['created_at'],
        },
      );

      Navigator.pop(context); // Close loading dialog
    } catch (e) {
      Navigator.pop(context);
      print('❌ Error joining live stream: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: AppColors.primaryBlue,
        ),
      );
    }
  }

  void _openUserProfile(Map<String, dynamic> user) {
    final username = user['username']?.toString();
    if (username == null || username.isEmpty) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SocialProfileScreen(username: username),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 600;

    return Scaffold(
      backgroundColor: isDarkMode ? Colors.black : Colors.white,
      body: Column(
        children: [
          // Search bar
          Container(
            padding: EdgeInsets.only(
              top: MediaQuery.of(context).padding.top + 10,
              left: 16,
              right: 16,
              bottom: 10,
            ),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.black : Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: isDarkMode ? Colors.white10 : Colors.black12,
                ),
              ),
            ),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    Icons.arrow_back,
                    color: isDarkMode ? Colors.white : Colors.black,
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: isDarkMode ? Colors.white10 : Colors.black12,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: TextField(
                      controller: _searchController,
                      focusNode: _searchFocusNode,
                      style: TextStyle(
                        color: isDarkMode ? Colors.white : Colors.black,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search users and live streams...',
                        hintStyle: TextStyle(
                          color: isDarkMode ? Colors.white54 : Colors.black54,
                        ),
                        border: InputBorder.none,
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.clear,
                                  color: isDarkMode
                                      ? Colors.white54
                                      : Colors.black54,
                                  size: 20,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  _search('');
                                },
                              )
                            : null,
                      ),
                      onChanged: _search,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Search results
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isDarkMode ? Colors.white : Colors.black,
                      ),
                    ),
                  )
                : _searchController.text.isEmpty && !_hasSearched
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.search,
                              size: 80,
                              color:
                                  isDarkMode ? Colors.white30 : Colors.black26,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'Search for users or live streams',
                              style: TextStyle(
                                color: isDarkMode
                                    ? Colors.white54
                                    : Colors.black54,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        child: Padding(
                          padding: EdgeInsets.all(isDesktop ? 24.0 : 16.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Live Streams Section
                              if (_liveStreams.isNotEmpty)
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Live Streams',
                                      style: TextStyle(
                                        color: isDarkMode
                                            ? Colors.white
                                            : Colors.black,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    ..._liveStreams.map((stream) =>
                                        _buildLiveStreamItem(stream)),
                                    const SizedBox(height: 24),
                                  ],
                                ),

                              // Users Section
                              Text(
                                'Users',
                                style: TextStyle(
                                  color:
                                      isDarkMode ? Colors.white : Colors.black,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              if (_searchResults.isEmpty)
                                Center(
                                  child: Column(
                                    children: [
                                      Icon(
                                        Icons.people_outline,
                                        size: 60,
                                        color: isDarkMode
                                            ? Colors.white30
                                            : Colors.black26,
                                      ),
                                      const SizedBox(height: 16),
                                      Text(
                                        'No users found',
                                        style: TextStyle(
                                          color: isDarkMode
                                              ? Colors.white54
                                              : Colors.black54,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                isDesktop
                                    ? _buildDesktopUsersGrid()
                                    : _buildMobileUsersList(),
                            ],
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildLiveStreamItem(Map<String, dynamic> stream) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;
    final title = stream['content']?.toString() ?? 'Live Stream';
    final hostName = stream['user']?['first_name']?.toString() ?? 'User';
    final hostUsername = stream['user']?['username']?.toString() ?? '';
    final viewers = stream['live_viewers'] ?? 0;

    return GestureDetector(
      onTap: () => _joinLiveStream(stream),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDarkMode ? Colors.white10 : Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: AppColors.primaryBlue,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            // Live indicator
            Container(
              width: 8,
              height: 8,
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppColors.primaryBlue.withOpacity(0.8),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: isDarkMode ? Colors.white : Colors.black,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Host: $hostName • ${_formatCount(viewers)} watching',
                    style: TextStyle(
                      color: isDarkMode ? Colors.white70 : Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Text(
                'JOIN',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileUsersList() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: _searchResults.map((user) {
        final firstName = user['first_name']?.toString() ?? '';
        final lastName = user['last_name']?.toString() ?? '';
        final displayName = '$firstName $lastName'.trim();
        final finalDisplayName = displayName.isNotEmpty ? displayName : 'User';
        final username = user['username']?.toString() ?? '';
        final isLive = user['is_live'] ?? false;

        return GestureDetector(
          onTap: () => _openUserProfile(user),
          child: Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.white10 : Colors.grey[50],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 24,
                      backgroundColor:
                          isDarkMode ? Colors.grey[800] : Colors.grey[300],
                      child: Text(
                        finalDisplayName.substring(0, 1).toUpperCase(),
                        style: TextStyle(
                          color: isDarkMode ? Colors.white : Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    if (isLive)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 14,
                          height: 14,
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue,
                            borderRadius: BorderRadius.circular(7),
                            border: Border.all(
                              color: isDarkMode ? Colors.black : Colors.white,
                              width: 2,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            finalDisplayName,
                            style: TextStyle(
                              color: isDarkMode ? Colors.white : Colors.black,
                              fontWeight: FontWeight.w600,
                              fontSize: 16,
                            ),
                          ),
                          if (isLive)
                            Container(
                              margin: const EdgeInsets.only(left: 8),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.primaryBlue,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Text(
                                'LIVE',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        '@$username',
                        style: TextStyle(
                          color: isDarkMode ? Colors.white70 : Colors.black54,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios,
                  color: isDarkMode ? Colors.white54 : Colors.black54,
                  size: 16,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDesktopUsersGrid() {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 1.2,
      ),
      itemCount: _searchResults.length,
      itemBuilder: (context, index) {
        final user = _searchResults[index];
        final firstName = user['first_name']?.toString() ?? '';
        final lastName = user['last_name']?.toString() ?? '';
        final displayName = '$firstName $lastName'.trim();
        final finalDisplayName = displayName.isNotEmpty ? displayName : 'User';
        final username = user['username']?.toString() ?? '';
        final isLive = user['is_live'] ?? false;

        return GestureDetector(
          onTap: () => _openUserProfile(user),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDarkMode ? Colors.white10 : Colors.grey[50],
              borderRadius: BorderRadius.circular(16),
              border: isLive
                  ? Border.all(
                      color: const Color.fromARGB(255, 54, 67, 244)
                          .withOpacity(0.5),
                      width: 2)
                  : null,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundColor:
                          isDarkMode ? Colors.grey[800] : Colors.grey[300],
                      child: Text(
                        finalDisplayName.substring(0, 1).toUpperCase(),
                        style: TextStyle(
                          color: isDarkMode ? Colors.white : Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                    ),
                    if (isLive)
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            color: AppColors.primaryBlue,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDarkMode ? Colors.black : Colors.white,
                              width: 3,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  finalDisplayName,
                  style: TextStyle(
                    color: isDarkMode ? Colors.white : Colors.black,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '@$username',
                  style: TextStyle(
                    color: isDarkMode ? Colors.white70 : Colors.black54,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (isLive)
                  Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'LIVE NOW',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}

// ============ TIKTOK POST WITH FIXED PRIVACY ============
class TikTokPost extends StatefulWidget {
  final Map<String, dynamic> post;
  final bool isCurrent;
  final bool isLiked;
  final bool isFollowing;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onFollow;
  final VoidCallback onProfileTap;
  final bool isDarkMode;
  final bool isVideoPreloaded;
  final VideoPreloadManager videoPreloader;
  final String displayName;

  const TikTokPost({
    super.key,
    required this.post,
    required this.isCurrent,
    required this.isLiked,
    required this.isFollowing,
    required this.onLike,
    required this.onComment,
    required this.onFollow,
    required this.onProfileTap,
    required this.isDarkMode,
    required this.isVideoPreloaded,
    required this.videoPreloader,
    required this.displayName,
  });

  @override
  State<TikTokPost> createState() => _TikTokPostState();
}

class _TikTokPostState extends State<TikTokPost> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  final PageController _imagePageController = PageController();
  bool _isVideoInitialized = false;
  bool _isVideoPlaying = false;
  bool _showLoadingError = false;
  int _currentImageIndex = 0;
  bool _showDescription = false;
  bool _isLoadingMedia = false;

  @override
  void initState() {
    super.initState();
    final post = widget.post;

    if (post['post_type'] == 'video' && post['media_url'] != null) {
      if (widget.isVideoPreloaded) {
        _usePreloadedVideo();
      } else {
        _initializeVideo();
      }
    } else {
      _isLoadingMedia = false;
    }
  }

  void _usePreloadedVideo() {
    final postId = widget.post['id']?.toString() ?? '';

    final preloadedVideo = widget.videoPreloader.getPreloadedVideo(postId);
    final preloadedChewie =
        widget.videoPreloader.getPreloadedChewieController(postId);

    if (preloadedVideo != null && preloadedChewie != null) {
      _videoController = preloadedVideo;
      _chewieController = preloadedChewie;

      setState(() {
        _isVideoInitialized = true;
        _showLoadingError = false;
        _isLoadingMedia = false;
      });

      _handleVideoPlayback();
    } else {
      _initializeVideo();
    }
  }

  void _initializeVideo() async {
    final videoUrl = widget.post['media_url']?.toString();
    if (videoUrl == null || videoUrl.isEmpty) {
      setState(() => _isLoadingMedia = false);
      return;
    }

    setState(() => _isLoadingMedia = true);

    try {
      _videoController = VideoPlayerController.network(
        videoUrl,
        httpHeaders: {'Accept': '*/*'},
      );

      await _videoController!.initialize();
      await _videoController!.setVolume(0);

      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: false,
        looping: true,
        showControls: false,
        allowFullScreen: false,
        allowMuting: true,
        autoInitialize: true,
        placeholder:
            Container(color: widget.isDarkMode ? Colors.black : Colors.white),
        errorBuilder: (context, errorMessage) {
          return Container(
            color: widget.isDarkMode ? Colors.black : Colors.white,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.error_outline,
                    color: widget.isDarkMode ? Colors.white54 : Colors.black54,
                    size: 50,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Video failed to load',
                    style: TextStyle(
                      color:
                          widget.isDarkMode ? Colors.white54 : Colors.black54,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );

      setState(() {
        _isVideoInitialized = true;
        _showLoadingError = false;
        _isLoadingMedia = false;
      });
      _handleVideoPlayback();
    } catch (e) {
      print('❌ Error initializing video: $e');
      setState(() {
        _showLoadingError = true;
        _isLoadingMedia = false;
      });
    }
  }

  @override
  void didUpdateWidget(TikTokPost oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.post['id'] != oldWidget.post['id'] ||
        widget.isCurrent != oldWidget.isCurrent) {
      _handleVideoPlayback();
    }

    if (!oldWidget.isVideoPreloaded &&
        widget.isVideoPreloaded &&
        !_isVideoInitialized) {
      _usePreloadedVideo();
    }
  }

  void _handleVideoPlayback() {
    if (!_isVideoInitialized || _videoController == null || _showLoadingError) {
      return;
    }

    if (widget.isCurrent) {
      if (!_isVideoPlaying) {
        _videoController!.play();
        setState(() => _isVideoPlaying = true);
      }
    } else {
      if (_isVideoPlaying) {
        _videoController!.pause();
        setState(() => _isVideoPlaying = false);
      }
    }
  }

  void _toggleVideoPlayback() {
    if (!_isVideoInitialized || _videoController == null || _showLoadingError) {
      return;
    }
    if (_isVideoPlaying) {
      _videoController!.pause();
      setState(() => _isVideoPlaying = false);
    } else {
      _videoController!.play();
      setState(() => _isVideoPlaying = true);
    }
  }

// Update the _joinLiveStream method in TikTokPost class to be simpler:
  Future<void> _joinLiveStream(Map<String, dynamic> post) async {
    try {
      final postId = post['id']?.toString() ?? '';
      final hostName = widget.displayName;

      if (postId.isEmpty) {
        return;
      }

      // Use the simple join method
      final liveProvider =
          Provider.of<LiveStreamProvider>(context, listen: false);
      await liveProvider.joinSimpleLiveStream(
        context,
        postId,
        {
          'host': hostName,
          'title': post['content']?.toString() ?? 'Live Stream',
          'viewers': post['live_viewers'] ?? 0,
        },
      );
    } catch (e) {
      print('❌ Error joining live stream: $e');
    }
  }

  @override
  void dispose() {
    final postId = widget.post['id']?.toString() ?? '';
    if (!widget.isVideoPreloaded ||
        !widget.videoPreloader.isVideoPreloaded(postId)) {
      _videoController?.dispose();
      _chewieController?.dispose();
    }
    _imagePageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;
    final user = post['user'] ?? {};
    final isVideo = post['post_type'] == 'video';
    final isImage = post['post_type'] == 'image';
    final isText = post['post_type'] == 'text';
    final isLive = post['post_type'] == 'live' && (post['is_live'] ?? false);
    final liveViewers = post['live_viewers'] ?? 0;

    final content = post['content']?.toString() ?? '';
    final likesCount = post['likes_count'] ?? 0;
    final commentsCount = post['comments_count'] ?? 0;
    final mediaUrls = post['media_urls'] ?? [];
    final mediaUrl = post['media_url']?.toString();
    final hasMultipleImages = mediaUrls.length > 1;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 600;

    if (isDesktop) {
      return _buildDesktopPost();
    }

    return Container(
      color: widget.isDarkMode ? Colors.black : Colors.white,
      child: Stack(
        children: [
          // FULL SCREEN MEDIA CONTENT
          Container(
            width: double.infinity,
            height: double.infinity,
            color: widget.isDarkMode ? Colors.black : Colors.white,
            child: _buildMediaContent(
                post, isVideo, isImage, isText, isLive, hasMultipleImages),
          ),

          if (_isLoadingMedia && !widget.isVideoPreloaded)
            Positioned.fill(
              child: Container(
                color: widget.isDarkMode ? Colors.black54 : Colors.white54,
                child: Center(
                  child: CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(
                      widget.isDarkMode ? Colors.white : AppColors.primaryBlue,
                    ),
                  ),
                ),
              ),
            ),

          // VIDEO PLAY/PAUSE OVERLAY
          if (isVideo && !_showLoadingError && !_isLoadingMedia)
            Positioned.fill(
              child: GestureDetector(
                onTap: _toggleVideoPlayback,
                child: Container(
                  color: Colors.transparent,
                  child: Center(
                    child: AnimatedOpacity(
                      opacity: _isVideoPlaying ? 0 : 0.7,
                      duration: const Duration(milliseconds: 300),
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isVideoPlaying ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                          size: 36,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // LIVE STREAM HEADER
// SIMPLIFIED LIVE STREAM HEADER
          if (isLive)
            Positioned(
              top: MediaQuery.of(context).padding.top + 10,
              left: 12,
              right: 12,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Simple join button
                  GestureDetector(
                    onTap: () => _joinLiveStream(post),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryBlue.withOpacity(0.4),
                            blurRadius: 8,
                            spreadRadius: 1,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.circle,
                            color: Colors.white,
                            size: 8,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'LIVE • ${_formatCount(liveViewers)} viewers',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // BOTTOM RIGHT: ACTION BUTTONS (Hidden for live streams)
          if (!isLive)
            Positioned(
              right: 12,
              bottom: 80,
              child: Column(
                children: [
                  // Profile Picture with Follow Button
                  GestureDetector(
                    onTap: widget.onProfileTap,
                    child: Column(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          padding: const EdgeInsets.all(1.5),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                AppColors.primaryBlue,
                                Color.fromARGB(255, 0, 110, 255),
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                blurRadius: 6,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: CircleAvatar(
                            radius: 18,
                            backgroundColor: widget.isDarkMode
                                ? Colors.grey[900]
                                : Colors.grey[300],
                            child: _buildProfilePicture(user),
                          ),
                        ),
                        const SizedBox(height: 4),
                        GestureDetector(
                          onTap: widget.onFollow,
                          child: Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: widget.isFollowing
                                  ? Colors.green
                                  : AppColors.primaryBlue,
                              borderRadius: BorderRadius.circular(14),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                              border: Border.all(
                                color: Colors.white.withOpacity(0.5),
                                width: widget.isFollowing ? 1 : 0,
                              ),
                            ),
                            child: Icon(
                              widget.isFollowing ? Icons.check : Icons.add,
                              color: Colors.white,
                              size: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Like Button
                  _buildActionButton(
                    icon:
                        widget.isLiked ? Icons.favorite : Icons.favorite_border,
                    count: likesCount,
                    color: widget.isLiked ? Colors.red : Colors.white,
                    onTap: widget.onLike,
                    isLikeButton: true,
                  ),

                  const SizedBox(height: 20),

                  // Comment Button
                  _buildActionButton(
                    icon: Icons.comment_outlined,
                    count: commentsCount,
                    color: Colors.white,
                    onTap: widget.onComment,
                  ),

                  const SizedBox(height: 20),

                  // Share Button
                  _buildActionButton(
                    icon: Icons.share_outlined,
                    count: 0,
                    color: Colors.white,
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Share ${widget.displayName}\'s post'),
                          backgroundColor: AppColors.primaryBlue,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          // BOTTOM LEFT: USER INFO & DESCRIPTION

          Positioned(
            left: 12,
            bottom: 80,
            child: SizedBox(
              width: MediaQuery.of(context).size.width * 0.65,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: widget.onProfileTap,
                    child: Row(
                      children: [
                        Text(
                          widget.displayName,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            shadows: [
                              Shadow(
                                color: Colors.black,
                                blurRadius: 6,
                                offset: const Offset(1, 1),
                              ),
                            ],
                          ),
                        ),
                        if (isLive) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppColors.primaryBlue,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primaryBlue,
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Row(
                              children: [
                                Icon(Icons.circle,
                                    color: Colors.white, size: 8),
                                SizedBox(width: 5),
                                Text(
                                  'LIVE NOW',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    content,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      shadows: [
                        const Shadow(
                          color: Colors.black,
                          blurRadius: 4,
                          offset: Offset(1, 1),
                        ),
                      ],
                    ),
                    maxLines: isLive ? 2 : 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  if (content.length > 100 || _showDescription)
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _showDescription = !_showDescription;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.5),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _showDescription ? 'Show less' : 'Show more',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            Icon(
                              _showDescription
                                  ? Icons.expand_less
                                  : Icons.expand_more,
                              color: Colors.white70,
                              size: 14,
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (_showDescription && content.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(top: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.2),
                        ),
                      ),
                      child: Text(
                        content,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          // IMAGE INDICATORS FOR MULTIPLE IMAGES
          if (hasMultipleImages && mediaUrls.length > 1)
            Positioned(
              bottom: 140,
              left: 0,
              right: 0,
              child: Container(
                alignment: Alignment.center,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(mediaUrls.length, (index) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _currentImageIndex == index ? 12 : 6,
                      height: 6,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        color: _currentImageIndex == index
                            ? Colors.white
                            : Colors.white.withOpacity(0.5),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.3),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ),

          // TAP TO JOIN HINT FOR LIVE STREAMS
          if (isLive)
            Positioned(
              bottom: 40,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                color: Colors.black.withOpacity(0.5),
                child: Column(
                  children: [
                    const Text(
                      'Tap anywhere to join the live stream',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Icon(
                      Icons.touch_app,
                      color: Colors.white.withOpacity(0.8),
                      size: 16,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDesktopPost() {
    final post = widget.post;
    final isVideo = post['post_type'] == 'video';
    final isImage = post['post_type'] == 'image';
    final isText = post['post_type'] == 'text';
    final isLive = post['post_type'] == 'live' && (post['is_live'] ?? false);
    final content = post['content']?.toString() ?? '';
    final likesCount = post['likes_count'] ?? 0;
    final commentsCount = post['comments_count'] ?? 0;
    final liveViewers = post['live_viewers'] ?? 0;

    return Container(
      margin: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: widget.isDarkMode ? Colors.grey[900] : Colors.grey[100],
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header - Simplified for live streams
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (isLive)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${_formatCount(liveViewers)} viewers',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          widget.isLiked
                              ? Icons.favorite
                              : Icons.favorite_border,
                          color: widget.isLiked
                              ? Colors.red
                              : (widget.isDarkMode
                                  ? Colors.white54
                                  : Colors.black54),
                        ),
                        onPressed: widget.onLike,
                      ),
                      Text(
                        _formatCount(likesCount),
                        style: TextStyle(
                          color: widget.isDarkMode
                              ? Colors.white54
                              : Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 20),
                      IconButton(
                        icon: Icon(
                          Icons.comment_outlined,
                          color: widget.isDarkMode
                              ? Colors.white54
                              : Colors.black54,
                        ),
                        onPressed: widget.onComment,
                      ),
                      Text(
                        _formatCount(commentsCount),
                        style: TextStyle(
                          color: widget.isDarkMode
                              ? Colors.white54
                              : Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                if (isLive)
                  ElevatedButton(
                    onPressed: () => _joinLiveStream(post),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.play_arrow, size: 16, color: Colors.white),
                        SizedBox(width: 8),
                        Text(
                          'JOIN',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Media content
          Expanded(
            child: GestureDetector(
              onTap: isLive ? () => _joinLiveStream(post) : null,
              child: Container(
                decoration: BoxDecoration(
                  color: widget.isDarkMode ? Colors.black : Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(16),
                  ),
                ),
                child: isLive
                    ? _buildLiveStreamContent(post)
                    : _buildMediaContent(
                        post, isVideo, isImage, isText, false, false),
              ),
            ),
          ),

          // Actions (hidden for live streams)
          if (!isLive)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(
                      widget.isLiked ? Icons.favorite : Icons.favorite_border,
                      color: widget.isLiked
                          ? AppColors.primaryBlue
                          : (widget.isDarkMode
                              ? Colors.white54
                              : Colors.black54),
                    ),
                    onPressed: widget.onLike,
                  ),
                  Text(
                    _formatCount(likesCount),
                    style: TextStyle(
                      color:
                          widget.isDarkMode ? Colors.white54 : Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(width: 20),
                  IconButton(
                    icon: Icon(
                      Icons.comment_outlined,
                      color:
                          widget.isDarkMode ? Colors.white54 : Colors.black54,
                    ),
                    onPressed: widget.onComment,
                  ),
                  Text(
                    _formatCount(commentsCount),
                    style: TextStyle(
                      color:
                          widget.isDarkMode ? Colors.white54 : Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

          // Caption
          Padding(
            padding: EdgeInsets.fromLTRB(12, isLive ? 12 : 0, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isLive)
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: widget.isDarkMode
                              ? Colors.grey[800]
                              : Colors.grey[300],
                        ),
                        child: Center(
                          child: Text(
                            widget.displayName.substring(0, 1).toUpperCase(),
                            style: TextStyle(
                              color: widget.isDarkMode
                                  ? Colors.white
                                  : Colors.black,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.displayName,
                              style: TextStyle(
                                color: widget.isDarkMode
                                    ? Colors.white
                                    : Colors.black,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            if (content.isNotEmpty)
                              Text(
                                content,
                                style: TextStyle(
                                  color: widget.isDarkMode
                                      ? Colors.white70
                                      : Colors.black54,
                                  fontSize: 12,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                          ],
                        ),
                      ),
                    ],
                  )
                else if (content.isNotEmpty)
                  Text(
                    content,
                    style: TextStyle(
                      color: widget.isDarkMode ? Colors.white : Colors.black,
                      fontSize: 13,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

// Add this helper method for live stream content
  Widget _buildLiveStreamContent(Map<String, dynamic> post) {
    final user = post['user'] ?? {};
    final hostName = widget.displayName;
    final liveViewers = post['live_viewers'] ?? 0;

    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Host profile picture
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryBlue,
                  width: 2,
                ),
              ),
              child: ClipOval(
                child: Container(
                  color: Colors.white,
                  child: _buildProfilePicture(user),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Host name
            Text(
              hostName,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // Viewer count
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.people,
                    color: Colors.white70,
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${_formatCount(liveViewers)} watching',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),

            // Join button (centered in the content area)
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue,
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Text(
                'Tap to Join Live Stream',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

// Helper method to build profile picture
  Widget _buildProfilePicture(Map<String, dynamic> user) {
    final profilePic = user['profile_picture']?.toString();
    final displayName = widget.displayName;

    if (profilePic != null && profilePic.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: CachedNetworkImage(
          imageUrl: profilePic,
          fit: BoxFit.cover,
          width: 80,
          height: 80,
          placeholder: (context, url) => Container(
            color: widget.isDarkMode ? Colors.grey[800] : Colors.grey[300],
            child: Center(
              child: Text(
                displayName.isNotEmpty
                    ? displayName.substring(0, 1).toUpperCase()
                    : 'U',
                style: TextStyle(
                  color: widget.isDarkMode ? Colors.white : Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ),
          ),
          errorWidget: (context, url, error) => Container(
            color: widget.isDarkMode ? Colors.grey[800] : Colors.grey[300],
            child: Center(
              child: Text(
                displayName.isNotEmpty
                    ? displayName.substring(0, 1).toUpperCase()
                    : 'U',
                style: TextStyle(
                  color: widget.isDarkMode ? Colors.white : Colors.black,
                  fontWeight: FontWeight.bold,
                  fontSize: 24,
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      return Center(
        child: Text(
          displayName.isNotEmpty
              ? displayName.substring(0, 1).toUpperCase()
              : 'U',
          style: TextStyle(
            color: widget.isDarkMode ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
            fontSize: 24,
          ),
        ),
      );
    }
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    } else if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }

  Widget _buildActionButton({
    required IconData icon,
    required int count,
    required Color color,
    required VoidCallback onTap,
    bool isLikeButton = false,
  }) {
    final buttonColor = isLikeButton && widget.isLiked ? Colors.red : color;

    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.2)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(
              icon,
              color: buttonColor,
              size: 20,
            ),
          ),
          const SizedBox(height: 3),
          if (count > 0)
            Text(
              _formatCount(count),
              style: TextStyle(
                color: buttonColor,
                fontSize: 10,
                fontWeight: FontWeight.w600,
                shadows: [
                  const Shadow(
                    color: Colors.black,
                    blurRadius: 2,
                    offset: Offset(1, 1),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMediaContent(Map<String, dynamic> post, bool isVideo,
      bool isImage, bool isText, bool isLive, bool hasMultipleImages) {
    final mediaUrls = post['media_urls'] ?? [];
    final mediaUrl = post['media_url']?.toString();
    final bgColor = post['bg_color']?.toString();
    final title = post['content']?.toString() ?? '';
    final hostName = widget.displayName;
    final liveViewers = post['live_viewers'] ?? 0;
    final user = post['user'] ?? {}; // Get user from post

    // VIDEO CONTENT
    if (isVideo && mediaUrl != null && mediaUrl.isNotEmpty) {
      if (_isVideoInitialized &&
          _chewieController != null &&
          !_showLoadingError) {
        return Container(
          color: widget.isDarkMode ? Colors.black : Colors.white,
          child: Center(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width,
                maxHeight: MediaQuery.of(context).size.height * 0.8,
              ),
              child: AspectRatio(
                aspectRatio: _videoController!.value.aspectRatio,
                child: Chewie(controller: _chewieController!),
              ),
            ),
          ),
        );
      } else if (_showLoadingError) {
        return Container(
          color: widget.isDarkMode ? Colors.black : Colors.white,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.error_outline,
                  color: widget.isDarkMode ? Colors.white54 : Colors.black54,
                  size: 50,
                ),
                const SizedBox(height: 10),
                Text(
                  'Video failed to load',
                  style: TextStyle(
                    color: widget.isDarkMode ? Colors.white54 : Colors.black54,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _initializeVideo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                  ),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        );
      } else {
        return Container(
          color: widget.isDarkMode ? Colors.black : Colors.white,
          child: Center(
            child: widget.isVideoPreloaded
                ? Container()
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          widget.isDarkMode ? Colors.white : Colors.black,
                        ),
                        strokeWidth: 2.0,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Loading video...',
                        style: TextStyle(
                          color: widget.isDarkMode
                              ? Colors.white70
                              : Colors.black54,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      }
    }
    // IMAGE CONTENT
    else if (isImage &&
        (mediaUrls.isNotEmpty || (mediaUrl != null && mediaUrl.isNotEmpty))) {
      final images = mediaUrls.isNotEmpty ? mediaUrls : [mediaUrl];

      return Container(
        color: widget.isDarkMode ? Colors.black : Colors.white,
        child: GestureDetector(
          onTap: () {
            if (hasMultipleImages && images.isNotEmpty) {
              final int nextIndex =
                  ((_currentImageIndex + 1) % images.length) as int;
              _imagePageController.animateToPage(
                nextIndex,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
              );
            }
          },
          child: hasMultipleImages
              ? _buildMultipleImages(images.cast<String>())
              : _buildSingleImage(images.first as String),
        ),
      );
    }
    // TEXT CONTENT
    else if (isText && post['content'] != null) {
      return GestureDetector(
        onTap: () {
          setState(() {
            _showDescription = !_showDescription;
          });
        },
        child: Container(
          color: widget.isDarkMode ? Colors.black : Colors.white,
          child: Center(
            child: Container(
              width: MediaQuery.of(context).size.width * 0.85,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.7,
              ),
              padding: const EdgeInsets.all(30),
              decoration: BoxDecoration(
                color: _parseColor(bgColor) ??
                    (widget.isDarkMode ? Colors.black : Colors.white),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withOpacity(0.3),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 15,
                    spreadRadius: 2,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Quote icon
                    Icon(
                      Icons.format_quote,
                      color: _getTextColor(bgColor) ??
                          (widget.isDarkMode ? Colors.white : Colors.black),
                      size: 45,
                    ),
                    const SizedBox(height: 25),

                    // Text content
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w500,
                        color: _getTextColor(bgColor) ??
                            (widget.isDarkMode ? Colors.white : Colors.black),
                        height: 1.8,
                        letterSpacing: 0.5,
                      ),
                    ),

                    const SizedBox(height: 25),

                    // Bottom decorative element
                    Container(
                      width: 80,
                      height: 3,
                      color: _getTextColor(bgColor) ??
                          (widget.isDarkMode ? Colors.white : Colors.black),
                      margin: const EdgeInsets.only(top: 25),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    // LIVE STREAM CONTENT

    else if (isLive) {
      return GestureDetector(
        onTap: () => _joinLiveStream(post),
        child: Container(
          color: Colors.black,
          child: Stack(
            children: [
              // Background gradient
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.red.withOpacity(0.3),
                      Colors.black,
                    ],
                  ),
                ),
              ),

              // Host profile picture
              Positioned(
                top: 40,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primaryBlue,
                          width: 3,
                        ),
                      ),
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: Colors.white,
                        child: _buildProfilePicture(user),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      hostName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              // Live indicator
              Positioned(
                top: 20,
                left: 20,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.red,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Text(
                        'LIVE',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_formatCount(liveViewers)} viewers',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Stream title
              Positioned(
                bottom: 120,
                left: 20,
                right: 20,
                child: Text(
                  title.isNotEmpty ? title : 'Live Stream',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),

              // Simple Join button
              Positioned(
                bottom: 40,
                left: 50,
                right: 50,
                child: Container(
                  height: 50,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primaryBlue.withOpacity(0.5),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.play_arrow, color: Colors.white, size: 20),
                        SizedBox(width: 8),
                        Text(
                          'JOIN LIVE STREAM',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Simple tap hint
              Positioned(
                bottom: 20,
                left: 0,
                right: 0,
                child: const Text(
                  'Tap anywhere to join',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    // FALLBACK CONTENT
    else {
      return Container(
        color: widget.isDarkMode ? Colors.black : Colors.white,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.article_outlined,
                color: widget.isDarkMode ? Colors.white54 : Colors.black54,
                size: 60,
              ),
              const SizedBox(height: 20),
              Text(
                title.isNotEmpty ? title : 'No content available',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: widget.isDarkMode ? Colors.white54 : Colors.black54,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                ),
                child: const Text('Refresh'),
              ),
            ],
          ),
        ),
      );
    }
  }

  Color? _parseColor(String? hexColor) {
    if (hexColor == null || hexColor.isEmpty) return null;
    try {
      var color = hexColor.replaceAll('#', '');
      if (color.length == 6) {
        color = 'FF$color';
      }
      return Color(int.parse(color, radix: 16));
    } catch (e) {
      return null;
    }
  }

  Color? _getTextColor(String? bgColor) {
    final color = _parseColor(bgColor);
    if (color == null) return null;
    final luminance = color.computeLuminance();
    return luminance > 0.5 ? Colors.black : Colors.white;
  }

  Widget _buildSingleImage(String imageUrl) {
    return Container(
      color: widget.isDarkMode ? Colors.black : Colors.white,
      child: Center(
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width,
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: CachedNetworkImage(
            imageUrl: imageUrl,
            fit: BoxFit.contain,
            placeholder: (context, url) => Container(
              color: widget.isDarkMode ? Colors.black : Colors.white,
              child: Center(
                child: CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(
                    widget.isDarkMode ? Colors.white : Colors.black,
                  ),
                  strokeWidth: 2.0,
                ),
              ),
            ),
            errorWidget: (context, url, error) {
              return Container(
                color: widget.isDarkMode ? Colors.black : Colors.white,
                child: Center(
                  child: Icon(
                    Icons.broken_image,
                    color: widget.isDarkMode ? Colors.white54 : Colors.black54,
                    size: 50,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMultipleImages(List<String> images) {
    return Container(
      color: widget.isDarkMode ? Colors.black : Colors.white,
      child: Center(
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width,
            maxHeight: MediaQuery.of(context).size.height * 0.8,
          ),
          child: Stack(
            children: [
              PageView.builder(
                controller: _imagePageController,
                onPageChanged: (index) {
                  setState(() {
                    _currentImageIndex = index;
                  });
                },
                itemCount: images.length,
                itemBuilder: (context, index) {
                  return _buildSingleImage(images[index]);
                },
              ),
              Positioned(
                top: 20,
                right: 20,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_currentImageIndex + 1}/${images.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============ CommentsBottomSheet ============
class CommentsBottomSheet extends StatefulWidget {
  final Map<String, dynamic> post;
  final bool isDarkMode;

  const CommentsBottomSheet({
    super.key,
    required this.post,
    required this.isDarkMode,
  });

  @override
  State<CommentsBottomSheet> createState() => _CommentsBottomSheetState();
}

class _CommentsBottomSheetState extends State<CommentsBottomSheet> {
  final TextEditingController _commentController = TextEditingController();
  final PostService _postService = PostService();
  List<dynamic> _comments = [];
  bool _isLoading = true;
  bool _isPosting = false;
  final FocusNode _commentFocusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _loadComments();
  }

  @override
  void dispose() {
    _commentFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadComments() async {
    try {
      _comments = await _postService.getComments(widget.post['id'].toString());
    } catch (e) {
      print('❌ Error loading comments: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addComment() async {
    final content = _commentController.text.trim();
    if (content.isEmpty || _isPosting) return;

    setState(() => _isPosting = true);
    try {
      final postProvider = Provider.of<PostProvider>(context, listen: false);
      final success = await postProvider.addComment(
        postId: widget.post['id'].toString(),
        content: content,
      );
      if (success) {
        _commentController.clear();
        await _loadComments();
        _commentFocusNode.unfocus();
      }
    } catch (e) {
      print('❌ Error adding comment: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: AppColors.primaryBlue,
        ),
      );
    } finally {
      setState(() => _isPosting = false);
    }
  }

  String _getDisplayName(Map<String, dynamic>? user) {
    if (user == null) return 'User';

    final firstName = user['first_name']?.toString() ?? '';
    final lastName = user['last_name']?.toString() ?? '';
    final fullName = '$firstName $lastName'.trim();

    return fullName.isNotEmpty ? fullName : 'User';
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.viewInsets.bottom;
    final isKeyboardOpen = bottomPadding > 0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      height: mediaQuery.size.height * (isKeyboardOpen ? 0.95 : 0.85),
      decoration: BoxDecoration(
        color: widget.isDarkMode ? Colors.black : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: widget.isDarkMode ? Colors.white10 : Colors.black12,
                ),
              ),
            ),
            child: Row(
              children: [
                Text(
                  "Comments",
                  style: TextStyle(
                    color: widget.isDarkMode ? Colors.white : Colors.black,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Spacer(),
                Text(
                  '${widget.post['comments_count'] ?? 0}',
                  style: TextStyle(
                    color: widget.isDarkMode ? Colors.white70 : Colors.black54,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 16),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(
                    Icons.close,
                    color: widget.isDarkMode ? Colors.white : Colors.black,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation(
                        widget.isDarkMode ? Colors.white : Colors.black,
                      ),
                    ),
                  )
                : _comments.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.comment_outlined,
                              size: 60,
                              color: widget.isDarkMode
                                  ? Colors.white54
                                  : Colors.black54,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No comments yet',
                              style: TextStyle(
                                color: widget.isDarkMode
                                    ? Colors.white70
                                    : Colors.black54,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Be the first to comment',
                              style: TextStyle(
                                color: widget.isDarkMode
                                    ? Colors.white54
                                    : Colors.black54,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      )
                    : SingleChildScrollView(
                        child: Column(
                          children: [
                            ListView.builder(
                              physics: const NeverScrollableScrollPhysics(),
                              shrinkWrap: true,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 8),
                              itemCount: _comments.length,
                              itemBuilder: (context, index) {
                                final comment = _comments[index];
                                final user = comment['user'] ?? {};
                                final displayName = _getDisplayName(user);

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 16),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: widget.isDarkMode
                                            ? Colors.grey[800]
                                            : Colors.grey[300],
                                        child: Text(
                                          displayName
                                              .substring(0, 1)
                                              .toUpperCase(),
                                          style: TextStyle(
                                            color: widget.isDarkMode
                                                ? Colors.white
                                                : Colors.black,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Text(
                                                  displayName,
                                                  style: TextStyle(
                                                    color: widget.isDarkMode
                                                        ? Colors.white
                                                        : Colors.black,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  _formatDate(
                                                      comment['created_at']),
                                                  style: TextStyle(
                                                    color: widget.isDarkMode
                                                        ? Colors.white70
                                                        : Colors.black54,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              comment['content'] ?? '',
                                              style: TextStyle(
                                                color: widget.isDarkMode
                                                    ? Colors.white
                                                    : Colors.black,
                                                fontSize: 14,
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
                            SizedBox(height: isKeyboardOpen ? 80 : 0),
                          ],
                        ),
                      ),
          ),
          Container(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 12,
              bottom: mediaQuery.viewInsets.bottom > 0
                  ? mediaQuery.viewInsets.bottom + 12
                  : mediaQuery.padding.bottom + 12,
            ),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: widget.isDarkMode ? Colors.white10 : Colors.black12,
                ),
              ),
              color: widget.isDarkMode ? Colors.black : Colors.white,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color:
                          widget.isDarkMode ? Colors.white10 : Colors.black12,
                      borderRadius: BorderRadius.circular(25),
                    ),
                    child: TextField(
                      controller: _commentController,
                      focusNode: _commentFocusNode,
                      style: TextStyle(
                        color: widget.isDarkMode ? Colors.white : Colors.black,
                        fontSize: 14,
                      ),
                      decoration: InputDecoration(
                        hintText: "Add a comment...",
                        hintStyle: TextStyle(
                          color: widget.isDarkMode
                              ? Colors.white70
                              : Colors.black54,
                        ),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.all(0),
                      ),
                      maxLines: null,
                      onSubmitted: (_) => _addComment(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _isPosting
                    ? CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation(
                          widget.isDarkMode ? Colors.white : Colors.black,
                        ),
                      )
                    : IconButton(
                        icon: Icon(
                          Icons.send,
                          color:
                              widget.isDarkMode ? Colors.white : Colors.black,
                        ),
                        onPressed: _addComment,
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return '';
    try {
      final date = DateTime.parse(dateString);
      final now = DateTime.now();
      final difference = now.difference(date);
      if (difference.inSeconds < 60) return 'Just now';
      if (difference.inMinutes < 60) return '${difference.inMinutes}m';
      if (difference.inHours < 24) return '${difference.inHours}h';
      if (difference.inDays < 7) return '${difference.inDays}d';
      if (difference.inDays < 30) return '${(difference.inDays / 7).floor()}w';
      if (difference.inDays < 365) {
        return '${(difference.inDays / 30).floor()}mo';
      }
      return '${date.day}/${date.month}/${date.year}';
    } catch (e) {
      return '';
    }
  }
}
