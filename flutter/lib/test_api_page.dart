// lib/screens/persistent_viewer_screen.dart
import 'dart:async';
import 'dart:convert';
import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PersistentViewerScreen extends StatefulWidget {
   const PersistentViewerScreen({super.key});

  @override
  State<PersistentViewerScreen> createState() => _PersistentViewerScreenState();
}

class _PersistentViewerScreenState extends State<PersistentViewerScreen> {
  late RtcEngine _agoraEngine;
  String _log = '';
  bool _isConnected = false;
  bool _isJoining = false;
  
  // Get channel name from host or use default
  String _channelName = 'persistent_test_channel';
  final List<int> _remoteUsers = [];
  RemoteVideoState? _remoteVideoState;
  final bool _isVideoPlaying = false;
  
  Timer? _monitoringTimer;

  @override
  void initState() {
    super.initState();
    _logMessage('👀 PERSISTENT VIEWER SCREEN');
    _logMessage('📢 Looking for host in channel: $_channelName');
    _logMessage('📢 Host should be UID: 0');
    _logMessage('📢 Make sure host is running first!');
    
    _loadChannelInfo();
    _initializeAsViewer();
  }

  void _logMessage(String message) {
    print(message);
    setState(() {
      _log = '${DateTime.now().toString().split('.').first}: $message\n$_log';
    });
  }

  Future<void> _loadChannelInfo() async {
    final prefs = await SharedPreferences.getInstance();
    final savedChannel = prefs.getString('last_channel_name');
    if (savedChannel != null) {
      setState(() {
        _channelName = savedChannel;
      });
      _logMessage('📂 Loaded channel from storage: $_channelName');
    }
  }

  Future<void> _initializeAsViewer() async {
    try {
      _logMessage('🚀 Initializing as VIEWER...');
      
      _agoraEngine = createAgoraRtcEngine();
      
      await _agoraEngine.initialize(
        RtcEngineContext(
          appId: '208176212363447eab85b6805d016d7d',
          // areaCode: AreaCode.areaCodeGlob,
        ),
      );
      
      _logMessage('✅ Agora initialized');
      
      await _agoraEngine.enableVideo();
      _logMessage('✅ Video enabled');
      
      _setupEventHandlers();
      
      await _joinAsViewer();
      
      _startMonitoring();
      
    } catch (e) {
      _logMessage('❌ Viewer initialization failed: $e');
    }
  }

  void _setupEventHandlers() {
    _agoraEngine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          _logMessage('🎉 VIEWER JOINED CHANNEL!');
          _logMessage('   Channel: ${connection.channelId}');
          _logMessage('   Local UID: ${connection.localUid}');
          _logMessage('   Elapsed: ${elapsed}ms');
          
          setState(() {
            _isConnected = true;
            _isJoining = false;
          });
        },
        
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          _logMessage('👤 REMOTE USER JOINED: $remoteUid');
          
          if (!_remoteUsers.contains(remoteUid)) {
            setState(() {
              _remoteUsers.add(remoteUid);
            });
          }
          
          if (remoteUid == 0) {
            _logMessage('🎯 HOST DETECTED (UID: 0)!');
            _logMessage('   Waiting for video...');
          }
        },
        
        onRemoteVideoStateChanged: (RtcConnection connection, int remoteUid, 
            RemoteVideoState state, RemoteVideoStateReason reason, int elapsed) {
          
          _logMessage('📹 REMOTE VIDEO STATE');
          _logMessage('   User: $remoteUid');
          _logMessage('   State: $state');
          _logMessage('   Reason: $reason');
          
          setState(() {
            _remoteVideoState = state;
            
            // if (state == RemoteVideoState.remoteVideoStateRunning) {
            //   _isVideoPlaying = true;
            //   _logMessage('   ✅ VIDEO IS NOW PLAYING!');
            // }
          });
        },
        
        onFirstRemoteVideoFrame: (RtcConnection connection, int remoteUid, 
            int width, int height, int elapsed) {
          
          _logMessage('🎬 FIRST REMOTE VIDEO FRAME!');
          _logMessage('   From: $remoteUid (${remoteUid == 0 ? "HOST" : "other"})');
          _logMessage('   Size: ${width}x$height');
          _logMessage('   Time: ${elapsed}ms');
          
          if (remoteUid == 0) {
            _logMessage('   🎉 SUCCESS! Host video is streaming!');
          }
        },
        
        onFirstRemoteAudioFrame: (RtcConnection connection, int remoteUid, int elapsed) {
          _logMessage('🔊 First audio from: $remoteUid');
        },
      ),
    );
  }

  Future<void> _joinAsViewer() async {
    if (_isJoining) return;
    
    setState(() {
      _isJoining = true;
    });
    
    try {
      _logMessage('📡 Getting viewer token...');
      final token = await _getToken(false); // Get viewer token
      
      await _agoraEngine.setClientRole(
        role: ClientRoleType.clientRoleAudience,
      );
      _logMessage('✅ Client role: Audience');
      
      await _agoraEngine.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 640, height: 480),
          frameRate: 15,
          bitrate: 500,
        ),
      );
      _logMessage('✅ Video encoder configured');
      
      // Join as viewer
      _logMessage('📡 Joining as VIEWER...');
      await _agoraEngine.joinChannel(
        token: token,
        channelId: _channelName,
        uid: 123456, // Fixed UID for viewer
        options: const ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
          clientRoleType: ClientRoleType.clientRoleAudience,
          publishCameraTrack: false,
          publishMicrophoneTrack: false,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );
      
      _logMessage('✅ Viewer join request sent');
      
    } catch (e) {
      _logMessage('❌ Viewer join failed: $e');
      setState(() {
        _isJoining = false;
      });
    }
  }

  Future<String> _getToken(bool isHost) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final authToken = prefs.getString('auth_token');
      
      final response = await http.post(
        Uri.parse('${BaseUrl.baseUrl}/api/social/agora/token/'),
        headers: {
          'Authorization': 'Token $authToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'channel_name': _channelName,
          'uid': isHost ? 0 : 123456,
          'role': isHost ? 'host' : 'audience',
        }),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['token'] as String;
      }
      
      return '006208176212363447eab85b6805d016d7dIAD3J0S0MYZCvB3qgNtZ4F+uZhj1m2YVlqG4J3Lwq8L9YQby1wQwgQAAAAAIgA8A4AMAAAAAAIA';
      
    } catch (e) {
      _logMessage('⚠️ Token error: $e');
      return '006208176212363447eab85b6805d016d7dIAD3J0S0MYZCvB3qgNtZ4F+uZhj1m2YVlqG4J3Lwq8L9YQby1wQwgQAAAAAIgA8A4AMAAAAAAIA';
    }
  }

  void _startMonitoring() {
    _monitoringTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _logMessage('👀 Monitoring: Users=${_remoteUsers.length}, VideoPlaying=$_isVideoPlaying');
      
      // If no host after 30 seconds, suggest troubleshooting
      if (timer.tick == 10 && !_remoteUsers.contains(0)) {
        _logMessage('⚠️ No host detected after 30 seconds');
        _logMessage('   Make sure host is running in channel: $_channelName');
        _logMessage('   Host should be UID: 0');
      }
    });
  }

  Widget _buildVideoView() {
    if (!_isConnected) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text('Viewer connecting...', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    }
    
    if (_remoteUsers.isEmpty) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.person_off, color: Colors.white54, size: 60),
              const SizedBox(height: 20),
              const Text('Waiting for host...', style: TextStyle(color: Colors.white)),
              const SizedBox(height: 10),
              Text('Channel: $_channelName', style: const TextStyle(color: Colors.white54)),
              const SizedBox(height: 10),
              const Text('Expected host UID: 0', style: TextStyle(color: Colors.white54)),
            ],
          ),
        ),
      );
    }
    
    // Show host's video (UID 0) if available
    if (_remoteUsers.contains(0)) {
      return Stack(
        children: [
          // Host's video
          AgoraVideoView(
            controller: VideoViewController.remote(
              rtcEngine: _agoraEngine,
              canvas: const VideoCanvas(uid: 0),
              connection: RtcConnection(channelId: _channelName),
            ),
          ),
          
          // Debug overlay
          Positioned(
            bottom: 20,
            left: 20,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.8),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _isVideoPlaying ? '✅ VIDEO STREAMING' : '⏳ WAITING FOR VIDEO',
                    style: TextStyle(
                      color: _isVideoPlaying ? Colors.green : Colors.yellow,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Host UID: 0', style: const TextStyle(color: Colors.white)),
                  Text('Video State: $_remoteVideoState', style: const TextStyle(color: Colors.white)),
                  Text('Channel: $_channelName', style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
          ),
        ],
      );
    }
    
    // Show first available user
    final uidToShow = _remoteUsers.first;
    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: _agoraEngine,
        canvas: VideoCanvas(uid: uidToShow),
        connection: RtcConnection(channelId: _channelName),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Persistent Viewer Test'),
        backgroundColor: Colors.blue[900],
      ),
      body: Column(
        children: [
          // Video Preview
          Container(
            height: 300,
            color: Colors.black,
            child: _buildVideoView(),
          ),
          
          // Status
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.grey[900],
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Viewer Status:',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildStatusIndicator('Connected', _isConnected),
                    const SizedBox(width: 20),
                    _buildStatusIndicator('Video Playing', _isVideoPlaying),
                    const SizedBox(width: 20),
                    Column(
                      children: [
                        const Text('Remote Users:', style: TextStyle(color: Colors.white)),
                        Text('${_remoteUsers.length}', style: const TextStyle(color: Colors.white, fontSize: 20)),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Channel: $_channelName',
                  style: const TextStyle(color: Colors.white, fontFamily: 'Monospace'),
                ),
                Text(
                  'Host Detected: ${_remoteUsers.contains(0) ? "✅ Yes (UID: 0)" : "❌ No"}',
                  style: TextStyle(
                    color: _remoteUsers.contains(0) ? Colors.green : Colors.red,
                    fontFamily: 'Monospace',
                  ),
                ),
              ],
            ),
          ),
          
          // Log
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(8),
              color: Colors.black,
              child: SingleChildScrollView(
                reverse: true,
                child: Text(
                  _log,
                  style: const TextStyle(color: Colors.white, fontSize: 11),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusIndicator(String label, bool isActive) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: isActive ? Colors.green : Colors.red,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            color: isActive ? Colors.green : Colors.red,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _monitoringTimer?.cancel();
    if (_isConnected) {
      _agoraEngine.leaveChannel();
    }
    _agoraEngine.release();
    super.dispose();
  }
}