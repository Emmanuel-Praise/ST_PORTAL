// lib/social/screens/user_profile_screen.dart
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/social/services/social_service.dart';
import 'package:catuc/base_url/base_url.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:catuc/social/screens/post_detail_screen.dart';

class UserProfileScreen extends StatefulWidget {
  final int userId;
  final SocialService socialService;

  const UserProfileScreen({
    Key? key,
    required this.userId,
    required this.socialService,
  }) : super(key: key);

  @override
  State<UserProfileScreen> createState() => _UserProfileScreenState();
}

class _UserProfileScreenState extends State<UserProfileScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  Map<String, dynamic>? _profile;
  List<Map<String, dynamic>> _posts = [];
  List<Map<String, dynamic>> _followers = [];
  List<Map<String, dynamic>> _following = [];
  bool _isLoading = true;
  bool _isRefreshing = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await widget.socialService.getUserProfile(widget.userId);
      final posts = await widget.socialService.getUserPosts(widget.userId);
      final followers = await widget.socialService.getFollowers(widget.userId);
      final following = await widget.socialService.getFollowing(widget.userId);

      setState(() {
        _profile = profile;
        _posts = posts;
        _followers = followers;
        _following = following;
        _isLoading = false;
        _isRefreshing = false;
      });
    } catch (e) {
      print('Error loading profile: $e');
      setState(() {
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _refreshProfile() async {
    setState(() => _isRefreshing = true);
    await _loadProfile();
  }

  Future<void> _toggleFollow() async {
    if (_profile == null) return;

    try {
      if (_profile!['is_following']) {
        await widget.socialService.unfollowUser(widget.userId);
        setState(() {
          _profile!['is_following'] = false;
          _profile!['followers_count']--;
        });
      } else {
        await widget.socialService.followUser(widget.userId);
        setState(() {
          _profile!['is_following'] = true;
          _profile!['followers_count']++;
        });
      }
    } catch (e) {
      print('Error toggling follow: $e');
    }
  }

  void _navigateToPostDetail(Map<String, dynamic> post) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PostDetailScreen(
          post: post,
          socialService: widget.socialService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = MediaQuery.of(context).size;

    if (_isLoading) {
      return Scaffold(
        backgroundColor:
            isDark ? AppColors.darkBackground : AppColors.lightBackground,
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
                color: AppColors.primaryBlue,
                strokeWidth: 2.5,
              ),
              SizedBox(height: 16),
              Text(
                'Loading profile...',
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black54,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_profile == null) {
      return Scaffold(
        backgroundColor:
            isDark ? AppColors.darkBackground : AppColors.lightBackground,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/catuc_logo.png',
                height: 60,
                width: 60,
                fit: BoxFit.contain,
              ),
              SizedBox(height: 16),
              Text(
                'Failed to load profile',
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black54,
                  fontSize: 16,
                ),
              ),
              SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
                child: Text('Try Again'),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor:
          isDark ? AppColors.darkBackground : AppColors.lightBackground,
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) {
          return [
            SliverAppBar(
              expandedHeight: size.height * 0.4,
              pinned: true,
              backgroundColor:
                  isDark ? AppColors.darkSurface : AppColors.lightSurface,
              elevation: 0,
              flexibleSpace: LayoutBuilder(
                builder: (context, constraints) {
                  return FlexibleSpaceBar(
                    background: _buildProfileHeader(isDark, constraints),
                    stretchModes: [StretchMode.zoomBackground],
                  );
                },
              ),
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ];
        },
        body: RefreshIndicator(
          color: AppColors.primaryBlue,
          backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
          onRefresh: _refreshProfile,
          child: Column(
            children: [
              // Tab Bar
              Container(
                decoration: BoxDecoration(
                  color:
                      isDark ? AppColors.darkSurface : AppColors.lightSurface,
                  border: Border(
                    bottom: BorderSide(
                      color: isDark ? Colors.white24 : Colors.grey.shade200,
                      width: 0.5,
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
                ),
                child: TabBar(
                  controller: _tabController,
                  labelColor: AppColors.primaryBlue,
                  unselectedLabelColor:
                      isDark ? Colors.white54 : Colors.black54,
                  indicatorColor: AppColors.primaryBlue,
                  indicatorWeight: 3,
                  indicatorSize: TabBarIndicatorSize.label,
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                  unselectedLabelStyle: TextStyle(
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                  tabs: [
                    Tab(
                      child: Column(
                        children: [
                          Text(_posts.length.toString(),
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text('Posts'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Column(
                        children: [
                          Text(_followers.length.toString(),
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text('Followers'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Column(
                        children: [
                          Text(_following.length.toString(),
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.bold)),
                          SizedBox(height: 4),
                          Text('Following'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Tab Views
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildPostsGrid(isDark),
                    _buildUsersList(_followers, 'Followers', isDark),
                    _buildUsersList(_following, 'Following', isDark),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeader(bool isDark, BoxConstraints constraints) {
    final expandedHeight = constraints.maxHeight;
    final isCollapsed = expandedHeight <= kToolbarHeight;

    return Container(
      height: expandedHeight,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.primaryBlue.withOpacity(0.1),
            AppColors.primaryYellow.withOpacity(0.05),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: SingleChildScrollView(
        physics: NeverScrollableScrollPhysics(),
        child: Container(
          constraints: BoxConstraints(
            minHeight: expandedHeight,
          ),
          padding: EdgeInsets.only(
            top: MediaQuery.of(context).padding.top + 16,
            left: 24,
            right: 24,
            bottom: 16,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // App Logo (only shown when expanded)
              if (!isCollapsed) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/catuc_logo.png',
                      height: 28,
                      width: 28,
                      fit: BoxFit.contain,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'CATUC',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: isDark ? Colors.white70 : Colors.black54,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 20),
              ],

              // Profile picture with gradient border
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primaryBlue,
                      AppColors.primaryYellow,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withOpacity(0.3),
                      blurRadius: 15,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                padding: EdgeInsets.all(4),
                child: CircleAvatar(
                  radius: isCollapsed ? 25 : 50,
                  backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
                  child: _profile!['profile_picture'] != null
                      ? ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: _getFullImageUrl(_profile!['profile_picture']),
                            fit: BoxFit.cover,
                            width: isCollapsed ? 48 : 96,
                            height: isCollapsed ? 48 : 96,
                            placeholder: (context, url) => Center(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            errorWidget: (context, url, error) => Icon(
                              Icons.person,
                              size: isCollapsed ? 24 : 40,
                              color: isDark ? Colors.white70 : Colors.black54,
                            ),
                          ),
                        )
                      : Icon(
                          Icons.person,
                          size: isCollapsed ? 24 : 40,
                          color: isDark ? Colors.white70 : Colors.black54,
                        ),
                ),
              ),
              SizedBox(height: isCollapsed ? 8 : 20),

              // Name
              Text(
                _profile!['nickname'] ?? _profile!['full_name'],
                style: TextStyle(
                  fontSize: isCollapsed ? 16 : 22,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                  height: 1.2,
                ),
                textAlign: TextAlign.center,
                maxLines: isCollapsed ? 1 : 2,
                overflow: TextOverflow.ellipsis,
              ),
              SizedBox(height: isCollapsed ? 4 : 6),

              // Username with verification icon
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.verified,
                    color: AppColors.primaryBlue,
                    size: isCollapsed ? 14 : 16,
                  ),
                  SizedBox(width: 6),
                  Text(
                    '@${_profile!['username']}',
                    style: TextStyle(
                      fontSize: isCollapsed ? 12 : 14,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),

              // Stats Row (only shown when expanded)
              if (!isCollapsed) ...[
                SizedBox(height: 20),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  decoration: BoxDecoration(
                    color: isDark
                        ? Colors.black.withOpacity(0.2)
                        : Colors.white.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem('Posts', _posts.length, isDark),
                      Container(
                        height: 30,
                        width: 1,
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                      ),
                      _buildStatItem('Followers', _followers.length, isDark),
                      Container(
                        height: 30,
                        width: 1,
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                      ),
                      _buildStatItem('Following', _following.length, isDark),
                    ],
                  ),
                ),

                // Follow button
                SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: ElevatedButton(
                      onPressed: _toggleFollow,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _profile!['is_following']
                            ? isDark
                                ? Colors.grey.shade800
                                : Colors.grey.shade300
                            : AppColors.primaryBlue,
                        foregroundColor: _profile!['is_following']
                            ? isDark
                                ? Colors.white70
                                : Colors.black54
                            : Colors.white,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 2,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _profile!['is_following']
                                ? Icons.check
                                : Icons.add,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            _profile!['is_following'] ? 'Following' : 'Follow',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, int count, bool isDark) {
    return Column(
      children: [
        Text(
          count.toString(),
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? Colors.white60 : Colors.black54,
          ),
        ),
      ],
    );
  }

  Widget _buildPostsGrid(bool isDark) {
    if (_posts.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.grid_off_outlined,
              size: 60,
              color: isDark ? Colors.white30 : Colors.grey.shade300,
            ),
            SizedBox(height: 16),
            Text(
              'No posts yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'This user hasn\'t shared anything yet',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white30 : Colors.grey.shade400,
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
        childAspectRatio: 1,
      ),
      itemCount: _posts.length,
      itemBuilder: (context, index) {
        final post = _posts[index];
        return GestureDetector(
          onTap: () => _navigateToPostDetail(post),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.white10 : Colors.grey.shade100,
              borderRadius: BorderRadius.circular(8),
              image: post['media_url'] != null && post['post_type'] == 'photo'
                  ? DecorationImage(
                      image: NetworkImage(_getFullImageUrl(post['media_url'])),
                      fit: BoxFit.cover,
                    )
                  : null,
            ),
            child: _buildPostOverlay(post, isDark),
          ),
        );
      },
    );
  }

  Widget _buildPostOverlay(Map<String, dynamic> post, bool isDark) {
    if (post['post_type'] == 'video') {
      return Stack(
        children: [
          if (post['thumbnail_url'] != null)
            Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: DecorationImage(
                  image: NetworkImage(_getFullImageUrl(post['thumbnail_url'])),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              gradient: LinearGradient(
                colors: [
                  Colors.black.withOpacity(0.3),
                  Colors.black.withOpacity(0.1),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
          Center(
            child: Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.play_arrow,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
        ],
      );
    } else if (post['post_type'] == 'text') {
      return Container(
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          gradient: LinearGradient(
            colors: [
              AppColors.primaryBlue.withOpacity(0.8),
              AppColors.primaryBlue,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Text(
            post['title'] ?? 'Text Post',
            style: TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ),
      );
    } else {
      // Photo post
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
        ),
      );
    }
  }

  Widget _buildUsersList(
      List<Map<String, dynamic>> users, String type, bool isDark) {
    if (users.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              type == 'Followers' ? Icons.people_outline : Icons.person_outline,
              size: 60,
              color: isDark ? Colors.white30 : Colors.grey.shade300,
            ),
            SizedBox(height: 16),
            Text(
              'No $type yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
            SizedBox(height: 8),
            Text(
              type == 'Followers'
                  ? 'This user doesn\'t have any followers yet'
                  : 'This user isn\'t following anyone yet',
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.white30 : Colors.grey.shade400,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: users.length,
      separatorBuilder: (context, index) => Divider(
        height: 16,
        thickness: 0.5,
        color: isDark ? Colors.white24 : Colors.grey.shade200,
        indent: 60,
      ),
      itemBuilder: (context, index) {
        final user = users[index];
        return Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.white10 : Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: isDark
                ? []
                : [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 6,
                      offset: Offset(0, 2),
                    ),
                  ],
          ),
          margin: EdgeInsets.only(bottom: 8),
          child: ListTile(
            onTap: () {
              // Navigate to user profile
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => UserProfileScreen(
                    userId: user['user_id'],
                    socialService: widget.socialService,
                  ),
                ),
              );
            },
            leading: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.primaryBlue,
                  width: 2,
                ),
              ),
              child: CircleAvatar(
                radius: 24,
                backgroundImage: user['profile_picture'] != null
                    ? NetworkImage(_getFullImageUrl(user['profile_picture']))
                    : null,
                backgroundColor: isDark ? Colors.white10 : Colors.grey.shade200,
                child: user['profile_picture'] == null
                    ? Icon(
                        Icons.person,
                        color: isDark ? Colors.white60 : Colors.black54,
                      )
                    : null,
              ),
            ),
            title: Text(
              user['nickname'] ?? user['full_name'],
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 16,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            subtitle: Text(
              '@${user['username']}',
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.white60 : Colors.black54,
              ),
            ),
            trailing: user['is_following'] != null && user['is_following']
                ? Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: AppColors.primaryBlue.withOpacity(0.3),
                        width: 1,
                      ),
                    ),
                    child: Text(
                      'Following',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  )
                : ElevatedButton(
                    onPressed: () {
                      // Follow action
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      'Follow',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
            contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
        );
      },
    );
  }

  // Helper function to ensure image URLs are properly formatted
  String _getFullImageUrl(String? url) {
    if (url == null) return '';

    // If it's already a full URL, return as is
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }

    // If it's a relative path, construct full URL
    if (url.startsWith('/')) {
      return '${BaseUrl.baseUrl}$url';
    }

    return url;
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }
}