// lib/providers/post_provider.dart - FIXED VERSION
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import '/services/post_service.dart';
import '/services/media_service.dart';

class PostProvider with ChangeNotifier {
  final PostService _postService = PostService();
  final MediaService _mediaService = MediaService();

  List<dynamic> _feedPosts = [];
  final List<dynamic> _liveStreams = [];
  bool _isLoading = false;
  String? _error;

  // Video preloading cache
  final Map<String, dynamic> _videoCache = {};
  final Map<String, bool> _preloadedVideos = {};

  List<dynamic> get feedPosts => _feedPosts;
  List<dynamic> get liveStreams => _liveStreams;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // ============ ENHANCED FEED ALGORITHM ============
// In lib/providers/post_provider.dart - UPDATE THE fetchFeed METHOD
Future<void> fetchFeed() async {
  _isLoading = true;
  _error = null;
  notifyListeners();

  try {
    final response = await _postService.getFeed();

    if (response.containsKey('results')) {
      final results = response['results'] as List<dynamic>? ?? [];
      
      // Process each post to ensure consistent structure
      final processedPosts = results.where((post) {
        if (post is Map<String, dynamic>) {
          // Check if it's a live stream
          final postType = post['post_type']?.toString() ?? '';
          final isLiveActive = post['is_live'] ?? false;
          
          // If it's a live post but not active, filter it out
          if (postType == 'live' && !isLiveActive) {
            return false;
          }
          
          return true;
        }
        return false;
      }).map((post) {
        // Ensure has_liked field exists
        return {
          ...post as Map<String, dynamic>,
          'has_liked': post['has_liked'] ?? post['liked'] ?? false,
          'liked': post['liked'] ?? post['has_liked'] ?? false,
        };
      }).toList();
      
      _feedPosts = _applyEnhancedFeedAlgorithm(processedPosts);
      _preloadNextVideos();
      
      print('✅ Feed loaded with ${_feedPosts.length} posts');
      print('📊 Live streams: ${_feedPosts.where((p) => p['post_type'] == 'live' && p['is_live'] == true).length}');
    }
    } catch (e) {
    _isLoading = false;
    _error = 'Failed to load feed: ${e.toString()}';
    notifyListeners();
    print('❌ Error fetching feed: $e');
  } finally {
    _isLoading = false;
    notifyListeners();
  }
}



// ============ ENHANCED RANDOM FEED ALGORITHM ============
List<dynamic> _applyEnhancedFeedAlgorithm(List<dynamic> posts) {
  if (posts.isEmpty) return [];

  // Create a copy and shuffle initially for randomness
  List<dynamic> shuffledPosts = List.from(posts);
  final random = Random(DateTime.now().millisecondsSinceEpoch);
  shuffledPosts.shuffle(random);

  // Calculate engagement score for each post
  final postsWithScore = shuffledPosts.map((post) {
    // Ensure post is a Map
    if (post is! Map<String, dynamic>) {
      return {
        'post': {},
        'score': 0.0,
        'engagement': 0.0,
        'engagement_rate': 0.0,
        'time_factor': 0.0,
      };
    }

    final likes = (post['likes_count'] as num?)?.toInt() ?? 0;
    final comments = (post['comments_count'] as num?)?.toInt() ?? 0;
    final views = (post['views_count'] as num?)?.toInt() ?? 0;
    final createdAt = post['created_at']?.toString() ?? '';
    final postType = (post['post_type']?.toString() ?? 'text').toLowerCase();

    // Base engagement score (weighted)
    double engagementScore = (likes * 1.0) + (comments * 1.5);

    // Engagement rate (likes + comments per view)
    double engagementRate = views > 0 ? (likes + comments) / views : 0;

    // Time-based decay factor
    double timeFactor = 1.0;
    try {
      if (createdAt.isNotEmpty) {
        final created = DateTime.parse(createdAt);
        final now = DateTime.now();
        final hoursSince = now.difference(created).inHours;

        // More aggressive time decay for freshness
        if (hoursSince <= 1) {
          timeFactor = 1.5; // Very recent posts get boost
        } else if (hoursSince <= 6) {
          timeFactor = 1.2; // Today's posts
        } else if (hoursSince <= 24) {
          timeFactor = 1.0; // Last 24 hours
        } else if (hoursSince <= 168) { // 7 days
          timeFactor = 0.7; // This week
        } else if (hoursSince <= 720) { // 30 days
          timeFactor = 0.4; // This month
        } else {
          timeFactor = 0.2; // Older posts
        }
      }
    } catch (e) {
      debugPrint('Error parsing date: $e');
    }

    // Content type bonus (live streams get priority)
    double typeBonus = 1.0;
    if (postType == 'live' && (post['is_live'] ?? false)) {
      typeBonus = 2.0; // Double score for active live streams
    } else if (postType == 'video') {
      typeBonus = 1.3; // Video posts get bonus
    } else if (postType == 'image') {
      typeBonus = 1.1; // Image posts get small bonus
    }

    // Calculate base score
    double baseScore = engagementScore * engagementRate * timeFactor * typeBonus;

    // ADD SIGNIFICANT RANDOM FACTOR (0.3 to 1.7 range) for variety
    final randomFactor = 0.3 + (random.nextDouble() * 1.4);
    double finalScore = baseScore * randomFactor;

    // User-specific randomization (based on user ID hash)
    final userId = post['user']?['id']?.toString() ?? '0';
    final userHash = userId.hashCode % 1000;
    final userRandomFactor = 0.8 + ((userHash % 400) / 1000.0);
    finalScore *= userRandomFactor;

    return {
      'post': post,
      'score': finalScore,
      'engagement': engagementScore,
      'engagement_rate': engagementRate,
      'time_factor': timeFactor,
      'random_factor': randomFactor,
      'type_bonus': typeBonus,
    };
  }).toList();

  // Sort by score but with occasional random swaps
  postsWithScore.sort((a, b) {
    final scoreA = a['score'] as double;
    final scoreB = b['score'] as double;
    
    // 25% chance to randomly swap posts regardless of score
    if (random.nextDouble() < 0.25) {
      return random.nextBool() ? 1 : -1;
    }
    
    // Otherwise sort by score
    return scoreB.compareTo(scoreA);
  });

  // Mix content for better user experience
  final List<dynamic> finalPosts = [];
  final Map<String, int> userPostCount = {};
  final Map<String, int> postTypeCount = {
    'text': 0,
    'image': 0,
    'video': 0,
    'live': 0,
  };

  // Ensure variety in first 10 posts
  for (var item in postsWithScore) {
    if (finalPosts.length >= 50) break; // Limit feed size
    
    final post = item['post'] as Map<String, dynamic>;
    final userId = post['user']?['id']?.toString() ?? 'unknown';
    final postType = (post['post_type']?.toString() ?? 'text').toLowerCase();

    // Limit posts per user (max 2 in first 20 posts)
    userPostCount[userId] = (userPostCount[userId] ?? 0) + 1;
    if (finalPosts.length < 20 && userPostCount[userId]! > 2) continue;

    // Ensure variety of content types in first 20 posts
    if (finalPosts.length < 20) {
      postTypeCount[postType] = (postTypeCount[postType] ?? 0) + 1;
      if (postTypeCount[postType]! > 5) continue; // Max 5 of any type in first 20
    }

    finalPosts.add(post);
  }

  // If we don't have enough posts, add more without strict filtering
  if (finalPosts.length < 30) {
    for (var item in postsWithScore) {
      if (finalPosts.length >= 50) break;
      final post = item['post'] as Map<String, dynamic>;
      final postId = post['id']?.toString();
      
      if (postId != null && !finalPosts.any((p) => 
          (p as Map<String, dynamic>)['id']?.toString() == postId)) {
        finalPosts.add(post);
      }
    }
  }

  // Final shuffle for the first 10 posts to ensure randomness
  if (finalPosts.length > 10) {
    final firstTen = finalPosts.sublist(0, 10);
    final rest = finalPosts.sublist(10);
    firstTen.shuffle(random);
    finalPosts.clear();
    finalPosts.addAll(firstTen);
    finalPosts.addAll(rest);
  }

  debugPrint("📊 Feed algorithm: ${finalPosts.length} posts, "
      "Live streams: ${finalPosts.where((p) => p['post_type'] == 'live' && p['is_live'] == true).length}, "
      "Randomized for user variety");

  return finalPosts;
}
  // ============ VIDEO PRELOADING ============
  void _preloadNextVideos() {
    try {
      // Preload videos for next few posts
      final videoPosts = _feedPosts.where((post) {
        if (post is! Map<String, dynamic>) return false;

        final postType = (post['post_type']?.toString() ?? '').toLowerCase();
        final mediaUrl = post['media_url']?.toString();
        final postId = post['id']?.toString();

        return postType == 'video' &&
            mediaUrl != null &&
            mediaUrl.isNotEmpty &&
            postId != null &&
            !_preloadedVideos.containsKey(postId);
      }).take(3); // Preload next 3 videos

      for (var post in videoPosts) {
        final postMap = post as Map<String, dynamic>;
        final postId = postMap['id']?.toString();
        final videoUrl = postMap['media_url']?.toString();

        if (postId != null &&
            videoUrl != null &&
            !_preloadedVideos.containsKey(postId)) {
          _preloadedVideos[postId] = true;

          // Cache video info for faster loading
          _videoCache[postId] = {
            'url': videoUrl,
            'thumbnail': postMap['video_thumbnail'],
            'duration': postMap['video_duration'] ?? 0,
            'preloaded_at': DateTime.now(),
          };

          debugPrint("📥 Preloaded video for post: $postId");
        }
      }
    } catch (e) {
      debugPrint('Error in _preloadNextVideos: $e');
    }
  }

  Map<String, dynamic>? getPreloadedVideo(String postId) {
    return _videoCache[postId];
  }

  void clearVideoCache() {
    _videoCache.clear();
    _preloadedVideos.clear();
  }

  // ============ CREATE TEXT POST ============
  Future<bool> createTextPost({
    required String content,
    String bgColor = '#3b5998',
    String visibility = 'public',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await _postService.createTextPost(
        content: content,
        bgColor: bgColor,
        visibility: visibility,
      );

      _isLoading = false;

      if (result.containsKey('error')) {
        _error = result['error'].toString();
        notifyListeners();
        return false;
      }

      // Refresh feed to show new post
      await fetchFeed();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ============ CREATE IMAGE POST ============
  Future<bool> createImagePost({
    required String content,
    required File imageFile,
    String visibility = 'public',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final uploadResult = await _mediaService.uploadMedia(
        file: imageFile,
        mediaType: 'image',
      );

      if (!(uploadResult['success'] as bool? ?? false) ||
          uploadResult['url'] == null) {
        _isLoading = false;
        _error = (uploadResult['error'] ?? 'Failed to upload image').toString();
        notifyListeners();
        return false;
      }

      final postResult = await _postService.createPostWithMedia(
        content: content,
        postType: 'image',
        mediaUrls: [uploadResult['url'].toString()],
        visibility: visibility,
      );

      _isLoading = false;

      if (postResult.containsKey('error')) {
        _error = postResult['error'].toString();
        notifyListeners();
        return false;
      }

      await fetchFeed();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ============ CREATE MULTIPLE IMAGE POST ============
  Future<bool> createMultipleImagePost({
    required String content,
    required List<File> imageFiles,
    String visibility = 'public',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final uploadResult = await _mediaService.uploadMultipleMedia(
        files: imageFiles,
        mediaType: 'image',
      );

      if (!(uploadResult['success'] as bool? ?? false) ||
          uploadResult['uploaded'] == null) {
        _isLoading = false;
        _error =
            (uploadResult['error'] ?? 'Failed to upload images').toString();
        notifyListeners();
        return false;
      }

      final List<dynamic> uploadedFiles =
          uploadResult['uploaded'] as List<dynamic>;
      final List<String> imageUrls = [];

      for (var uploadedFile in uploadedFiles) {
        if (uploadedFile is Map && uploadedFile['url'] != null) {
          imageUrls.add(uploadedFile['url'].toString());
        }
      }

      if (imageUrls.isEmpty) {
        _isLoading = false;
        _error = 'No images were uploaded successfully';
        notifyListeners();
        return false;
      }

      final postResult = await _postService.createPostWithMedia(
        content: content,
        postType: 'image',
        mediaUrls: imageUrls,
        visibility: visibility,
      );

      _isLoading = false;

      if (postResult.containsKey('error')) {
        _error = postResult['error'].toString();
        notifyListeners();
        return false;
      }

      await fetchFeed();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ============ CREATE VIDEO POST ============
  Future<bool> createVideoPost({
    required String content,
    required File videoFile,
    String visibility = 'public',
  }) async {
    try {
      _isLoading = true;
      notifyListeners();

      final uploadResult = await _mediaService.uploadMedia(
        file: videoFile,
        mediaType: 'video',
      );

      if (!(uploadResult['success'] as bool? ?? false) ||
          uploadResult['url'] == null) {
        _isLoading = false;
        _error = (uploadResult['error'] ?? 'Failed to upload video').toString();
        notifyListeners();
        return false;
      }

      final postResult = await _postService.createPostWithMedia(
        content: content,
        postType: 'video',
        mediaUrls: [uploadResult['url'].toString()],
        videoThumbnail: uploadResult['thumbnail_url']?.toString(),
        videoDuration: (uploadResult['duration'] as num?)?.toInt() ?? 0,
        visibility: visibility,
      );

      _isLoading = false;

      if (postResult.containsKey('error')) {
        _error = postResult['error'].toString();
        notifyListeners();
        return false;
      }

      await fetchFeed();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ============ FIXED TOGGLE LIKE ============
  Future<bool> toggleLike(String postId) async {
    try {
      final result = await _postService.toggleLike(postId);

      if (result.containsKey('error')) {
        _error = result['error'].toString();
        notifyListeners();
        return false;
      }

      // Update the post in the feed
      final index = _feedPosts.indexWhere((post) {
        if (post is! Map<String, dynamic>) return false;
        return post['id']?.toString() == postId;
      });

      if (index != -1) {
        final post = _feedPosts[index] as Map<String, dynamic>;
        final liked = (result as Map)['liked'] as bool? ?? false;
        final likesCount = (result['likes_count'] as num?)?.toInt() ?? 0;

        _feedPosts[index] = {
          ...post,
          'likes_count': likesCount,
          'has_liked': liked,
          'liked': liked,
        };

        notifyListeners();
      }

      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ============ ADD COMMENT ============
  Future<bool> addComment({
    required String postId,
    required String content,
    String? parentCommentId,
  }) async {
    try {
      final result = await _postService.addComment(
        postId: postId,
        content: content,
        parentCommentId: parentCommentId,
      );

      if (result.containsKey('error')) {
        _error = result['error'].toString();
        notifyListeners();
        return false;
      }

      // Update comments count in feed
      final index = _feedPosts.indexWhere((post) {
        if (post is! Map<String, dynamic>) return false;
        return post['id']?.toString() == postId;
      });

      if (index != -1) {
        final post = _feedPosts[index] as Map<String, dynamic>;
        final currentCount = (post['comments_count'] as num?)?.toInt() ?? 0;

        _feedPosts[index] = {
          ...post,
          'comments_count': currentCount + 1,
        };

        notifyListeners();
      }

      return true;
    } catch (e) {
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // ============ START LIVE STREAM ============
  Future<Map<String, dynamic>?> startLiveStream(String content) async {
    try {
      _isLoading = true;
      notifyListeners();

      final result = await _postService.startLiveStream(content);

      _isLoading = false;

      if (result.containsKey('error')) {
        _error = result['error'].toString();
        notifyListeners();
        return null;
      }

      // Add to feed immediately
      if (result.containsKey('post')) {
        _feedPosts.insert(0, result['post']);
        notifyListeners();
      }

      return result as Map<String, dynamic>?;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return null;
    }
  }

  // ============ GET COMMENTS ============
  Future<List<dynamic>> getPostComments(String postId) async {
    try {
      return await _postService.getComments(postId);
    } catch (e) {
      debugPrint('Error getting comments: $e');
      return [];
    }
  }

  // ============ CLEAR ERROR ============
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
