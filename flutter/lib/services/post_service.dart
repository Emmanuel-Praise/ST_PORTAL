// lib/services/post_service.dart - COMPLETE VERSION
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'api_base_service.dart';

class PostService extends ApiBaseService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/social';
  
  // ============ GET FEED ============
// In post_service.dart - UPDATE getFeed method
Future<Map<String, dynamic>> getFeed({int page = 1}) async {
  try {
    final headers = await getHeaders();
    final response = await http.get(
      Uri.parse('$_baseUrl/feed/?page=$page'),
      headers: headers,
    );

    print('📥 Feed response: ${response.statusCode}');
    print('📥 Feed body: ${response.body}');
    
    return handleResponse(response);
  } catch (e) {
    print('❌ Error fetching feed: $e');
    return {'error': e.toString(), 'results': []};
  }
}

  

  // ============ CREATE TEXT POST ============
  Future<Map<String, dynamic>> createTextPost({
    required String content,
    String bgColor = '#3b5998',
    String visibility = 'public',
  }) async {
    try {
      final headers = await getHeaders();
      
      print('📤 Creating text post: $content');
      
      final response = await http.post(
        Uri.parse('$_baseUrl/posts/'),
        headers: headers,
        body: json.encode({
          'content': content,
          'post_type': 'text',
          'bg_color': bgColor,
          'visibility': visibility,
        }),
      );

      print('📥 Text post response: ${response.statusCode} - ${response.body}');
      return handleResponse(response);
    } catch (e) {
      print('❌ Error creating text post: $e');
      return {'error': e.toString()};
    }
  }

  // ============ CREATE POST WITH MEDIA ============
  Future<Map<String, dynamic>> createPostWithMedia({
    required String content,
    required String postType,
    required List<String> mediaUrls,
    String? videoThumbnail,
    int? videoDuration,
    String visibility = 'public',
  }) async {
    try {
      final headers = await getHeaders();
      
      print('📤 Creating $postType post:');
      print('  Content: $content');
      print('  Media URLs: $mediaUrls');
      print('  Video thumbnail: $videoThumbnail');
      print('  Video duration: $videoDuration');
      
      final Map<String, dynamic> body = {
        'content': content,
        'post_type': postType,
        'visibility': visibility,
      };
      
      // Add media URLs if provided
      if (mediaUrls.isNotEmpty) {
        body['media_urls'] = mediaUrls;
        body['media_url'] = mediaUrls[0];
      }
      
      // Add video-specific fields
      if (postType == 'video') {
        if (videoThumbnail != null && videoThumbnail.isNotEmpty) {
          body['video_thumbnail'] = videoThumbnail;
        }
        if (videoDuration != null) {
          body['video_duration'] = videoDuration;
        }
      }
      
      final response = await http.post(
        Uri.parse('$_baseUrl/posts/'),
        headers: headers,
        body: json.encode(body),
      );
      
      print('📥 $postType post response: ${response.statusCode} - ${response.body}');
      return handleResponse(response);
    } catch (e) {
      print('❌ Error creating $postType post: $e');
      return {'error': e.toString()};
    }
  }

  // ============ CREATE POST WITH FILE UPLOAD ============
  Future<Map<String, dynamic>> createPostWithFileUpload({
    required String content,
    required String postType,
    required List<http.MultipartFile> files,
    String visibility = 'public',
  }) async {
    try {
      final multipartHeaders = await getMultipartHeaders();

      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/create-post/'),
      );

      request.headers.addAll(multipartHeaders);

      // Add text fields
      request.fields['content'] = content;
      request.fields['post_type'] = postType;
      request.fields['visibility'] = visibility;

      // Add files
      for (var file in files) {
        request.files.add(file);
      }

      print('📤 Uploading ${files.length} files for $postType post');
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      print('📥 File upload response: ${response.statusCode} - ${response.body}');
      return handleResponse(response);
    } catch (e) {
      print('❌ Error creating post with file upload: $e');
      return {'error': e.toString()};
    }
  }

  // ============ LIKE/UNLIKE POST ============
  Future<Map<String, dynamic>> toggleLike(String postId) async {
    try {
      final headers = await getHeaders();
      
      print('❤️ Toggling like for post: $postId');
      
      final response = await http.post(
        Uri.parse('$_baseUrl/posts/$postId/like/'),
        headers: headers,
      );

      final result = handleResponse(response);
      print('👍 Like response: $result');
      return result;
    } catch (e) {
      print('❌ Error toggling like: $e');
      return {'error': e.toString()};
    }
  }

  // ============ ADD COMMENT ============
  Future<Map<String, dynamic>> addComment({
    required String postId,
    required String content,
    String? parentCommentId,
  }) async {
    try {
      final headers = await getHeaders();
      
      final Map<String, dynamic> body = {
        'content': content,
      };
      
      if (parentCommentId != null && parentCommentId.isNotEmpty) {
        body['parent'] = parentCommentId;
      }
      
      print('💬 Adding comment to post $postId: $content');
      
      final response = await http.post(
        Uri.parse('$_baseUrl/posts/$postId/comment/'),
        headers: headers,
        body: json.encode(body),
      );

      print('📝 Comment response: ${response.statusCode} - ${response.body}');
      return handleResponse(response);
    } catch (e) {
      print('❌ Error adding comment: $e');
      return {'error': e.toString()};
    }
  }

  // ============ GET COMMENTS ============
  Future<List<dynamic>> getComments(String postId) async {
    try {
      final headers = await getHeaders();
      
      print('📋 Getting comments for post: $postId');
      
      final response = await http.get(
        Uri.parse('$_baseUrl/posts/$postId/comments/'),
        headers: headers,
      );

      final data = handleResponse(response);
      final comments = data['results'] ?? [];
      print('📋 Found ${comments.length} comments');
      return comments;
    } catch (e) {
      print('❌ Error fetching comments: $e');
      return [];
    }
  }

  // ============ GET POST BY ID ============
  Future<Map<String, dynamic>> getPost(String postId) async {
    try {
      final headers = await getHeaders();
      
      final response = await http.get(
        Uri.parse('$_baseUrl/posts/$postId/'),
        headers: headers,
      );

      return handleResponse(response);
    } catch (e) {
      print('❌ Error fetching post: $e');
      return {'error': e.toString()};
    }
  }

  // ============ DELETE POST ============
  Future<Map<String, dynamic>> deletePost(String postId) async {
    try {
      final headers = await getHeaders();
      
      final response = await http.delete(
        Uri.parse('$_baseUrl/posts/$postId/'),
        headers: headers,
      );

      return handleResponse(response);
    } catch (e) {
      print('❌ Error deleting post: $e');
      return {'error': e.toString()};
    }
  }

  // ============ GET LIVE STREAMS ============
  Future<List<dynamic>> getLiveStreams() async {
    try {
      final headers = await getHeaders();
      
      final response = await http.get(
        Uri.parse('$_baseUrl/live-streams/'),
        headers: headers,
      );

      final data = handleResponse(response);
      return data['results'] ?? [];
    } catch (e) {
      print('❌ Error fetching live streams: $e');
      return [];
    }
  }

  // ============ START LIVE STREAM ============
  Future<Map<String, dynamic>> startLiveStream(String title) async {
    try {
      final headers = await getHeaders();
      
      final response = await http.post(
        Uri.parse('$_baseUrl/live/start/'),
        headers: headers,
        body: json.encode({'title': title}),
      );

      return handleResponse(response);
    } catch (e) {
      print('❌ Error starting live stream: $e');
      return {'error': e.toString()};
    }
  }

  // ============ JOIN LIVE STREAM ============
  Future<Map<String, dynamic>> joinLiveStream(String postId) async {
    try {
      final headers = await getHeaders();
      
      final response = await http.post(
        Uri.parse('$_baseUrl/live/join/$postId/'),
        headers: headers,
      );

      return handleResponse(response);
    } catch (e) {
      print('❌ Error joining live stream: $e');
      return {'error': e.toString()};
    }
  }

  // ============ END LIVE STREAM ============
  Future<Map<String, dynamic>> endLiveStream(String postId) async {
    try {
      final headers = await getHeaders();
      
      final response = await http.post(
        Uri.parse('$_baseUrl/live/end/$postId/'),
        headers: headers,
      );

      return handleResponse(response);
    } catch (e) {
      print('❌ Error ending live stream: $e');
      return {'error': e.toString()};
    }
  }

  // ============ GET USER POSTS ============
  Future<List<dynamic>> getUserPosts(String username) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/user/$username/posts/'),
        headers: headers,
      );
      
      final data = handleResponse(response);
      return data['posts'] ?? [];
    } catch (e) {
      print('❌ Error fetching user posts: $e');
      return [];
    }
  }
  

  Future<Map<String, dynamic>> getLiveStreamToken(String channelName) async {
  try {
    final headers = await getHeaders();
    final response = await http.post(
      Uri.parse('$_baseUrl/live/token/'),
      headers: headers,
      body: json.encode({'channel_name': channelName}),
    );
    
    return handleResponse(response);
  } catch (e) {
    print('❌ Error getting live stream token: $e');
    return {'error': e.toString()};
  }
}

Future<Map<String, dynamic>> updateStreamQuality(String postId, Map<String, dynamic> qualitySettings) async {
  try {
    final headers = await getHeaders();
    final response = await http.post(
      Uri.parse('$_baseUrl/live/quality/$postId/'),
      headers: headers,
      body: json.encode(qualitySettings),
    );
    
    return handleResponse(response);
  } catch (e) {
    print('❌ Error updating stream quality: $e');
    return {'error': e.toString()};
  }
}

  // ============ INCREMENT VIEW COUNT ============
  Future<Map<String, dynamic>> incrementViewCount(String postId) async {
    try {
      final headers = await getHeaders();
      
      final response = await http.post(
        Uri.parse('$_baseUrl/posts/$postId/view/'),
        headers: headers,
      );

      return handleResponse(response);
    } catch (e) {
      print('❌ Error incrementing view count: $e');
      return {'error': e.toString()};
    }
  }
}