// lib/services/user_service.dart - COMPLETE FIXED VERSION

import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'api_base_service.dart';

class UserService extends ApiBaseService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/social';
// Get my profile
  Future<Map<String, dynamic>> getMyProfile() async {
    try {
      print("🔄 Getting MY profile from /profiles/me/ ...");

      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/profiles/me/'),
        headers: headers,
      );

      print("📥 My profile response: ${response.statusCode}");

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print("✅ Got my profile successfully");
        print("   Username: ${data['user']?['username']}");
        print(
            "   Name: ${data['user']?['first_name']} ${data['user']?['last_name']}");
        return data;
      } else {
        print(
            "⚠️ Profile endpoint returned ${response.statusCode}: ${response.body}");
        throw Exception('Failed to get profile: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error getting my profile: $e');

      // Fallback: create basic profile from SharedPreferences
      try {
        final prefs = await SharedPreferences.getInstance();
        return {
          'user': {
            'id': prefs.getString('user_id') ?? '0',
            'username': prefs.getString('username') ?? 'user',
            'first_name': prefs.getString('first_name') ?? 'User',
            'last_name': prefs.getString('last_name') ?? '',
            'profile_picture': '',
          },
          'followers_count': 0,
          'following_count': 0,
          'posts_count': 0,
          'bio': '',
          'is_private': false,
        };
      } catch (e2) {
        print('❌ Even fallback failed: $e2');

        // Absolute last resort
        return {
          'user': {
            'id': '0',
            'username': 'user',
            'first_name': 'User',
            'last_name': '',
            'profile_picture': '',
          },
          'followers_count': 0,
          'following_count': 0,
          'posts_count': 0,
          'bio': '',
          'is_private': false,
        };
      }
    }
  }
// Create fallback profile

// NEW: Get current user profile correctly
// UPDATED getCurrentUserProfile - FIXED VERSION
// FINAL SIMPLE getCurrentUserProfile - works exactly like other user profiles
  Future<Map<String, dynamic>> getCurrentUserProfile() async {
    try {
      print("🔄 Loading MY profile (same as other users)...");

      // Get current user ID from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final currentUserId = prefs.getString('user_id');

      if (currentUserId == null || currentUserId.isEmpty) {
        throw Exception('User not logged in');
      }

      print("🎯 Current user ID: $currentUserId");

      // METHOD 1: Try to get profile by user ID (same as getUserProfileById)
      try {
        print("1️⃣ Getting profile by user ID (same as other users)...");
        return await getUserProfileById(currentUserId);
      } catch (e) {
        print("⚠️ getUserProfileById failed: $e");
      }

      // METHOD 2: Try to get current user's username and use getUserProfile
      try {
        final currentUsername = prefs.getString('username');
        if (currentUsername != null && currentUsername.isNotEmpty) {
          print("2️⃣ Getting profile by username: $currentUsername");
          return await getUserProfile(currentUsername);
        }
      } catch (e) {
        print("⚠️ getUserProfile failed: $e");
      }

      // METHOD 3: Use the /profiles/me/ endpoint
      try {
        print("3️⃣ Using /profiles/me/ endpoint");
        final headers = await getHeaders();
        final response = await http.get(
          Uri.parse('$_baseUrl/profiles/me/'),
          headers: headers,
        );

        if (response.statusCode == 200) {
          return json.decode(response.body);
        }
      } catch (e) {
        print("⚠️ /profiles/me/ failed: $e");
      }

      // Last resort: Simple profile
      print("🔄 Creating simple profile");
      return {
        'user': {
          'id': currentUserId,
          'username': 'user_$currentUserId',
          'first_name': prefs.getString('first_name') ?? 'User',
          'last_name': prefs.getString('last_name') ?? '',
          'profile_picture': '',
        },
        'followers_count': 0,
        'following_count': 0,
        'posts_count': 0,
        'bio': '',
        'is_private': false,
      };
    } catch (e) {
      print('❌ Error in getCurrentUserProfile: $e');
      return _createFallbackProfile();
    }
  }

// Fallback profile creator
  Map<String, dynamic> _createFallbackProfile() {
    return {
      'user': {
        'id': '0',
        'username': 'user',
        'first_name': 'User',
        'last_name': '',
        'profile_picture': '',
      },
      'followers_count': 0,
      'following_count': 0,
      'posts_count': 0,
      'bio': '',
      'is_private': false,
    };
  }

// Future<Map<String, dynamic>> _createFallbackProfile() async {
//   try {
//     final prefs = await SharedPreferences.getInstance();
//     final username = prefs.getString('username') ?? 'user';
//     final firstName = prefs.getString('first_name') ?? 'User';
//     final lastName = prefs.getString('last_name') ?? '';
//     final userId = prefs.getString('user_id') ?? '0';

//     print("🔄 Creating fallback profile for: $username");

//     return {
//       'user': {
//         'id': userId,
//         'username': username,
//         'first_name': firstName,
//         'last_name': lastName,
//         'profile_picture': '',
//       },
//       'followers_count': 0,
//       'following_count': 0,
//       'posts_count': 0,
//       'bio': '',
//       'is_private': false,
//     };
//   } catch (e) {
//     print('❌ Error creating fallback profile: $e');
//     return {
//       'user': {
//         'username': 'user',
//         'first_name': 'User',
//         'last_name': '',
//         'profile_picture': '',
//       },
//       'followers_count': 0,
//       'following_count': 0,
//       'posts_count': 0,
//       'bio': '',
//       'is_private': false,
//     };
//   }
// }

// Add this method to user_service.dart

// Add this temporary test method to user_service.dart
Future<void> testUserProfileMethods() async {
  print("🧪 TESTING USER PROFILE METHODS 🧪");
  
  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getString('user_id');
  final username = prefs.getString('username');
  
  print("User ID: $userId");
  print("Username: $username");
  
  if (userId != null) {
    // Test getUserProfileById
    try {
      print("\n1. Testing getUserProfileById for ID $userId");
      final profile = await getUserProfileById(userId);
      print("✅ getUserProfileById SUCCESS!");
      print("   Username in response: ${profile['user']?['username']}");
      print("   Name: ${profile['user']?['first_name']} ${profile['user']?['last_name']}");
    } catch (e) {
      print("❌ getUserProfileById FAILED: $e");
    }
  }
  
  if (username != null && username.isNotEmpty) {
    // Test getUserProfile
    try {
      print("\n2. Testing getUserProfile for username $username");
      final profile = await getUserProfile(username);
      print("✅ getUserProfile SUCCESS!");
      print("   Username in response: ${profile['user']?['username']}");
    } catch (e) {
      print("❌ getUserProfile FAILED: $e");
    }
  }
  
  // Test /profiles/me/
  try {
    print("\n3. Testing /profiles/me/ endpoint");
    final headers = await getHeaders();
    final response = await http.get(
      Uri.parse('$_baseUrl/profiles/me/'),
      headers: headers,
    );
    print("Response status: ${response.statusCode}");
    print("Response body: ${response.body.substring(0, 200)}...");
  } catch (e) {
    print("❌ /profiles/me/ FAILED: $e");
  }
}
  Future<Map<String, dynamic>> getCompleteProfileByMatric() async {
    try {
      // Get current user's matric from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final matric = prefs.getString('matric');
      final userId = prefs.getString('user_id');
      final username = prefs.getString('username');
      final firstName = prefs.getString('first_name');
      final lastName = prefs.getString('last_name');
      final email = prefs.getString('email');
      final role = prefs.getString('role');

      print("🔍 Getting complete profile by matric: $matric");

      if (matric == null || matric.isEmpty) {
        print("⚠️ No matric found in storage, using username as fallback");
        // Use username as fallback identifier
        if (username != null && username.isNotEmpty && username != 'user') {
          try {
            print("🔄 Trying to get profile by username: $username");
            return await getUserProfile(username);
          } catch (e) {
            print("⚠️ Could not get profile by username: $e");
          }
        }

        // Final fallback to user ID
        if (userId != null && userId.isNotEmpty) {
          try {
            print("🔄 Trying to get profile by user ID: $userId");
            return await getUserProfileById(userId);
          } catch (e) {
            print("⚠️ Could not get profile by user ID: $e");
          }
        }

        throw Exception('No valid user identifier found');
      }

      // STEP 1: Try to get profile by user ID first (most reliable)
      if (userId != null && userId.isNotEmpty) {
        try {
          print("1️⃣ Trying profile by user ID: $userId");
          final profile = await getUserProfileById(userId);
          print("✅ Success: Got profile by ID: $userId");
          return profile;
        } catch (e) {
          print("⚠️ Failed to get profile by ID: $e");
        }
      }

      // STEP 2: Try the new matric-based API endpoint
      try {
        print("2️⃣ Trying matric-based API endpoint");
        final headers = await getHeaders();
        final response = await http.get(
          Uri.parse('$_baseUrl/profile/by-matric/?matric=$matric'),
          headers: headers,
        );

        print("📥 Matric endpoint response: ${response.statusCode}");

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          print("✅ Success: Got profile by matric endpoint");
          return data;
        } else if (response.statusCode == 404) {
          print("⚠️ Matric endpoint: User not found, trying search...");
        } else {
          print(
              "⚠️ Matric endpoint failed with status: ${response.statusCode}");
        }
      } catch (e) {
        print("⚠️ Matric endpoint failed: $e");
      }

      // STEP 3: Search users by matric using the search endpoint
      print("3️⃣ Searching users by matric: $matric");
      try {
        final headers = await getHeaders();
        final searchResponse = await http.get(
          Uri.parse('$_baseUrl/search/?q=$matric'),
          headers: headers,
        );

        print("📥 Search response: ${searchResponse.statusCode}");

        if (searchResponse.statusCode == 200) {
          final data = json.decode(searchResponse.body);
          final users = data['users'] ?? [];
          print("🔍 Found ${users.length} users in search");

          // Find the user with matching matric
          for (var i = 0; i < users.length; i++) {
            final user = users[i];
            final userMatric = user['matric']?.toString();
            final userUsername = user['username']?.toString();

            print("   User $i: matric=$userMatric, username=$userUsername");

            if (userMatric == matric &&
                userUsername != null &&
                userUsername.isNotEmpty) {
              print("✅ Found matching user by matric: $userUsername");
              try {
                return await getUserProfile(userUsername);
              } catch (e) {
                print("⚠️ Could not get profile for found user: $e");
                continue;
              }
            }
          }
        }
      } catch (e) {
        print("⚠️ Search by matric failed: $e");
      }

      // STEP 4: Try by username as fallback
      if (username != null && username.isNotEmpty && username != 'user') {
        try {
          print("4️⃣ Trying profile by username: $username");
          return await getUserProfile(username);
        } catch (e) {
          print("⚠️ Failed to get profile by username: $e");
        }
      }

      // STEP 5: If all else fails, create a comprehensive profile from stored data
      print("5️⃣ Creating comprehensive profile from stored data");

      final completeProfile = {
        'user': {
          'id': userId ?? '0',
          'username': username ?? 'user',
          'matric': matric,
          'first_name': firstName ?? 'User',
          'last_name': lastName ?? '',
          'email': email ?? '',
          'role': role ?? 'student',
          'profile_picture': '',
        },
        'followers_count': 0,
        'following_count': 0,
        'posts_count': 0,
        'bio': '',
        'website': '',
        'social_links': {},
        'profile_theme': 'default',
        'is_private': false,
        'created_at': DateTime.now().toIso8601String(),
        'updated_at': DateTime.now().toIso8601String(),
      };

      // print("✅ Created comprehensive fallback profile");
      // print("   Username: ${completeProfile['user']['username']}");
      // print("   Name: ${completeProfile['user']['first_name']} ${completeProfile['user']['last_name']}");
      // print("   Matric: ${completeProfile['user']['matric']}");

      return completeProfile;
    } catch (e) {
      print('❌ Critical error in getCompleteProfileByMatric: $e');

      // Absolute last resort fallback
      final prefs = await SharedPreferences.getInstance();
      final username = prefs.getString('username') ?? 'user';
      final firstName = prefs.getString('first_name') ?? 'User';
      final userId = prefs.getString('user_id') ?? '0';

      return {
        'user': {
          'id': userId,
          'username': username,
          'first_name': firstName,
          'last_name': '',
          'profile_picture': '',
        },
        'followers_count': 0,
        'following_count': 0,
        'posts_count': 0,
        'bio': '',
        'is_private': false,
      };
    }
  }

  Future<Map<String, dynamic>> _getMyProfileWithRealUsername() async {
    try {
      // Get the REAL username from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final username = prefs.getString('username');
      final firstName = prefs.getString('first_name');
      final lastName = prefs.getString('last_name');
      final userId = prefs.getString('user_id');

      print("🔍 Real username from storage: $username");
      print("🔍 User ID from storage: $userId");

      if (username != null && username.isNotEmpty && username != 'user') {
        // Try to get profile by real username
        try {
          return await getUserProfile(username);
        } catch (e) {
          print("⚠️ Could not get profile by username $username: $e");
        }
      }

      // If username is 'user' or not found, create a proper profile
      final realUsername = username ?? 'unknown';
      final realFirstName = firstName ?? 'User';

      return {
        'user': {
          'id': userId ?? '0',
          'username': realUsername,
          'first_name': realFirstName,
          'last_name': lastName ?? '',
          'profile_picture': '',
        },
        'followers_count': 0,
        'following_count': 0,
        'posts_count': 0,
        'bio': '',
        'is_private': false,
      };
    } catch (e) {
      print('❌ Error in profile fallback: $e');
      return {
        'user': {
          'username': 'user',
          'first_name': 'User',
          'last_name': '',
          'profile_picture': '',
        },
        'followers_count': 0,
        'following_count': 0,
        'posts_count': 0,
        'bio': '',
        'is_private': false,
      };
    }
  }

  // lib/services/user_service.dart - ADD THESE METHODS
// Get user profile by ID - SIMPLE VERSION
Future<Map<String, dynamic>> getUserProfileById(String userId) async {
  try {
    final headers = await getHeaders();
    print("📡 Getting user profile by ID: $userId");
    
    // This is the URL that should work
    final response = await http.get(
      Uri.parse('$_baseUrl/user/by-id/$userId/profile/'), // Make sure this is correct
      headers: headers,
    );
    
    print("📥 Profile by ID response: ${response.statusCode}");
    
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      print("⚠️ Profile by ID returned ${response.statusCode}: ${response.body}");
      throw Exception('Failed to get profile: ${response.statusCode}');
    }
  } catch (e) {
    print('❌ Error fetching user profile by ID: $e');
    rethrow;
  }
}

// In user_service.dart - ADD a method to check live status
Future<bool> isUserLive(String username) async {
  try {
    final headers = await getHeaders();
    final response = await http.get(
      Uri.parse('$_baseUrl/user/$username/live-status/'),
      headers: headers,
    );
    
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      return data['is_live'] ?? false;
    }
    return false;
  } catch (e) {
    print('❌ Error checking live status: $e');
    return false;
  }
}

// Get user posts by ID
  Future<List<dynamic>> getUserPostsById(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/user/by-id/$userId/posts/'),
        headers: headers,
      );

      final data = handleResponse(response);
      return data['posts'] ?? [];
    } catch (e) {
      print('❌ Error fetching user posts by ID: $e');
      return [];
    }
  }

// Get user followers by ID
  Future<List<dynamic>> getUserFollowersById(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/user/by-id/$userId/followers/'),
        headers: headers,
      );

      final data = handleResponse(response);
      return data['followers'] ?? [];
    } catch (e) {
      print('❌ Error fetching followers by ID: $e');
      return [];
    }
  }

// Get user following by ID
  Future<List<dynamic>> getUserFollowingById(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/user/by-id/$userId/following/'),
        headers: headers,
      );

      final data = handleResponse(response);
      return data['following'] ?? [];
    } catch (e) {
      print('❌ Error fetching following by ID: $e');
      return [];
    }
  }

  // Fallback for my profile
  Future<Map<String, dynamic>> _getMyProfileFallback() async {
    try {
      final headers = await getHeaders();

      // Try to get current user from auth endpoint
      final authResponse = await http.get(
        Uri.parse('http://192.168.1.196:8080/api/auth/me/'),
        headers: headers,
      );

      if (authResponse.statusCode == 200) {
        final userData = json.decode(authResponse.body);
        final username = userData['username']?.toString();

        if (username != null && username.isNotEmpty) {
          // Use username to get profile
          return await getUserProfile(username);
        }
      }

      // If still no luck, try the profiles endpoint with current user
      print("🔄 Trying profiles endpoint without 'me' path");
      final response = await http.get(
        Uri.parse('$_baseUrl/profiles/'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data is List && data.isNotEmpty) {
          // Find the current user's profile in the list
          final currentUserId = await _getCurrentUserId();
          for (var profile in data) {
            if (profile['user']?['id']?.toString() == currentUserId) {
              return profile;
            }
          }
        }
      }

      // Last resort: create a basic profile
      return {
        'user': {
          'username': 'user',
          'first_name': 'User',
          'last_name': '',
          'profile_picture': '',
        },
        'followers_count': 0,
        'following_count': 0,
        'posts_count': 0,
        'bio': '',
        'is_private': false,
      };
    } catch (e) {
      print('❌ Error in profile fallback: $e');
      return {
        'error': 'Could not load profile',
        'user': {
          'username': 'user',
          'first_name': 'User',
          'last_name': '',
        }
      };
    }
  }

  Future<String?> _getCurrentUserId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('user_id');
    } catch (e) {
      return null;
    }
  }

  // Get user profile by username
  Future<Map<String, dynamic>> getUserProfile(String username) async {
    try {
      final headers = await getHeaders();
      print("📡 Getting user profile for: $username");

      final response = await http.get(
        Uri.parse('$_baseUrl/profiles/$username/'),
        headers: headers,
      );

      print("📥 User profile response: ${response.statusCode}");

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else if (response.statusCode == 404) {
        // User profile not found, check if it's the current user
        final prefs = await SharedPreferences.getInstance();
        final currentUsername = prefs.getString('username');

        if (username == currentUsername) {
          // It's the current user, create a basic profile
          return {
            'user': {
              'username': username,
              'first_name': prefs.getString('first_name') ?? username,
              'last_name': prefs.getString('last_name') ?? '',
              'profile_picture': '',
            },
            'followers_count': 0,
            'following_count': 0,
            'posts_count': 0,
            'bio': '',
            'is_private': false,
          };
        } else {
          // Other user not found
          throw Exception('User not found: $username');
        }
      } else {
        throw Exception('Failed to get profile: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching user profile: $e');
      rethrow;
    }
  }

  // Get user profile by ID
// ============ FOLLOW SYSTEM ============

  // Follow a user
  Future<Map<String, dynamic>> followUser(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http.post(
        Uri.parse('$_baseUrl/follows/'),
        headers: headers,
        body: json.encode({'following_id': userId}),
      );

      return handleResponse(response);
    } catch (e) {
      print('Error following user: $e');
      return {'error': e.toString()};
    }
  }

  // Unfollow a user
  Future<Map<String, dynamic>> unfollowUser(String followId) async {
    try {
      final headers = await getHeaders();
      final response = await http.delete(
        Uri.parse('$_baseUrl/follows/$followId/'),
        headers: headers,
      );

      return handleResponse(response);
    } catch (e) {
      print('Error unfollowing user: $e');
      return {'error': e.toString()};
    }
  }

  // Check if following a user
  Future<bool> isFollowingUser(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/follows/following/?user_id=$userId'),
        headers: headers,
      );

      final data = handleResponse(response);
      return data['is_following'] ?? false;
    } catch (e) {
      print('Error checking follow status: $e');
      return false;
    }
  }

  // Get follow relationship
  Future<Map<String, dynamic>> getFollowRelationship(String userId) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/follows/relationship/?user_id=$userId'),
        headers: headers,
      );

      return handleResponse(response);
    } catch (e) {
      print('Error fetching follow relationship: $e');
      return {'is_following': false, 'follow_id': null};
    }
  }

  // Get user followers
  Future<List<dynamic>> getUserFollowers(String username) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/user/$username/followers/'),
        headers: headers,
      );

      final data = handleResponse(response);
      return data['followers'] ?? [];
    } catch (e) {
      print('Error fetching followers: $e');
      return [];
    }
  }

  // Get user following
  Future<List<dynamic>> getUserFollowing(String username) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/user/$username/following/'),
        headers: headers,
      );

      final data = handleResponse(response);
      return data['following'] ?? [];
    } catch (e) {
      print('Error fetching following: $e');
      return [];
    }
  }

  // ============ SEARCH ============

  // Search users
  Future<List<dynamic>> searchUsers(String query) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/search/?q=$query'),
        headers: headers,
      );

      final data = handleResponse(response);
      return data['users'] ?? [];
    } catch (e) {
      print('Error searching users: $e');
      return [];
    }
  }

  // ============ USER STATS ============

  // Get user stats
  Future<Map<String, dynamic>> getUserStats(String username) async {
    try {
      final headers = await getHeaders();
      final response = await http.get(
        Uri.parse('$_baseUrl/user/$username/stats/'),
        headers: headers,
      );

      return handleResponse(response);
    } catch (e) {
      print('Error fetching user stats: $e');
      return {'error': e.toString()};
    }
  }
}
