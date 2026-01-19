// lib/social/services/social_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:catuc/utils/url_helper.dart';
import 'package:catuc/services/auth_service.dart';

class SocialService {
  final AuthService _authService;

  SocialService(this._authService);

  // Helper method for API calls
  Future<Map<String, String>> _getHeaders() async {
    final token = await _authService.getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  Future<Map<String, String>> _getMultipartHeaders() async {
    final token = await _authService.getToken();
    return {
      if (token != null && token.isNotEmpty) 'Authorization': 'Token $token',
    };
  }

  // Get personalized feed
  Future<List<Map<String, dynamic>>> getFeed() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse(UrlHelper.getApiUrl('social/posts/feed/')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load feed: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting feed: $e');
      throw e;
    }
  }

  // Upload media to Cloudinary
  Future<Map<String, dynamic>> uploadMedia(File file, String mediaType) async {
    try {
      final headers = await _getMultipartHeaders();
      
      var request = http.MultipartRequest(
        'POST',
        Uri.parse(UrlHelper.getApiUrl('social/posts/upload_media/')),
      );

      request.headers.addAll(headers);
      request.fields['media_type'] = mediaType;
      request.files.add(await http.MultipartFile.fromPath('file', file.path));

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to upload media: ${response.statusCode}');
      }
    } catch (e) {
      print('Error uploading media: $e');
      throw e;
    }
  }

  // Create post
  Future<Map<String, dynamic>> createPost({
    required String title,
    required String description,
    required String postType,
    String? mediaUrl,
    String? thumbnailUrl,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(UrlHelper.getApiUrl('social/posts/')),
        headers: headers,
        body: json.encode({
          'title': title,
          'description': description,
          'post_type': postType,
          'media_url': mediaUrl,
          'thumbnail_url': thumbnailUrl,
        }),
      );

      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to create post: ${response.statusCode}');
      }
    } catch (e) {
      print('Error creating post: $e');
      throw e;
    }
  }

  // Like post
  Future<Map<String, dynamic>> likePost(int postId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(UrlHelper.getApiUrl('social/posts/$postId/like/')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to like post: ${response.statusCode}');
      }
    } catch (e) {
      print('Error liking post: $e');
      throw e;
    }
  }

  // Unlike post
  Future<Map<String, dynamic>> unlikePost(int postId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(UrlHelper.getApiUrl('social/posts/$postId/unlike/')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to unlike post: ${response.statusCode}');
      }
    } catch (e) {
      print('Error unliking post: $e');
      throw e;
    }
  }

  // Get comments
  Future<List<Map<String, dynamic>>> getComments(int postId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse(UrlHelper.getApiUrl('social/posts/$postId/comments/')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load comments: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting comments: $e');
      throw e;
    }
  }

  // Add comment
  Future<Map<String, dynamic>> addComment(int postId, String text) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(UrlHelper.getApiUrl('social/posts/$postId/comments/')),
        headers: headers,
        body: json.encode({'text': text}),
      );

      if (response.statusCode == 201) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to add comment: ${response.statusCode}');
      }
    } catch (e) {
      print('Error adding comment: $e');
      throw e;
    }
  }

  // Record view
  Future<void> recordView(int postId, int watchDuration) async {
    try {
      final headers = await _getHeaders();
      await http.post(
        Uri.parse(UrlHelper.getApiUrl('social/posts/$postId/view/')),
        headers: headers,
        body: json.encode({'watch_duration': watchDuration}),
      );
    } catch (e) {
      print('Error recording view: $e');
    }
  }

  // Get my profile
  Future<Map<String, dynamic>> getMyProfile() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse(UrlHelper.getApiUrl('social/users/my_profile/')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load profile: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting profile: $e');
      throw e;
    }
  }

  // Get user profile
  Future<Map<String, dynamic>> getUserProfile(int userId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse(UrlHelper.getApiUrl('social/users/profile/?user_id=$userId')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        throw Exception('Failed to load profile: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting user profile: $e');
      throw e;
    }
  }

  // Search users
  Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse(UrlHelper.getApiUrl('social/users/search/?q=$query')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to search users: ${response.statusCode}');
      }
    } catch (e) {
      print('Error searching users: $e');
      throw e;
    }
  }

  // Follow user
  Future<void> followUser(int userId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(UrlHelper.getApiUrl('social/users/follow/')),
        headers: headers,
        body: json.encode({'user_id': userId}),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to follow user: ${response.statusCode}');
      }
    } catch (e) {
      print('Error following user: $e');
      throw e;
    }
  }

  // Unfollow user
  Future<void> unfollowUser(int userId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse(UrlHelper.getApiUrl('social/users/unfollow/')),
        headers: headers,
        body: json.encode({'user_id': userId}),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to unfollow user: ${response.statusCode}');
      }
    } catch (e) {
      print('Error unfollowing user: $e');
      throw e;
    }
  }

  // Get user posts
  Future<List<Map<String, dynamic>>> getUserPosts(int userId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse(UrlHelper.getApiUrl('social/users/user_posts/?user_id=$userId')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load posts: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting user posts: $e');
      throw e;
    }
  }

  // Get followers
  Future<List<Map<String, dynamic>>> getFollowers(int userId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse(UrlHelper.getApiUrl('social/users/followers/?user_id=$userId')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load followers: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting followers: $e');
      throw e;
    }
  }

  // Get following
  Future<List<Map<String, dynamic>>> getFollowing(int userId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse(UrlHelper.getApiUrl('social/users/following/?user_id=$userId')),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.cast<Map<String, dynamic>>();
      } else {
        throw Exception('Failed to load following: ${response.statusCode}');
      }
    } catch (e) {
      print('Error getting following: $e');
      throw e;
    }
  }
}