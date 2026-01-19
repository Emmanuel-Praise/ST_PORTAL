// lib/social/widgets/post_viewer.dart
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/utils/url_helper.dart';
import 'package:catuc/social/services/social_service.dart';
import 'package:catuc/social/screens/user_profile_screen.dart';
import 'package:catuc/social/screens/comments_screen.dart';

class PostViewer extends StatefulWidget {
  final Map<String, dynamic> post;
  final SocialService socialService;
  final VoidCallback onRefresh;
  final bool autoPlayVideo;

  const PostViewer({
    Key? key,
    required this.post,
    required this.socialService,
    required this.onRefresh,
    this.autoPlayVideo = true,
  }) : super(key: key);

  @override
  State<PostViewer> createState() => _PostViewerState();
}

class _PostViewerState extends State<PostViewer> 
    with AutomaticKeepAliveClientMixin, SingleTickerProviderStateMixin {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _showDescription = false;
  bool _isPlaying = false;
  bool _isBuffering = false;
  bool _hasError = false;
  int _watchStartTime = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _watchStartTime = DateTime.now().millisecondsSinceEpoch;
    _initializePost();
  }

  Future<void> _initializePost() async {
    try {
      await widget.socialService.recordView(widget.post['id'], 0);
    } catch (e) {
      print('Error recording view: $e');
    }

    if (widget.post['post_type'] == 'video' && widget.post['media_url'] != null) {
      _initializeVideo();
    }
  }

  Future<void> _initializeVideo() async {
    try {
      _videoController = VideoPlayerController.network(
        UrlHelper.getFullImageUrl(widget.post['media_url']),
        videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      );

      _videoController!.addListener(() {
        if (_videoController!.value.isBuffering && !_isBuffering) {
          setState(() => _isBuffering = true);
        } else if (!_videoController!.value.isBuffering && _isBuffering) {
          setState(() => _isBuffering = false);
        }

        if (_videoController!.value.isPlaying && !_isPlaying) {
          setState(() => _isPlaying = true);
        } else if (!_videoController!.value.isPlaying && _isPlaying) {
          setState(() => _isPlaying = false);
        }

        if (_videoController!.value.hasError && !_hasError) {
          setState(() => _hasError = true);
        }
      });

      await _videoController!.initialize().then((_) {
        if (mounted) {
          setState(() => _isVideoInitialized = true);
          _videoController!.setLooping(true);
          
          if (widget.autoPlayVideo) {
            _videoController!.play();
            setState(() => _isPlaying = true);
          }
        }
      }).catchError((error) {
        print('Error initializing video: $error');
        setState(() => _hasError = true);
      });
    } catch (e) {
      print('Error creating video controller: $e');
      setState(() => _hasError = true);
    }
  }

  void _toggleVideoPlayback() {
    if (_videoController != null && _isVideoInitialized) {
      if (_isPlaying) {
        _videoController!.pause();
      } else {
        _videoController!.play();
      }
      setState(() => _isPlaying = !_isPlaying);
    }
  }

  Future<void> _toggleLike() async {
    try {
      final isLiked = widget.post['is_liked'] ?? false;

      if (isLiked) {
        final result = await widget.socialService.unlikePost(widget.post['id']);
        if (mounted) {
          setState(() {
            widget.post['is_liked'] = false;
            widget.post['likes_count'] = result['likes_count'];
          });
        }
      } else {
        final result = await widget.socialService.likePost(widget.post['id']);
        if (mounted) {
          setState(() {
            widget.post['is_liked'] = true;
            widget.post['likes_count'] = result['likes_count'];
          });
        }
      }
    } catch (e) {
      print('Error toggling like: $e');
    }
  }

  void _openProfile() {
    final author = widget.post['author'] ?? {};
    final authorId = author['user_id'];
    if (authorId != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => UserProfileScreen(
            userId: authorId,
            socialService: widget.socialService,
          ),
        ),
      );
    }
  }

  void _openComments() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CommentsScreen(
          post: widget.post,
          socialService: widget.socialService,
        ),
      ),
    ).then((value) {
      // Update comment count when returning from comments screen
      if (mounted && widget.onRefresh != null) {
        widget.onRefresh();
      }
    });
  }

  @override
  void dispose() {
    final duration = (DateTime.now().millisecondsSinceEpoch - _watchStartTime) ~/ 1000;
    if (duration > 0) {
      widget.socialService.recordView(widget.post['id'], duration).catchError((e) {
        print('Error recording watch duration: $e');
      });
    }

    if (_videoController != null) {
      _videoController!.pause();
      _videoController!.dispose();
    }
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final author = widget.post['author'] ?? {};
    final isLiked = widget.post['is_liked'] ?? false;
    final likesCount = widget.post['likes_count'] ?? 0;
    final commentsCount = widget.post['comments_count'] ?? 0;
    
    // Use nickname first, fallback to username
    final displayName = author['nickname'] ?? author['username'] ?? 'User';

    return Stack(
      fit: StackFit.expand,
      children: [
        // Background - Post media
        _buildPerfectMediaBackground(),

        // Gradient overlay
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.3),
                  Colors.black.withOpacity(0.6),
                ],
                stops: [0.0, 0.6, 1.0],
              ),
            ),
          ),
        ),

        // Right side action buttons
        Positioned(
          right: 16,
          bottom: 140,
          child: Column(
            children: [
              // Profile button - CLICKABLE
              GestureDetector(
                onTap: _openProfile,
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 1),
                      ),
                      child: author['profile_picture'] != null
                          ? CircleAvatar(
                              backgroundImage: NetworkImage(
                                UrlHelper.getFullImageUrl(author['profile_picture']),
                              ),
                            )
                          : CircleAvatar(
                              backgroundColor: Colors.white10,
                              child: Icon(Icons.person, color: Colors.white70, size: 24),
                            ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Profile',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),

              // Like button
              GestureDetector(
                onTap: _toggleLike,
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isLiked ? Colors.red : Colors.transparent,
                          width: 2,
                        ),
                      ),
                      child: Icon(
                        isLiked ? Icons.favorite : Icons.favorite_border,
                        color: isLiked ? Colors.red : Colors.white,
                        size: 28,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      _formatCount(likesCount),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: 20),

              // Comments button
              GestureDetector(
                onTap: _openComments,
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.3),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.chat_bubble_outline,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      _formatCount(commentsCount),
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Bottom info panel - CLICKABLE PROFILE
        Positioned(
          left: 16,
          bottom: 60,
          right: 100,
          child: GestureDetector(
            onTap: _openProfile,
            child: Row(
              children: [
                // Profile picture - always show
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 1),
                  ),
                  child: author['profile_picture'] != null
                      ? CircleAvatar(
                          backgroundImage: NetworkImage(
                            UrlHelper.getFullImageUrl(author['profile_picture']),
                          ),
                        )
                      : CircleAvatar(
                          backgroundColor: Colors.white10,
                          child: Icon(Icons.person, color: Colors.white70, size: 18),
                        ),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayName, // Use nickname
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(
                              color: Colors.black,
                              blurRadius: 4,
                              offset: Offset(1, 1),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 4),
                      if ((widget.post['title'] ?? '').isNotEmpty)
                        Text(
                          widget.post['title'],
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            shadows: [
                              Shadow(
                                color: Colors.black,
                                blurRadius: 4,
                                offset: Offset(1, 1),
                              ),
                            ],
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // Top info - time and views
        Positioned(
          left: 16,
          top: MediaQuery.of(context).padding.top + 16,
          right: 16,
          child: Row(
            children: [
              Text(
                _formatTimeAgo(widget.post['created_at']),
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
              Spacer(),
              Row(
                children: [
                  Icon(Icons.remove_red_eye, color: Colors.white70, size: 14),
                  SizedBox(width: 4),
                  Text(
                    _formatCount(widget.post['views_count'] ?? 0),
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Video controls
        if (widget.post['post_type'] == 'video')
          Positioned.fill(
            child: GestureDetector(
              onTap: _toggleVideoPlayback,
              child: Container(
                color: Colors.transparent,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: (!_isPlaying || _isBuffering) && !_hasError ? 1.0 : 0.0,
                    duration: Duration(milliseconds: 300),
                    child: Container(
                      padding: EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        shape: BoxShape.circle,
                      ),
                      child: _isBuffering
                          ? CircularProgressIndicator(color: Colors.white)
                          : Icon(
                              _isPlaying ? Icons.pause : Icons.play_arrow,
                              color: Colors.white,
                              size: 48,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPerfectMediaBackground() {
    final postType = widget.post['post_type'];
    final mediaUrl = widget.post['media_url'];

    if (postType == 'video') {
      if (_isVideoInitialized && _videoController != null && !_hasError) {
        return Container(
          color: Colors.black,
          child: Center(
            child: AspectRatio(
              aspectRatio: _videoController!.value.aspectRatio,
              child: VideoPlayer(_videoController!),
            ),
          ),
        );
      } else {
        return _buildMediaPlaceholder('Video');
      }
    } else if (postType == 'photo') {
      return Container(
        color: Colors.black,
        child: Center(
          child: CachedNetworkImage(
            imageUrl: UrlHelper.getFullImageUrl(mediaUrl),
            fit: BoxFit.contain,
            placeholder: (context, url) => _buildLoadingPlaceholder(),
            errorWidget: (context, url, error) => _buildMediaPlaceholder('Photo'),
          ),
        ),
      );
    } else if (postType == 'text') {
      return Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.primaryBlue.withOpacity(0.1),
              AppColors.primaryYellow.withOpacity(0.05),
              Colors.black,
            ],
          ),
        ),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.text_fields,
                  color: Colors.white70,
                  size: 60,
                ),
                SizedBox(height: 24),
                Text(
                  widget.post['title'] ?? 'Text Post',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 16),
                if ((widget.post['description'] ?? '').isNotEmpty)
                  Text(
                    widget.post['description'],
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 18,
                    ),
                    textAlign: TextAlign.center,
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return _buildMediaPlaceholder('Content');
  }

  Widget _buildMediaPlaceholder(String type) {
    return Container(
      color: Colors.black,
      child: Center(
        child: Icon(
          type == 'Video' ? Icons.videocam : Icons.photo,
          color: Colors.white30,
          size: 60,
        ),
      ),
    );
  }

  Widget _buildLoadingPlaceholder() {
    return Center(
      child: CircularProgressIndicator(color: Colors.white),
    );
  }

  String _formatCount(int? count) {
    if (count == null || count == 0) return '0';
    if (count < 1000) return count.toString();
    if (count < 1000000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '${(count / 1000000).toStringAsFixed(1)}M';
  }

  String _formatTimeAgo(String? dateTime) {
    if (dateTime == null) return 'Now';
    try {
      final date = DateTime.parse(dateTime);
      final now = DateTime.now();
      final difference = now.difference(date);
      
      if (difference.inSeconds < 60) return 'Now';
      if (difference.inMinutes < 60) return '${difference.inMinutes}m';
      if (difference.inHours < 24) return '${difference.inHours}h';
      if (difference.inDays < 7) return '${difference.inDays}d';
      if (difference.inDays < 30) return '${(difference.inDays / 7).floor()}w';
      return '${(difference.inDays / 30).floor()}mo';
    } catch (e) {
      return 'Now';
    }
  }
}