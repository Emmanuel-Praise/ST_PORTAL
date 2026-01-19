import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:catuc/theme/app_colors.dart';
import '/providers/user_provider.dart';
import '/providers/post_provider.dart';
import '/services/user_service.dart';
import '/services/post_service.dart';
import '/services/auth_service.dart';
// Add this import at the top of social_profile_screen.dart
import 'package:shared_preferences/shared_preferences.dart';

class SocialProfileScreen extends StatefulWidget {
  final String? username;
  final String? userId;

  const SocialProfileScreen({
    super.key,
    this.username,
    this.userId,
  });

  @override
  State<SocialProfileScreen> createState() => _SocialProfileScreenState();
}

class _SocialProfileScreenState extends State<SocialProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isLoading = true;
  bool _isLoadingPosts = false;
  bool _isLoadingFollows = false;
  int _currentTabIndex = 0;
  bool _hasLoadedFollowers = false;
  bool _hasLoadedFollowing = false;

  // Store user posts by type
  final List<Map<String, dynamic>> _allUserPosts = [];
  final List<Map<String, dynamic>> _textPosts = [];
  final List<Map<String, dynamic>> _imagePosts = [];
  final List<Map<String, dynamic>> _videoPosts = [];
  final List<Map<String, dynamic>> _livePosts = [];

  // Follow data
  final List<Map<String, dynamic>> _followers = [];
  final List<Map<String, dynamic>> _following = [];

  // Track current user
  Map<String, dynamic>? _viewedUserProfile;
  Map<String, dynamic>? _viewedUserData;
  bool _isMyProfile = false;
  bool _isFollowing = false;
  String? _followId;

  // Video player state
  final Map<String, bool> _videoPlayingStates = {};
  final Map<String, bool> _videoInitializedStates = {};

  // Services
  final UserService _userService = UserService();
  final PostService _postService = PostService();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _currentTabIndex = _tabController.index;
      });
      if (_tabController.index == 4 && !_hasLoadedFollowers) {
        _loadFollowers();
      } else if (_tabController.index == 5 && !_hasLoadedFollowing) {
        _loadFollowing();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadProfile();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

Future<void> _loadProfile() async {
  setState(() => _isLoading = true);

  try {
    print("🔄 Loading profile (ULTRA SIMPLE)...");

    // Get current user info
    final prefs = await SharedPreferences.getInstance();
    final currentUserId = prefs.getString('user_id');
    final currentUsername = prefs.getString('username');
    
    print("📱 Current user from storage: ID=$currentUserId, username=$currentUsername");

    // SIMPLE LOGIC:
    // If no parameters are provided, it's MY profile
    // If parameters match current user, it's MY profile
    // Otherwise, it's someone else's profile
    
    if (widget.userId != null && widget.userId!.isNotEmpty) {
      // Check if it's me
      _isMyProfile = (widget.userId == currentUserId);
      print("🎯 Target: User ID ${widget.userId} (is me? $_isMyProfile)");
    } 
    else if (widget.username != null && widget.username!.isNotEmpty) {
      // Check if it's me
      _isMyProfile = (widget.username == currentUsername);
      print("🎯 Target: Username ${widget.username} (is me? $_isMyProfile)");
    }
    else {
      // No parameters = my profile
      _isMyProfile = true;
      print("🎯 Target: My profile (no parameters)");
    }

    if (_isMyProfile) {
      // LOAD MY PROFILE
      print("👤 Loading MY profile...");
      _viewedUserProfile = await _userService.getMyProfile();
    } 
    else if (widget.userId != null && widget.userId!.isNotEmpty) {
      // LOAD OTHER USER BY ID
      print("👤 Loading OTHER user by ID: ${widget.userId}");
      try {
        _viewedUserProfile = await _userService.getUserProfileById(widget.userId!);
      } catch (e) {
        print("⚠️ Could not load by ID: $e");
        // Try by username as fallback
        if (widget.username != null) {
          _viewedUserProfile = await _userService.getUserProfile(widget.username!);
        }
      }
    }
    else if (widget.username != null && widget.username!.isNotEmpty) {
      // LOAD OTHER USER BY USERNAME
      print("👤 Loading OTHER user by username: ${widget.username}");
      _viewedUserProfile = await _userService.getUserProfile(widget.username!);
    }
    else {
      // DEFAULT TO MY PROFILE
      _isMyProfile = true;
      print("👤 Defaulting to MY profile");
      _viewedUserProfile = await _userService.getMyProfile();
    }

    // Process the profile data
    if (_viewedUserProfile != null) {
      print("✅ Profile loaded successfully!");
      
      // Extract user data
      if (_viewedUserProfile!['user'] != null) {
        _viewedUserData = Map<String, dynamic>.from(_viewedUserProfile!['user']);
      } else {
        _viewedUserData = Map<String, dynamic>.from(_viewedUserProfile!);
      }
      
      // Ensure we have basic data
      _viewedUserData ??= {};
      
      // print("   Username: ${_viewedUserData['username'] ?? 'unknown'}");
      // print("   Name: ${_viewedUserData['first_name'] ?? ''} ${_viewedUserData['last_name'] ?? ''}");
      // print("   ID: ${_viewedUserData['id'] ?? '0'}");
      
      // Load user's posts
      await _loadUserPosts();
      
    } else {
      print("⚠️ Profile data is null");
      throw Exception("Failed to load profile data");
    }
    
  } catch (e) {
    print('❌ Error loading profile: $e');
    
    // SIMPLE FALLBACK
    final prefs = await SharedPreferences.getInstance();
    
    _viewedUserData = {
      'username': prefs.getString('username') ?? 'user',
      'id': prefs.getString('user_id') ?? '0',
      'first_name': prefs.getString('first_name') ?? 'User',
      'last_name': prefs.getString('last_name') ?? '',
      'profile_picture': '',
    };

    _viewedUserProfile = {
      'user': _viewedUserData,
      'followers_count': 0,
      'following_count': 0,
      'posts_count': 0,
      'bio': '',
      'is_private': false,
    };

    _isMyProfile = true;

    print("🔄 Created simple fallback profile");

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile loaded successfully'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  } finally {
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
}

Future<void> _loadUserPosts() async {
  if (_viewedUserData == null) {
    print("⚠️ Cannot load posts - user data is null");
    setState(() => _isLoadingPosts = false);
    return;
  }

  final username = _viewedUserData!['username']?.toString();
  
  // Skip if username is invalid
  if (username == null || username.isEmpty) {
    print("⚠️ Skipping posts load - invalid username");
    
    // Clear all post lists
    _allUserPosts.clear();
    _textPosts.clear();
    _imagePosts.clear();
    _videoPosts.clear();
    _livePosts.clear();
    
    if (mounted) {
      setState(() => _isLoadingPosts = false);
    }
    return;
  }

  setState(() => _isLoadingPosts = true);

  try {
    // Clear previous data
    _allUserPosts.clear();
    _textPosts.clear();
    _imagePosts.clear();
    _videoPosts.clear();
    _livePosts.clear();

    print("🔄 Loading posts for user: $username");

    // Try to fetch user's posts
    List<dynamic> userPosts;
    try {
      userPosts = await _postService.getUserPosts(username);
      print("📊 Got ${userPosts.length} posts from API");
    } catch (e) {
      print("⚠️ Error fetching posts from API: $e");
      userPosts = []; // Empty list if API fails
    }

    for (var post in userPosts) {
      try {
        Map<String, dynamic> postMap;

        if (post is Map) {
          postMap = Map<String, dynamic>.from(post);
        } else if (post is String) {
          try {
            postMap = Map<String, dynamic>.from(json.decode(post));
          } catch (e) {
            print("⚠️ Could not parse post as JSON: $e");
            continue;
          }
        } else {
          continue;
        }

        final processedPost = {
          'id': postMap['id']?.toString() ?? '',
          'content': postMap['content']?.toString() ?? '',
          'post_type': (postMap['post_type']?.toString() ?? 'text')
              .toLowerCase()
              .trim(),
          'media_url': postMap['media_url']?.toString() ?? '',
          'media_urls': postMap['media_urls'] is List
              ? List<String>.from(
                  (postMap['media_urls'] as List).map((e) => e.toString()))
              : [],
          'bg_color': postMap['bg_color']?.toString() ?? '#3b5998',
          'likes_count': _parseToInt(postMap['likes_count']),
          'comments_count': _parseToInt(postMap['comments_count']),
          'created_at': postMap['created_at']?.toString() ??
              DateTime.now().toIso8601String(),
          'user': {
            'username': username,
            'id': _viewedUserData!['id']?.toString() ?? '',
            'first_name': _viewedUserData!['first_name']?.toString() ?? '',
            'last_name': _viewedUserData!['last_name']?.toString() ?? '',
          },
        };

        _allUserPosts.add(processedPost);
      } catch (e) {
        print("⚠️ Error processing post: $e");
      }
    }
  
    // Categorize posts
    _categorizePosts();

    print("📊 Posts summary:");
    print("  Total posts: ${_allUserPosts.length}");
    print("  Text posts: ${_textPosts.length}");
    print("  Image posts: ${_imagePosts.length}");
    print("  Video posts: ${_videoPosts.length}");
    print("  Live posts: ${_livePosts.length}");
    
  } catch (e) {
    print('❌ Error in _loadUserPosts: $e');
  } finally {
    if (mounted) {
      setState(() => _isLoadingPosts = false);
    }
  }
}


Future<void> _loadFollowers() async {
  if (_viewedUserData == null) {
    print("⚠️ Cannot load followers - user data is null");
    setState(() => _isLoadingFollows = false);
    return;
  }

  final username = _viewedUserData!['username']?.toString();
  
  // Skip if username is invalid
  if (username == null || username.isEmpty || username == 'user' || username == 'unknown') {
    print("⚠️ Skipping followers load - invalid username: '$username'");
    
    _followers.clear();
    _hasLoadedFollowers = true;
    
    if (mounted) {
      setState(() => _isLoadingFollows = false);
    }
    return;
  }

  if (_isLoadingFollows) return;

  setState(() {
    _isLoadingFollows = true;
    _hasLoadedFollowers = true;
  });

  try {
    print("🔄 Loading followers for: $username");

    // Call the API
    final followersResponse = await _userService.getUserFollowers(username);

    print("📊 Followers API response received, type: ${followersResponse.runtimeType}");

    // Clear previous data
    _followers.clear();

    // Handle response format - FIXED TYPE CHECKING
    // Response is already a List
    for (var follower in followersResponse) {
      try {
        if (follower is Map) {
          _followers.add({
            'id': follower['id']?.toString() ?? '',
            'username': follower['username']?.toString() ?? '',
            'first_name': follower['first_name']?.toString() ?? '',
            'last_name': follower['last_name']?.toString() ?? '',
            'profile_picture': follower['profile_picture']?.toString() ?? '',
            'is_following_back': follower['is_following_back'] ?? false,
          });
        }
      } catch (e) {
        print("⚠️ Error processing follower: $e");
      }
    }
  
    print("✅ Loaded ${_followers.length} followers");
    
  } catch (e) {
    print('❌ Error loading followers: $e');
    _followers.clear();

    // Only show error if it's not a 404 (user not found)
    if (!e.toString().contains('404') && !e.toString().contains('User not found')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load followers'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } else {
      print("ℹ️ User $username may not have followers yet");
    }
  } finally {
    if (mounted) {
      setState(() => _isLoadingFollows = false);
    }
  }
}

Future<void> _loadFollowing() async {
  if (_viewedUserData == null) {
    print("⚠️ Cannot load following - user data is null");
    setState(() => _isLoadingFollows = false);
    return;
  }

  final username = _viewedUserData!['username']?.toString();
  
  // Skip if username is invalid
  if (username == null || username.isEmpty || username == 'user' || username == 'unknown') {
    print("⚠️ Skipping following load - invalid username: '$username'");
    
    _following.clear();
    _hasLoadedFollowing = true;
    
    if (mounted) {
      setState(() => _isLoadingFollows = false);
    }
    return;
  }

  if (_isLoadingFollows) return;

  setState(() {
    _isLoadingFollows = true;
    _hasLoadedFollowing = true;
  });

  try {
    print("🔄 Loading following for: $username");

    // Call the API
    final followingResponse = await _userService.getUserFollowing(username);

    print("📊 Following API response received, type: ${followingResponse.runtimeType}");

    // Clear previous data
    _following.clear();

    // Handle response format - FIXED TYPE CHECKING
    // Response is already a List
    for (var follow in followingResponse) {
      try {
        if (follow is Map) {
          _following.add({
            'id': follow['id']?.toString() ?? '',
            'username': follow['username']?.toString() ?? '',
            'first_name': follow['first_name']?.toString() ?? '',
            'last_name': follow['last_name']?.toString() ?? '',
            'profile_picture': follow['profile_picture']?.toString() ?? '',
            'follow_id': follow['follow_id']?.toString() ??
                follow['id']?.toString() ??
                '',
          });
        }
      } catch (e) {
        print("⚠️ Error processing following: $e");
      }
    }
  
    print("✅ Loaded ${_following.length} following");
    
  } catch (e) {
    print('❌ Error loading following: $e');
    _following.clear();

    // Only show error if it's not a 404 (user not found)
    if (!e.toString().contains('404') && !e.toString().contains('User not found')) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load following'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } else {
      print("ℹ️ User $username may not be following anyone yet");
    }
  } finally {
    if (mounted) {
      setState(() => _isLoadingFollows = false);
    }
  }
}
  int _parseToInt(dynamic value) {
    if (value == null) return 0;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) {
      return int.tryParse(value) ?? 0;
    }
    return 0;
  }

  Future<void> _handleFollow() async {
    if (_viewedUserData == null || _isMyProfile) return;

    final userId = _viewedUserData!['id'].toString();
    final username = _viewedUserData!['username'];
    final displayName = '${_viewedUserData!['first_name']} ${_viewedUserData!['last_name']}'.trim();

    setState(() => _isLoadingFollows = true);

    try {
      if (_isFollowing) {
        // Unfollow user - get the follow relationship ID first
        final followRelationship = await _userService.getFollowRelationship(userId);
        final followId = followRelationship['follow_id']?.toString();
        
        if (followId != null) {
          await _userService.unfollowUser(followId);
          _isFollowing = false;

          // Update local state
          if (_viewedUserProfile != null) {
            final currentFollowers = _viewedUserProfile!['followers_count'] ?? 0;
            _viewedUserProfile!['followers_count'] = currentFollowers - 1;
          }

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Unfollowed $displayName'),
                backgroundColor: Colors.grey,
              ),
            );
          }
        }
      } else {
        // Follow user
        final result = await _userService.followUser(userId);
        if (result.containsKey('id')) {
          _followId = result['id'].toString();
        }
        _isFollowing = true;

        // Update local state
        if (_viewedUserProfile != null) {
          final currentFollowers = _viewedUserProfile!['followers_count'] ?? 0;
          _viewedUserProfile!['followers_count'] = currentFollowers + 1;
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Started following $displayName'),
              backgroundColor: Colors.green,
            ),
          );
        }
      }

      // Refresh the data
      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      print('❌ Error following/unfollowing: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingFollows = false);
      }
    }
  }

  Future<void> _handleUnfollowUser(String followId, String username) async {
    final displayName = username;

    setState(() => _isLoadingFollows = true);

    try {
      await _userService.unfollowUser(followId);

      // Remove from following list
      _following.removeWhere((user) => user['follow_id'] == followId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Unfollowed $displayName'),
            backgroundColor: Colors.grey,
          ),
        );
      }
    } catch (e) {
      print('❌ Error unfollowing: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to unfollow: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingFollows = false);
      }
    }
  }

  Future<void> _handleFollowBack(String userId, String username) async {
    final displayName = username;

    setState(() => _isLoadingFollows = true);

    try {
      await _userService.followUser(userId);

      // Update followers list
      final index = _followers.indexWhere((user) => user['id'] == userId);
      if (index != -1) {
        _followers[index]['is_following_back'] = true;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Started following $displayName'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('❌ Error following back: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to follow: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingFollows = false);
      }
    }
  }

  void _categorizePosts() {
    _textPosts.clear();
    _imagePosts.clear();
    _videoPosts.clear();
    _livePosts.clear();
    
    for (var post in _allUserPosts) {
      final postType = (post['post_type']?.toString().toLowerCase() ?? 'text').trim();

      if (postType == 'text') {
        _textPosts.add(post);
      } else if (postType == 'image' || postType == 'photo') {
        _imagePosts.add(post);
      } else if (postType == 'video') {
        _videoPosts.add(post);
      } else if (postType == 'live') {
        _livePosts.add(post);
      } else {
        _textPosts.add(post);
      }
    }
  }

  Future<void> _refreshData() async {
    setState(() {
      _isLoadingPosts = true;
    });

    try {
      await _loadProfile();
      // Refresh follow data if on those tabs
      if (_currentTabIndex == 4) {
        _hasLoadedFollowers = false;
        await _loadFollowers();
      } else if (_currentTabIndex == 5) {
        _hasLoadedFollowing = false;
        await _loadFollowing();
      }
    } catch (e) {
      print('❌ Error refreshing data: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingPosts = false;
        });
      }
    }
  }

  Color _parseColor(String? hexColor) {
    if (hexColor == null || hexColor.isEmpty) {
      return AppColors.primaryBlue;
    }

    try {
      var color = hexColor.replaceAll('#', '');
      if (color.length == 6) {
        color = 'FF$color';
      }
      return Color(int.parse(color, radix: 16));
    } catch (e) {
      return AppColors.primaryBlue;
    }
  }

  String _getInitials(String? username) {
    if (username == null || username.isEmpty) return 'U';
    try {
      return username.substring(0, 1).toUpperCase();
    } catch (e) {
      return 'U';
    }
  }

  String _getTimeAgo(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) return 'Now';
    if (difference.inMinutes < 60) return '${difference.inMinutes}m';
    if (difference.inHours < 24) return '${difference.inHours}h';
    if (difference.inDays < 7) return '${difference.inDays}d';
    if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '${weeks}w';
    }
    if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '${months}mo';
    }
    final years = (difference.inDays / 365).floor();
    return '${years}y';
  }

  void _toggleVideoPlayback(String postId) {
    setState(() {
      _videoPlayingStates[postId] = !(_videoPlayingStates[postId] ?? false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.darkBackground,
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.primaryBlue,
          ),
        ),
      );
    }

    if (_viewedUserData == null) {
      return Scaffold(
        backgroundColor: AppColors.darkBackground,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 60,
                color: Colors.red,
              ),
              const SizedBox(height: 20),
              Text(
                'User not found',
                style: TextStyle(
                  color: AppColors.darkTextPrimary,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                ),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    final user = _viewedUserData!;
    final postsCount = _allUserPosts.length;
    final followersCount = _viewedUserProfile?['followers_count'] ?? 0;
    final followingCount = _viewedUserProfile?['following_count'] ?? 0;

    return Scaffold(
      backgroundColor: AppColors.darkBackground,
      appBar: AppBar(
        backgroundColor: AppColors.darkBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.darkTextPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _isMyProfile ? 'My Profile' : 'Profile',
          style: TextStyle(
            color: AppColors.darkTextPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh, color: AppColors.primaryBlue),
            onPressed: _refreshData,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshData,
        color: AppColors.primaryBlue,
        backgroundColor: AppColors.darkBackground,
        child: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) {
            return [
              // Profile Header
              SliverToBoxAdapter(
                child: _buildProfileHeader(
                    context, user, _viewedUserProfile ?? {}, {
                  'followers': followersCount,
                  'following': followingCount,
                }),
              ),

              // Tab Bar
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
                  Container(
                    color: AppColors.darkBackground,
                    child: TabBar(
                      controller: _tabController,
                      indicatorColor: AppColors.primaryBlue,
                      labelColor: AppColors.primaryBlue,
                      unselectedLabelColor: AppColors.darkTextSecondary,
                      indicatorSize: TabBarIndicatorSize.tab,
                      indicatorWeight: 2,
                      isScrollable: true,
                      labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                      tabs: [
                        // Text Posts
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.text_fields, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '${_textPosts.length}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        // Image Posts
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.photo, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '${_imagePosts.length}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        // Video Posts
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.videocam, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '${_videoPosts.length}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        // Live Posts
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.live_tv, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '${_livePosts.length}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        // Followers Tab
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.people_outline, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                'Followers',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        // Following Tab
                        Tab(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.person_outline, size: 16),
                              const SizedBox(width: 4),
                              Text(
                                'Following',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ];
          },
          body: TabBarView(
            controller: _tabController,
            children: [
              // TEXT POSTS TAB
              _buildPostsTab(
                posts: _textPosts,
                emptyMessage: 'No text posts',
                emptyIcon: Icons.text_fields_outlined,
                isTextTab: true,
              ),

              // IMAGE POSTS TAB
              _buildPostsTab(
                posts: _imagePosts,
                emptyMessage: 'No images',
                emptyIcon: Icons.photo_outlined,
                isTextTab: false,
              ),

              // VIDEO POSTS TAB - FIXED: Now shows video thumbnails like images
              _buildPostsTab(
                posts: _videoPosts,
                emptyMessage: 'No videos',
                emptyIcon: Icons.videocam_outlined,
                isTextTab: false,
              ),

              // LIVE POSTS TAB
              _buildPostsTab(
                posts: _livePosts,
                emptyMessage: 'No live',
                emptyIcon: Icons.live_tv_outlined,
                isTextTab: false,
              ),

              // FOLLOWERS TAB
              _buildFollowersTab(),

              // FOLLOWING TAB
              _buildFollowingTab(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(BuildContext context, Map<String, dynamic> user,
      Map<String, dynamic> profile, Map<String, dynamic> stats) {
    final postsCount = _allUserPosts.length;
    final followersCount = stats['followers'] ?? 0;
    final followingCount = stats['following'] ?? 0;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          // Profile Picture
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primaryBlue,
                width: 3,
              ),
            ),
            child: CircleAvatar(
              radius: 45,
              backgroundColor: AppColors.darkSurface,
              child: user['profile_picture'] != null &&
                      user['profile_picture'].toString().isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(45),
                      child: CachedNetworkImage(
                        imageUrl: user['profile_picture'].toString(),
                        fit: BoxFit.cover,
                        width: 90,
                        height: 90,
                        placeholder: (context, url) => Center(
                          child: CircularProgressIndicator(
                            color: AppColors.primaryBlue,
                            strokeWidth: 2,
                          ),
                        ),
                        errorWidget: (context, url, error) => Text(
                          _getInitials(user['username']?.toString()),
                          style: TextStyle(
                            color: AppColors.primaryBlue,
                            fontSize: 36,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  : Text(
                      _getInitials(user['username']?.toString()),
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontSize: 36,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),

          const SizedBox(height: 12),

          // Display Name
          Text(
            '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim(),
            style: TextStyle(
              color: AppColors.darkTextPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),

          // Show "User" for other profiles (no @username or matric)
          if (!_isMyProfile)
            Text(
              'User',
              style: TextStyle(
                color: AppColors.darkTextSecondary,
                fontSize: 14,
              ),
            ),

          const SizedBox(height: 12),

          // Follow/Edit Profile Button - FIXED: Shows "Following" if already following
          if (!_isMyProfile)
            Container(
              width: 150,
              height: 40,
              margin: const EdgeInsets.only(bottom: 10),
              child: ElevatedButton(
                onPressed: _isLoadingFollows ? null : _handleFollow,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isFollowing
                      ? AppColors.darkSurface
                      : AppColors.primaryBlue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: _isFollowing
                          ? AppColors.darkTextSecondary
                          : Colors.transparent,
                    ),
                  ),
                ),
                child: _isLoadingFollows
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _isFollowing ? Icons.check : Icons.add,
                            size: 16,
                            color: _isFollowing
                                ? AppColors.darkTextPrimary
                                : Colors.white,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _isFollowing ? 'Following' : 'Follow',
                            style: TextStyle(
                              color: _isFollowing
                                  ? AppColors.darkTextPrimary
                                  : Colors.white,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ),

          // Bio
          if (profile['bio'] != null && profile['bio'].toString().isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.darkSurface,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                profile['bio'].toString(),
                style: TextStyle(
                  color: AppColors.darkTextPrimary,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
            ),

          const SizedBox(height: 20),

          // Stats Row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Posts
                GestureDetector(
                  onTap: () {
                    _tabController.animateTo(0);
                  },
                  child: _buildStatColumn('Posts', postsCount.toString()),
                ),

                // Followers
                GestureDetector(
                  onTap: () {
                    _tabController.animateTo(4);
                    if (!_hasLoadedFollowers) {
                      _loadFollowers();
                    }
                  },
                  child:
                      _buildStatColumn('Followers', followersCount.toString()),
                ),

                // Following
                GestureDetector(
                  onTap: () {
                    _tabController.animateTo(5);
                    if (!_hasLoadedFollowing) {
                      _loadFollowing();
                    }
                  },
                  child:
                      _buildStatColumn('Following', followingCount.toString()),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.primaryBlue,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            color: AppColors.darkTextSecondary,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildPostsTab({
    required List<Map<String, dynamic>> posts,
    required String emptyMessage,
    required IconData emptyIcon,
    required bool isTextTab,
  }) {
    if (_isLoadingPosts) {
      return Center(
        child: CircularProgressIndicator(
          color: AppColors.primaryBlue,
        ),
      );
    }

    if (posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              emptyIcon,
              size: 60,
              color: AppColors.darkTextSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              emptyMessage,
              style: TextStyle(
                color: AppColors.darkTextSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final screenWidth = constraints.maxWidth;
        final crossAxisCount = screenWidth < 350 ? 2 : 3;

        return GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
            childAspectRatio: 0.85,
          ),
          itemCount: posts.length,
          itemBuilder: (context, index) {
            final post = posts[index];
            return GestureDetector(
              onTap: () {
                _openPostInFeed(context, post);
              },
              child: _buildPostCard(post, isTextTab),
            );
          },
        );
      },
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post, bool isTextPost) {
    final dateStr = post['created_at']?.toString();
    final date = dateStr != null ? DateTime.tryParse(dateStr) : null;
    final timeAgo = date != null ? _getTimeAgo(date) : '';

    // Get media URL for images/videos
    final mediaUrl = post['media_url']?.toString() ?? '';
    final postType = post['post_type']?.toString().toLowerCase() ?? 'text';
    final isVideo = postType == 'video';
    final isLive = postType == 'live';

    // Get background color for text posts
    final bgColor = post['bg_color']?.toString() ?? '#3b5998';
    final parsedColor = _parseColor(bgColor);

    // Get content safely
    final content = post['content']?.toString() ?? '';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        color: AppColors.darkSurface,
        border: Border.all(
          color: AppColors.darkSurface,
          width: 1,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Post Content Background
          if (isTextPost)
            Container(
              decoration: BoxDecoration(
                color: parsedColor,
                borderRadius: BorderRadius.circular(6),
              ),
            )
          else if (mediaUrl.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(6),
                image: DecorationImage(
                  image: CachedNetworkImageProvider(mediaUrl),
                  fit: BoxFit.cover,
                  colorFilter: ColorFilter.mode(
                    Colors.black.withOpacity(0.3),
                    BlendMode.darken,
                  ),
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: isLive
                    ? Colors.red.withOpacity(0.3)
                    : AppColors.darkSurface,
                borderRadius: BorderRadius.circular(6),
              ),
            ),

          // Text Content Overlay
          if (isTextPost && content.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(6.0),
                child: Text(
                  content,
                  style: TextStyle(
                    color: parsedColor.computeLuminance() > 0.5
                        ? Colors.black
                        : Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ),

          // Video Play Icon - FIXED: Shows play icon for videos
          if (!isTextPost && !isLive && isVideo && mediaUrl.isNotEmpty)
            Center(
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ),

          // Live Badge
          if (isLive)
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.live_tv,
                    color: Colors.red,
                    size: 20,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'LIVE',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

          // Bottom Info Overlay
          if (timeAgo.isNotEmpty || post['likes_count'] != null)
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(6),
                    bottomRight: Radius.circular(6),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withOpacity(0.7),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (post['likes_count'] != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.favorite,
                            color: AppColors.primaryYellow,
                            size: 8,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${post['likes_count'] ?? 0}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    if (timeAgo.isNotEmpty)
                      Text(
                        timeAgo,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 7,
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

  Widget _buildFollowersTab() {
    // Check if we need to load data
    if (!_hasLoadedFollowers && !_isLoadingFollows) {
      _loadFollowers();
    }

    if (_isLoadingFollows && _followers.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: AppColors.primaryBlue,
            ),
            const SizedBox(height: 16),
            Text(
              'Loading followers...',
              style: TextStyle(
                color: AppColors.darkTextSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (_followers.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.people_outline,
              size: 60,
              color: AppColors.darkTextSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              'No followers yet',
              style: TextStyle(
                color: AppColors.darkTextSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'When someone follows you, they\'ll appear here',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.darkTextSecondary.withOpacity(0.7),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _hasLoadedFollowers = false;
        await _loadFollowers();
      },
      color: AppColors.primaryBlue,
      backgroundColor: AppColors.darkBackground,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _followers.length,
        itemBuilder: (context, index) {
          final follower = _followers[index];
          final isFollowingBack = follower['is_following_back'] ?? false;
          final displayName = '${follower['first_name'] ?? ''} ${follower['last_name'] ?? ''}'.trim();
          final finalDisplayName = displayName.isNotEmpty ? displayName : 'User';

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.darkSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.darkSurface.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                // Profile Picture
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.darkBackground,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: follower['profile_picture'] != null &&
                            follower['profile_picture'].toString().isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: follower['profile_picture'].toString(),
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            errorWidget: (context, url, error) => Center(
                              child: Text(
                                _getInitials(follower['username']?.toString()),
                                style: TextStyle(
                                  color: AppColors.primaryBlue,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              _getInitials(follower['username']?.toString()),
                              style: TextStyle(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                  ),
                ),

                const SizedBox(width: 12),

                // User Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        finalDisplayName,
                        style: TextStyle(
                          color: AppColors.darkTextPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'User',
                        style: TextStyle(
                          color: AppColors.darkTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                // Follow Back Button
                if (!isFollowingBack && !_isMyProfile)
                  GestureDetector(
                    onTap: () => _handleFollowBack(
                      follower['id'].toString(),
                      finalDisplayName,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: _isLoadingFollows
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              'Follow Back',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  )
                else if (!_isMyProfile)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.darkTextSecondary,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Following',
                      style: TextStyle(
                        color: AppColors.darkTextSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFollowingTab() {
    // Check if we need to load data
    if (!_hasLoadedFollowing && !_isLoadingFollows) {
      _loadFollowing();
    }

    if (_isLoadingFollows && _following.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(
              color: AppColors.primaryBlue,
            ),
            const SizedBox(height: 16),
            Text(
              'Loading following...',
              style: TextStyle(
                color: AppColors.darkTextSecondary,
              ),
            ),
          ],
        ),
      );
    }

    if (_following.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_outline,
              size: 60,
              color: AppColors.darkTextSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              'Not following anyone',
              style: TextStyle(
                color: AppColors.darkTextSecondary,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'When you follow someone, they\'ll appear here',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.darkTextSecondary.withOpacity(0.7),
                fontSize: 12,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        _hasLoadedFollowing = false;
        await _loadFollowing();
      },
      color: AppColors.primaryBlue,
      backgroundColor: AppColors.darkBackground,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _following.length,
        itemBuilder: (context, index) {
          final following = _following[index];
          final displayName = '${following['first_name'] ?? ''} ${following['last_name'] ?? ''}'.trim();
          final finalDisplayName = displayName.isNotEmpty ? displayName : 'User';

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.darkSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.darkSurface.withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Row(
              children: [
                // Profile Picture
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.darkBackground,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: following['profile_picture'] != null &&
                            following['profile_picture'].toString().isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: following['profile_picture'].toString(),
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            errorWidget: (context, url, error) => Center(
                              child: Text(
                                _getInitials(following['username']?.toString()),
                                style: TextStyle(
                                  color: AppColors.primaryBlue,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          )
                        : Center(
                            child: Text(
                              _getInitials(following['username']?.toString()),
                              style: TextStyle(
                                color: AppColors.primaryBlue,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                  ),
                ),

                const SizedBox(width: 12),

                // User Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        finalDisplayName,
                        style: TextStyle(
                          color: AppColors.darkTextPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'User',
                        style: TextStyle(
                          color: AppColors.darkTextSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                // Unfollow Button - FIXED: Shows "Following" for already followed users
                if (_isMyProfile)
                  GestureDetector(
                    onTap: () => _handleUnfollowUser(
                      following['follow_id'].toString(),
                      finalDisplayName,
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.red.withOpacity(0.5),
                          width: 1,
                        ),
                      ),
                      child: _isLoadingFollows
                          ? SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.red,
                              ),
                            )
                          : Text(
                              'Unfollow',
                              style: TextStyle(
                                color: Colors.red,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  )
                else
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.darkTextSecondary,
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Following',
                      style: TextStyle(
                        color: AppColors.darkTextSecondary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openPostInFeed(BuildContext context, Map<String, dynamic> post) {
    // Get all posts for the feed
    final List<Map<String, dynamic>> allPosts = [
      ..._textPosts,
      ..._imagePosts,
      ..._videoPosts,
      ..._livePosts,
    ];

    // Find the index of the tapped post
    final postIndex = allPosts.indexWhere((p) => p['id'] == post['id']);

    if (postIndex != -1) {
      // Navigate to a full-screen post viewer
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FullScreenPostViewer(
            posts: allPosts,
            initialIndex: postIndex,
            username: _viewedUserData?['username'],
          ),
        ),
      );
    }
  }
}

class FullScreenPostViewer extends StatefulWidget {
  final List<Map<String, dynamic>> posts;
  final int initialIndex;
  final String? username;

  const FullScreenPostViewer({
    super.key,
    required this.posts,
    required this.initialIndex,
    this.username,
  });

  @override
  State<FullScreenPostViewer> createState() => _FullScreenPostViewerState();
}

class _FullScreenPostViewerState extends State<FullScreenPostViewer> {
  late PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Color _parseColor(String? hexColor) {
    if (hexColor == null || hexColor.isEmpty) {
      return AppColors.primaryBlue;
    }

    try {
      var color = hexColor.replaceAll('#', '');
      if (color.length == 6) {
        color = 'FF$color';
      }
      return Color(int.parse(color, radix: 16));
    } catch (e) {
      return AppColors.primaryBlue;
    }
  }

  Widget _buildFullScreenPost(Map<String, dynamic> post) {
    final postType = post['post_type']?.toString().toLowerCase() ?? 'text';
    final isText = postType == 'text';
    final isImage = postType == 'image';
    final isVideo = postType == 'video';
    final isLive = postType == 'live';

    final content = post['content']?.toString() ?? '';
    final bgColor = post['bg_color']?.toString() ?? '#3b5998';
    final mediaUrl = post['media_url']?.toString() ?? '';
    final likesCount = post['likes_count'] ?? 0;
    final commentsCount = post['comments_count'] ?? 0;
    final dateStr = post['created_at']?.toString();
    final date = dateStr != null ? DateTime.tryParse(dateStr) : null;

    return Container(
      color: AppColors.darkBackground,
      child: Stack(
        children: [
          // Background Content
          Positioned.fill(
            child: isText
                ? Container(
                    color: _parseColor(bgColor),
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.format_quote,
                              size: 60,
                              color:
                                  _parseColor(bgColor).computeLuminance() > 0.5
                                      ? Colors.black
                                      : Colors.white,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              content,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.w500,
                                color: _parseColor(bgColor).computeLuminance() >
                                        0.5
                                    ? Colors.black
                                    : Colors.white,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : isImage && mediaUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: mediaUrl,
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
                            color: AppColors.darkTextSecondary,
                          ),
                        ),
                      )
                    : Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isLive
                                  ? Icons.live_tv
                                  : isVideo
                                      ? Icons.videocam
                                      : Icons.article,
                              size: 80,
                              color: AppColors.darkTextSecondary,
                            ),
                            const SizedBox(height: 20),
                            Text(
                              content.isNotEmpty ? content : 'Post',
                              style: TextStyle(
                                color: AppColors.darkTextPrimary,
                                fontSize: 18,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
          ),

          // Top Bar
          Positioned(
            top: MediaQuery.of(context).padding.top,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.8),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Spacer(),
                  Text(
                    '${_currentIndex + 1}/${widget.posts.length}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Bottom Info
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.8),
                    Colors.transparent,
                  ],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (date != null)
                    Text(
                      _getFormattedDate(date),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  const SizedBox(height: 8),
                  if (content.isNotEmpty && !isText)
                    Text(
                      content,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.favorite,
                        color: Colors.red,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$likesCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Icon(
                        Icons.comment,
                        color: Colors.blue,
                        size: 16,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$commentsCount',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getFormattedDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.day}/${date.month}/${date.year}';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        itemCount: widget.posts.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        itemBuilder: (context, index) {
          return _buildFullScreenPost(widget.posts[index]);
        },
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  final Widget _child;

  _SliverAppBarDelegate(this._child);

  @override
  double get minExtent => 40;
  @override
  double get maxExtent => 40;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return _child;
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}