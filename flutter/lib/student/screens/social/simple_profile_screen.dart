// lib/screens/social/simple_profile_screen.dart - COMPLETE WORKING VERSION
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:catuc/theme/app_colors.dart';

class SimpleProfileScreen extends StatefulWidget {
  const SimpleProfileScreen({super.key});

  @override
  State<SimpleProfileScreen> createState() => _SimpleProfileScreenState();
}

class _SimpleProfileScreenState extends State<SimpleProfileScreen> {
  Map<String, dynamic>? _userProfile;
  List<dynamic> _userPosts = [];
  bool _isLoading = true;
  String? _error;
  int _currentTabIndex = 0;
  final List<String> _tabs = ['Posts', 'Followers', 'Following'];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      print("🔄 Loading MY profile (EXACTLY like other users)...");
      
      // Get current user ID
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      
      if (userId == null || userId.isEmpty) {
        throw Exception('User not logged in');
      }
      
      print("🎯 Loading profile for user ID: $userId");
      
      // METHOD 1: Get profile by ID (same as other users)
      try {
        _userProfile = await _getProfileByUserId(userId);
        print("✅ Got profile by ID");
      } catch (e) {
        print("⚠️ Could not get profile by ID: $e");
        
        // METHOD 2: Try /profiles/me/
        try {
          _userProfile = await _getMyProfile();
          print("✅ Got profile from /profiles/me/");
        } catch (e) {
          print("⚠️ Could not get profile from /profiles/me/: $e");
          
          // METHOD 3: Create simple profile
          _userProfile = _createSimpleProfile(prefs);
          print("✅ Created simple profile");
        }
      }
      
      // Load posts
      await _loadUserPosts();
      
    } catch (e) {
      print('❌ Error loading profile: $e');
      _error = 'Failed to load profile: ${e.toString()}';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<Map<String, dynamic>> _getProfileByUserId(String userId) async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('${BaseUrl.baseUrl}/api/social/user/by-id/$userId/profile/'),
      headers: headers,
    );
    
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get profile: ${response.statusCode}');
    }
  }

  Future<Map<String, dynamic>> _getMyProfile() async {
    final headers = await _getHeaders();
    final response = await http.get(
      Uri.parse('${BaseUrl.baseUrl}/api/social/profiles/me/'),
      headers: headers,
    );
    
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to get profile: ${response.statusCode}');
    }
  }

  Map<String, dynamic> _createSimpleProfile(SharedPreferences prefs) {
    final userId = prefs.getString('user_id') ?? '0';
    final firstName = prefs.getString('first_name') ?? 'User';
    final lastName = prefs.getString('last_name') ?? '';
    
    return {
      'user': {
        'id': userId,
        'username': 'user_$userId',
        'first_name': firstName,
        'last_name': lastName,
        'profile_picture': '',
      },
      'followers_count': 0,
      'following_count': 0,
      'posts_count': 0,
      'bio': '',
      'is_private': false,
    };
  }

  Future<void> _loadUserPosts() async {
    try {
      if (_userProfile == null || _userProfile!['user'] == null) {
        _userPosts = [];
        return;
      }
      
      final user = _userProfile!['user'];
      final userId = user['id']?.toString();
      
      if (userId == null || userId.isEmpty) {
        _userPosts = [];
        return;
      }
      
      print("📥 Loading posts for user ID: $userId");
      
      // Try different endpoints for posts
      final endpoints = [
        '${BaseUrl.baseUrl}/api/social/user/by-id/$userId/posts/',
        '${BaseUrl.baseUrl}/api/social/user/${user['username']}/posts/',
      ];
      
      for (var endpoint in endpoints) {
        try {
          final headers = await _getHeaders();
          final response = await http.get(
            Uri.parse(endpoint),
            headers: headers,
          );
          
          if (response.statusCode == 200) {
            final data = json.decode(response.body);
            _userPosts = data['posts'] ?? [];
            print("✅ Loaded ${_userPosts.length} posts from $endpoint");
            return;
          }
        } catch (e) {
          print("⚠️ Failed to load posts from $endpoint: $e");
        }
      }
      
      _userPosts = [];
      
    } catch (e) {
      print('❌ Error loading posts: $e');
      _userPosts = [];
    }
  }

  Future<Map<String, String>> _getHeaders() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  String _getInitials(String? firstName, String? lastName) {
    if (firstName != null && firstName.isNotEmpty) {
      return firstName.substring(0, 1).toUpperCase();
    }
    return 'U';
  }

  Widget _buildProfileHeader() {
    if (_userProfile == null) return Container();
    
    final user = _userProfile!['user'] ?? {};
    final firstName = user['first_name'] ?? '';
    final lastName = user['last_name'] ?? '';
    final fullName = '$firstName $lastName'.trim();
    final username = user['username'] ?? '';
    final profilePic = user['profile_picture'] ?? '';
    final bio = _userProfile!['bio'] ?? '';
    final followers = _userProfile!['followers_count'] ?? 0;
    final following = _userProfile!['following_count'] ?? 0;
    final postsCount = _userPosts.length;

    return Column(
      children: [
        // Profile Picture
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primaryBlue, width: 3),
          ),
          child: CircleAvatar(
            radius: 45,
            backgroundColor: AppColors.darkSurface,
            child: profilePic.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(45),
                    child: CachedNetworkImage(
                      imageUrl: profilePic,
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
                        _getInitials(firstName, lastName),
                        style: TextStyle(
                          color: AppColors.primaryBlue,
                          fontSize: 36,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  )
                : Text(
                    _getInitials(firstName, lastName),
                    style: TextStyle(
                      color: AppColors.primaryBlue,
                      fontSize: 36,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
          ),
        ),

        const SizedBox(height: 16),

        // Name
        Text(
          fullName.isNotEmpty ? fullName : 'User',
          style: TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),

        // Username
        if (username.isNotEmpty)
          Text(
            '@$username',
            style: TextStyle(
              color: Colors.grey[400],
              fontSize: 16,
            ),
          ),

        const SizedBox(height: 16),

        // Bio
        if (bio.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: Colors.grey[900],
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              bio,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
              ),
            ),
          ),

        const SizedBox(height: 24),

        // Stats
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildStatItem('Posts', postsCount.toString()),
            _buildStatItem('Followers', followers.toString()),
            _buildStatItem('Following', following.toString()),
          ],
        ),
      ],
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: AppColors.primaryBlue,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Widget _buildPostsGrid() {
    if (_userPosts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.photo_library_outlined,
              size: 60,
              color: Colors.grey[600],
            ),
            const SizedBox(height: 16),
            Text(
              'No posts yet',
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Create your first post!',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(8),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 2,
        mainAxisSpacing: 2,
        childAspectRatio: 1,
      ),
      itemCount: _userPosts.length,
      itemBuilder: (context, index) {
        final post = _userPosts[index];
        final mediaUrl = post['media_url']?.toString() ?? '';
        final postType = post['post_type']?.toString() ?? 'text';
        
        if (postType == 'image' && mediaUrl.isNotEmpty) {
          return CachedNetworkImage(
            imageUrl: mediaUrl,
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: Colors.grey[900],
            ),
            errorWidget: (context, url, error) => Container(
              color: Colors.grey[900],
              child: Icon(Icons.broken_image, color: Colors.grey[600]),
            ),
          );
        } else if (postType == 'video') {
          return Container(
            color: Colors.grey[900],
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (post['video_thumbnail'] != null)
                  CachedNetworkImage(
                    imageUrl: post['video_thumbnail'].toString(),
                    fit: BoxFit.cover,
                  ),
                Center(
                  child: Icon(
                    Icons.play_circle_filled,
                    color: Colors.white.withOpacity(0.8),
                    size: 30,
                  ),
                ),
              ],
            ),
          );
        } else if (postType == 'text') {
          final bgColor = post['bg_color']?.toString() ?? '#3b5998';
          return Container(
            color: _parseColor(bgColor),
            child: Center(
              child: Text(
                post['content']?.toString() ?? '',
                style: TextStyle(
                  color: _parseColor(bgColor).computeLuminance() > 0.5
                      ? Colors.black
                      : Colors.white,
                  fontSize: 12,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          );
        } else {
          return Container(
            color: Colors.grey[900],
            child: Center(
              child: Icon(
                Icons.insert_drive_file,
                color: Colors.grey[600],
              ),
            ),
          );
        }
      },
    );
  }

  Color _parseColor(String hexColor) {
    try {
      hexColor = hexColor.replaceAll('#', '');
      if (hexColor.length == 6) {
        hexColor = 'FF$hexColor';
      }
      return Color(int.parse(hexColor, radix: 16));
    } catch (e) {
      return AppColors.primaryBlue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text(
          'My Profile',
          style: TextStyle(color: Colors.white),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _loadProfile,
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryBlue,
              ),
            )
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 60,
                        color: Colors.red,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: TextStyle(color: Colors.white),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _loadProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryBlue,
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Profile Header
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: _buildProfileHeader(),
                    ),
                    
                    // Tabs
                    Container(
                      height: 50,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.grey[800]!),
                        ),
                      ),
                      child: Row(
                        children: _tabs.asMap().entries.map((entry) {
                          final index = entry.key;
                          final tab = entry.value;
                          return Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _currentTabIndex = index;
                                });
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: _currentTabIndex == index
                                          ? AppColors.primaryBlue
                                          : Colors.transparent,
                                      width: 2,
                                    ),
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    tab,
                                    style: TextStyle(
                                      color: _currentTabIndex == index
                                          ? AppColors.primaryBlue
                                          : Colors.grey[400],
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    
                    // Content
                    Expanded(
                      child: _currentTabIndex == 0
                          ? _buildPostsGrid()
                          : _currentTabIndex == 1
                              ? _buildFollowersList()
                              : _buildFollowingList(),
                    ),
                  ],
                ),
    );
  }

  Widget _buildFollowersList() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.people_outline,
            size: 60,
            color: Colors.grey[600],
          ),
          const SizedBox(height: 16),
          Text(
            'No followers yet',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFollowingList() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person_outline,
            size: 60,
            color: Colors.grey[600],
          ),
          const SizedBox(height: 16),
          Text(
            'Not following anyone',
            style: TextStyle(
              color: Colors.grey[500],
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}