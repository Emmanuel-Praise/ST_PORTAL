// lib/social/screens/social_feed_screen.dart
import 'dart:math' as Math;

import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/services/auth_service.dart';
import 'package:catuc/social/services/social_service.dart';
import 'package:catuc/social/widgets/post_viewer.dart';
import 'package:catuc/social/screens/my_profile_screen.dart';
import 'package:catuc/social/screens/create_post_screen.dart';
import 'package:catuc/social/screens/search_users_screen.dart';

class SocialFeedScreen extends StatefulWidget {
  const SocialFeedScreen({Key? key}) : super(key: key);

  @override
  State<SocialFeedScreen> createState() => _SocialFeedScreenState();
}

class _SocialFeedScreenState extends State<SocialFeedScreen> {
  late SocialService _socialService;
  List<Map<String, dynamic>> _posts = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  int _currentPage = 1;
  final int _pageSize = 10;
  Map<String, dynamic>? _myProfile;
  final PageController _pageController = PageController();
  int _currentIndex = 0;
  final Set<int> _preloadedIndices = {};

  @override
  void initState() {
    super.initState();
    _initializeService();
    _loadInitialData();
    _pageController.addListener(_handlePageChange);
  }

  void _initializeService() {
    final authService = Provider.of<AuthService>(context, listen: false);
    _socialService = SocialService(authService);
  }

  Future<void> _loadInitialData() async {
    try {
      await Future.wait([
        _loadMyProfile(),
        _loadFeed(refresh: true),
      ]);
    } catch (e) {
      print('Error loading initial data: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMyProfile() async {
    try {
      final profile = await _socialService.getMyProfile();
      setState(() {
        _myProfile = profile;
      });
    } catch (e) {
      print('Error loading profile: $e');
    }
  }

  Future<void> _loadFeed({bool refresh = false}) async {
    try {
      if (refresh) {
        setState(() {
          _isLoading = true;
          _currentPage = 1;
          _hasMore = true;
          _posts.clear();
          _preloadedIndices.clear();
        });
      } else if (_isLoadingMore) {
        return;
      }

      if (!refresh) {
        setState(() => _isLoadingMore = true);
      }

      final posts = await _socialService.getFeed();
      
      setState(() {
        if (refresh) {
          _posts = posts;
        } else {
          _posts.addAll(posts);
        }
        
        _isLoading = false;
        _isLoadingMore = false;
        _hasMore = posts.length >= _pageSize;
        
        if (posts.isNotEmpty) {
          _currentPage++;
        }
        
        // Preload first few videos
        _preloadVideos(0, Math.min(3, _posts.length));
      });
    } catch (e) {
      print('Error loading feed: $e');
      setState(() {
        _isLoading = false;
        _isLoadingMore = false;
      });
      
      // Show error snackbar
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load feed: ${e.toString()}'),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _handlePageChange() {
    final newIndex = _pageController.page?.round() ?? 0;
    
    if (newIndex != _currentIndex) {
      setState(() => _currentIndex = newIndex);
      
      // Preload videos for next 3 posts
      _preloadVideos(newIndex + 1, Math.min(newIndex + 4, _posts.length));
      
      // Load more posts when reaching near the end
      if (newIndex >= _posts.length - 3 && _hasMore && !_isLoadingMore) {
        _loadFeed();
      }
    }
  }

  void _preloadVideos(int startIndex, int endIndex) {
    for (int i = startIndex; i < endIndex; i++) {
      if (i >= 0 && i < _posts.length && !_preloadedIndices.contains(i)) {
        final post = _posts[i];
        if (post['post_type'] == 'video' && post['media_url'] != null) {
          // Mark as preloaded (actual preloading would be done in PostViewer)
          _preloadedIndices.add(i);
        }
      }
    }
  }

  Widget _buildPostViewer(int index) {
    if (index >= _posts.length) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.primaryBlue),
      );
    }

    final post = _posts[index];
    return PostViewer(
      key: ValueKey(post['id']), // Important for proper widget recycling
      post: post,
      socialService: _socialService,
      onRefresh: () => _loadFeed(refresh: true),
    );
  }

  void _navigateToMyProfile() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MyProfileScreen(socialService: _socialService),
      ),
    );
  }

  void _navigateToSearch() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SearchUsersScreen(socialService: _socialService),
      ),
    );
  }

  Future<void> _navigateToCreatePost() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreatePostScreen(socialService: _socialService),
      ),
    );

    if (result == true) {
      await _loadFeed(refresh: true);
    }
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/catuc_logo.png',
              height: 80,
              width: 80,
              fit: BoxFit.contain,
            ),
            SizedBox(height: 20),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
            ),
            SizedBox(height: 16),
            Text(
              'Loading your feed...',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyScreen() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Gradient background
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  AppColors.primaryBlue.withOpacity(0.1),
                  AppColors.primaryYellow.withOpacity(0.05),
                  Colors.black,
                ],
              ),
            ),
          ),
          
          // Content
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    'assets/images/catuc_logo.png',
                    height: 120,
                    width: 120,
                    fit: BoxFit.contain,
                  ),
                  SizedBox(height: 30),
                  Text(
                    'Welcome to CATUC Social',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Follow people and create posts to see them here.',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 16,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: _navigateToCreatePost,
                    icon: Icon(Icons.add, size: 24),
                    label: Text('Create Your First Post'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 16,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 4,
                    ),
                  ),
                  SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: _navigateToSearch,
                    icon: Icon(Icons.search, color: AppColors.primaryYellow),
                    label: Text(
                      'Find People to Follow',
                      style: TextStyle(color: AppColors.primaryYellow),
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Top bar (even in empty state)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildTopBar(),
          ),
        ],
      ),
    );
  }

// lib/social/screens/social_feed_screen.dart - Update _buildTopBar method:

Widget _buildTopBar() {
  return Container(
    padding: EdgeInsets.only(
      top: MediaQuery.of(context).padding.top + 8,
      left: 16,
      right: 16,
      bottom: 8,
    ),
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
        // Current user profile button - SIMPLIFIED
        GestureDetector(
          onTap: _navigateToMyProfile,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
              image: _myProfile?['profile_picture'] != null
                  ? DecorationImage(
                      image: NetworkImage(_getFullImageUrl(_myProfile!['profile_picture'])),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: _myProfile?['profile_picture'] == null
                ? Icon(Icons.person, color: Colors.white, size: 20)
                : null,
          ),
        ),
        SizedBox(width: 12),

        // Search bar
        Expanded(
          child: GestureDetector(
            onTap: _navigateToSearch,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(25),
                border: Border.all(color: Colors.white.withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  Icon(Icons.search, color: Colors.white70, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Search users...',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(width: 12),

        // Create post button
        GestureDetector(
          onTap: _navigateToCreatePost,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryBlue,
                  AppColors.primaryBlue.withOpacity(0.8),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryBlue.withOpacity(0.3),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(
              Icons.add,
              color: Colors.white,
              size: 24,
            ),
          ),
        ),
      ],
    ),
  );
}

// Add this helper method to the class:
String _getFullImageUrl(String? url) {
  if (url == null) return '';
  if (url.startsWith('http://') || url.startsWith('https://')) {
    return url;
  }
  if (url.startsWith('/')) {
    return '${BaseUrl.baseUrl}$url';
  }
  return url;
}

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _posts.isEmpty) {
      return _buildLoadingScreen();
    }

    if (_posts.isEmpty) {
      return _buildEmptyScreen();
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Main content - Post viewer with PageView
          PageView.builder(
            controller: _pageController,
            scrollDirection: Axis.vertical,
            itemCount: _posts.length + (_hasMore ? 1 : 0),
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemBuilder: (context, index) {
              if (index < _posts.length) {
                return _buildPostViewer(index);
              } else {
                // Loading more indicator
                if (_hasMore && !_isLoadingMore) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _loadFeed();
                  });
                }
                
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(
                        color: AppColors.primaryBlue,
                      ),
                      SizedBox(height: 16),
                      Text(
                        'Loading more...',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                );
              }
            },
          ),

          // Top bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _buildTopBar(),
          ),

          // Page indicator
          if (_posts.length > 1)
            Positioned(
              top: MediaQuery.of(context).padding.top + 60,
              right: 16,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '${_currentIndex + 1}/${_posts.length}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _pageController.removeListener(_handlePageChange);
    _pageController.dispose();
    super.dispose();
  }
}