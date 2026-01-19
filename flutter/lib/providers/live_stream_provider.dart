// lib/providers/live_stream_provider.dart - ENHANCED
import 'package:catuc/student/screens/social/live_strem_screen.dart';
import 'package:flutter/material.dart';
import '../services/live_stream_service.dart';

class LiveStreamProvider with ChangeNotifier {
  final LiveStreamService _liveService = LiveStreamService();

  List<dynamic> _activeLiveStreams = [];
  bool _isStreaming = false;
  String? _currentStreamId;
  Map<String, dynamic>? _currentStreamInfo;
  Map<String, dynamic>? _streamSettings;

  List<dynamic> get activeLiveStreams => _activeLiveStreams;
  bool get isStreaming => _isStreaming;
  String? get currentStreamId => _currentStreamId;
  Map<String, dynamic>? get currentStreamInfo => _currentStreamInfo;

  // Default stream settings
  Map<String, dynamic> get defaultSettings => {
        'video_quality': '720p',
        'frame_rate': 15,
        'enable_beauty': true,
        'low_latency': true,
        'enable_flash': false,
        'camera_position': 'front',
      };

// In your LiveStreamProvider
  Future<Map<String, dynamic>?> startSimpleLiveStream(
    BuildContext context, {
    String title = '',
  }) async {
    try {
      print('🎬 Starting simple live stream: $title');

      final result = await _liveService.startLiveStream(title: title);

      if (result.containsKey('success') && result['success'] == true) {
        _isStreaming = true;
        _currentStreamId = result['post']['id'].toString();
        _currentStreamInfo = result;
        notifyListeners();

        // Navigate to simple live stream screen
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => SimpleLiveStreamScreen(
              postId: _currentStreamId!,
              isHost: true,
              agoraData: result['agora'] ?? {},
              streamInfo: result,
            ),
          ),
        );

        return result;
      }
      return null;
    } catch (e) {
      print('❌ Error starting live stream: $e');
      return null;
    }
  }

  // SIMPLE JOIN LIVE STREAM METHOD
  Future<void> joinSimpleLiveStream(
    BuildContext context,
    String postId,
    Map<String, dynamic>? streamData,
  ) async {
    try {
      print('🎬 Joining live stream: $postId');

      final result = await _liveService.joinLiveStream(postId);

      if (result.containsKey('success') && result['success'] == true) {
        // Navigate to live stream screen
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => SimpleLiveStreamScreen(
              postId: postId,
              isHost: false,
              agoraData: result['agora'] ?? {},
              streamInfo: result,
            ),
          ),
        );
      } else {
        print('❌ Failed to join live stream');
      }
    } catch (e) {
      print('❌ Error joining live stream: $e');
    }
  }

  // Fetch active live streams
  Future<void> fetchActiveLiveStreams() async {
    try {
      _activeLiveStreams = await _liveService.getActiveLiveStreams();
      notifyListeners();
    } catch (e) {
      print('Error fetching live streams: $e');
    }
  }

  // Start live stream with settings
  Future<Map<String, dynamic>?> startLiveStream(
      {String title = '', Map<String, dynamic>? settings}) async {
    try {
      final result = await _liveService.startLiveStream(title: title);

      if (result.containsKey('success') && result['success'] == true) {
        _isStreaming = true;
        _currentStreamId = result['post']['id'].toString();
        _currentStreamInfo = result;
        _streamSettings = settings ?? defaultSettings;
        notifyListeners();
        return result;
      }
      return null;
    } catch (e) {
      print('Error starting live stream: $e');
      return null;
    }
  }

  // Join live stream
  Future<Map<String, dynamic>?> joinLiveStream(String postId) async {
    try {
      final result = await _liveService.joinLiveStream(postId);

      if (result.containsKey('success') && result['success'] == true) {
        return result;
      }
      return null;
    } catch (e) {
      print('Error joining live stream: $e');
      return null;
    }
  }

  // End live stream
  Future<bool> endLiveStream(String postId) async {
    try {
      final result = await _liveService.endLiveStream(postId);

      if (result.containsKey('success') && result['success'] == true) {
        _isStreaming = false;
        _currentStreamId = null;
        _currentStreamInfo = null;
        _streamSettings = null;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      print('Error ending live stream: $e');
      return false;
    }
  }

  // Update stream settings
  void updateStreamSettings(Map<String, dynamic> newSettings) {
    _streamSettings = {..._streamSettings ?? defaultSettings, ...newSettings};
    notifyListeners();
  }

  // Get stream setting
  dynamic getStreamSetting(String key) {
    return _streamSettings?[key] ?? defaultSettings[key];
  }

  // Clear all data
  void clear() {
    _activeLiveStreams.clear();
    _isStreaming = false;
    _currentStreamId = null;
    _currentStreamInfo = null;
    _streamSettings = null;
    notifyListeners();
  }
}
