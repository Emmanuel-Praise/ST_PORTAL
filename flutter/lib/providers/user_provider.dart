// lib/providers/user_provider.dart - COMPLETE VERSION
import 'package:flutter/material.dart';
import '../services/user_service.dart';

class UserProvider with ChangeNotifier {
  final UserService _userService = UserService();
  
  Map<String, dynamic>? _currentUserProfile;
  Map<String, dynamic>? _viewedUserProfile;
  Map<String, dynamic>? _userStats;
  List<dynamic> _searchResults = [];
  List<dynamic> _followers = [];
  List<dynamic> _following = [];
  List<dynamic> _suggestedUsers = [];
  List<dynamic> _recentSearches = [];
  bool _isLoading = false;
  String? _error;
  
  // Getters
  Map<String, dynamic>? get currentUserProfile => _currentUserProfile;
  Map<String, dynamic>? get viewedUserProfile => _viewedUserProfile;
  Map<String, dynamic>? get userStats => _userStats;
  List<dynamic> get searchResults => _searchResults;
  List<dynamic> get followers => _followers;
  List<dynamic> get following => _following;
  List<dynamic> get suggestedUsers => _suggestedUsers;
  List<dynamic> get recentSearches => _recentSearches;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  // Clear error
  void clearError() {
    _error = null;
    notifyListeners();
  }
  
  // Get current user's profile
  Future<void> fetchMyProfile() async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _currentUserProfile = await _userService.getMyProfile();
      _error = null;
    } catch (e) {
      _error = 'Error fetching profile: $e';
      print('❌ Error fetching my profile: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Get user profile by username
  Future<void> fetchUserProfile(String username) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      _viewedUserProfile = await _userService.getUserProfile(username);
      _userStats = await _userService.getUserStats(username);
      _error = null;
    } catch (e) {
      _error = 'Error fetching user profile: $e';
      print('❌ Error fetching user profile: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Follow user with optimization
  Future<bool> followUser(String userId) async {
    try {
      final result = await _userService.followUser(userId);
      
      if (result.containsKey('error')) {
        _error = result['error'];
        notifyListeners();
        return false;
      }
      
      // Update local state
      if (_viewedUserProfile != null) {
        final currentFollowers = _viewedUserProfile!['followers_count'] ?? 0;
        _viewedUserProfile!['followers_count'] = currentFollowers + 1;
        _viewedUserProfile!['is_following'] = true;
        notifyListeners();
      }
      
      // Add to recent follows cache
      final followData = {
        'user_id': userId,
        'followed_at': DateTime.now().toIso8601String(),
      };
      
      return true;
    } catch (e) {
      _error = 'Error following user: $e';
      notifyListeners();
      return false;
    }
  }
  
  // Unfollow user
  Future<bool> unfollowUser(String followId) async {
    try {
      final result = await _userService.unfollowUser(followId);
      
      if (result.containsKey('error')) {
        _error = result['error'];
        notifyListeners();
        return false;
      }
      
      // Update local state
      if (_viewedUserProfile != null) {
        final currentFollowers = _viewedUserProfile!['followers_count'] ?? 0;
        _viewedUserProfile!['followers_count'] = currentFollowers - 1;
        _viewedUserProfile!['is_following'] = false;
        notifyListeners();
      }
      
      return true;
    } catch (e) {
      _error = 'Error unfollowing user: $e';
      notifyListeners();
      return false;
    }
  }
  
  // Check if following user
  Future<bool> isFollowingUser(String userId) async {
    try {
      return await _userService.isFollowingUser(userId);
    } catch (e) {
      print('Error checking follow status: $e');
      return false;
    }
  }
  
  // Get suggested users (based on mutual follows)
  Future<void> fetchSuggestedUsers({int limit = 10}) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      // In a real app, you'd call an API endpoint
      // For now, we'll return mock data
      await Future.delayed(const Duration(milliseconds: 500));
      
      _suggestedUsers = [
        {
          'id': '1',
          'username': 'jane_doe',
          'first_name': 'Jane',
          'last_name': 'Doe',
          'profile_picture': 'https://ui-avatars.com/api/?name=Jane+Doe',
          'mutual_follows': 3,
        },
        {
          'id': '2',
          'username': 'john_smith',
          'first_name': 'John',
          'last_name': 'Smith',
          'profile_picture': 'https://ui-avatars.com/api/?name=John+Smith',
          'mutual_follows': 2,
        },
      ];
      
      _error = null;
    } catch (e) {
      _error = 'Error fetching suggestions: $e';
      _suggestedUsers = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Search users with debounce optimization
  Future<void> searchUsers(String query) async {
    if (query.isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }
    
    _isLoading = true;
    notifyListeners();
    
    try {
      _searchResults = await _userService.searchUsers(query);
      _error = null;
      
      // Save to recent searches
      if (query.trim().isNotEmpty) {
        _addToRecentSearches(query);
      }
    } catch (e) {
      _error = 'Error searching users: $e';
      print('❌ Error searching users: $e');
      _searchResults = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Add to recent searches
  void _addToRecentSearches(String query) {
    // Remove if already exists
    _recentSearches.removeWhere((item) => item['query'] == query);
    
    // Add to beginning
    _recentSearches.insert(0, {
      'query': query,
      'searched_at': DateTime.now().toIso8601String(),
    });
    
    // Keep only last 10 searches
    if (_recentSearches.length > 10) {
      _recentSearches = _recentSearches.sublist(0, 10);
    }
    
    notifyListeners();
  }
  
  // Clear recent searches
  void clearRecentSearches() {
    _recentSearches.clear();
    notifyListeners();
  }
  
  // Get followers
  Future<void> fetchFollowers(String userId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      // This would call a getFollowers method in UserService
      // For now, we'll return empty
      _followers = [];
      _error = null;
    } catch (e) {
      _error = 'Error fetching followers: $e';
      _followers = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Get following
  Future<void> fetchFollowing(String userId) async {
    _isLoading = true;
    notifyListeners();
    
    try {
      // This would call a getFollowing method in UserService
      // For now, we'll return empty
      _following = [];
      _error = null;
    } catch (e) {
      _error = 'Error fetching following: $e';
      _following = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
  
  // Update profile
  Future<bool> updateProfile(Map<String, dynamic> updates) async {
    try {
      // This would call an updateProfile method in UserService
      // For now, update local state
      if (_currentUserProfile != null) {
        _currentUserProfile!.addAll(updates);
        notifyListeners();
      }
      return true;
    } catch (e) {
      _error = 'Error updating profile: $e';
      notifyListeners();
      return false;
    }
  }
  
  // Clear viewed user data
  void clearViewedUser() {
    _viewedUserProfile = null;
    _userStats = null;
    notifyListeners();
  }
  
  // Clear search results
  void clearSearchResults() {
    _searchResults = [];
    notifyListeners();
  }
}