// lib/screens/persistent_host_screen.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class PersistentHostScreen extends StatefulWidget {
  const PersistentHostScreen({super.key});

  @override
  State<PersistentHostScreen> createState() => _PersistentHostScreenState();
}

class _PersistentHostScreenState extends State<PersistentHostScreen> {
  late RtcEngine _agoraEngine;
  String _log = '';
  bool _isConnected = false;
  final bool _isPublishing = false;
  
  // PERSISTENT CHANNEL NAME - Both host and viewer will use this
  final String _channelName = 'persistent_test_channel';
  
  // Timer to keep host alive
  Timer? _keepAliveTimer;
  int _hostDuration = 0;

  @override
  void initState() {
    super.initState();
    _logMessage('🎬 PERSISTENT HOST SCREEN');
    _logMessage('📢 Channel: $_channelName');
    _logMessage('📢 UID: 0 (Host always uses 0)');
    _logMessage('📢 IMPORTANT: This channel will stay active');
    _logMessage('📢 Run viewer AFTER this host is connected');
    
    _initializeAsHost();
  }

  void _logMessage(String message) {
    print(message);
    setState(() {
      _log = '${DateTime.now().toString().split('.').first}: $message\n$_log';
    });
  }

  Future<void> _initializeAsHost() async {
    try {
      _logMessage('🚀 Initializing as HOST...');
      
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
      
      await _joinAsHost();
      
      _startKeepAliveTimer();
      
    } catch (e) {
      _logMessage('❌ Host initialization failed: $e');
    }
  }

  void _setupEventHandlers() {
    _agoraEngine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          _logMessage('🎉 HOST JOINED CHANNEL SUCCESSFULLY!');
          _logMessage('   Channel: ${connection.channelId}');
          _logMessage('   UID: ${connection.localUid}');
          _logMessage('   Elapsed: ${elapsed}ms');
          
          setState(() {
            _isConnected = true;
          });
          
          // Save channel info for viewer
          _saveChannelInfo();
        },
        
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          _logMessage('👤 VIEWER JOINED: $remoteUid');
          _logMessage('   Elapsed: $elapsed ms');
        },
        
        onUserOffline: (RtcConnection connection, int remoteUid, UserOfflineReasonType reason) {
          _logMessage('👤 VIEWER LEFT: $remoteUid (Reason: $reason)');
        },
        
        // onLocalVideoStateChanged: (VideoSourceType source, LocalVideoStreamState state, LocalVideoStreamError error) {
        //   _logMessage('📹 Local video state: $state');
          
        // if (state == LocalVideoStreamState.localVideoStreamStateCapturing) {
        //     setState(() {
        //       _isPublishing = true;
        //     });
        //     _logMessage('✅ HOST IS NOW PUBLISHING VIDEO!');
        //     _logMessage('📢 Viewers can now join and see video');
        //   }
        // },
        
        onFirstLocalVideoFrame: (VideoSourceType source, int width, int height, int elapsed) {
          _logMessage('🎬 First local video frame: ${width}x$height');
        },
      ),
    );
  }

  Future<void> _joinAsHost() async {
    try {
      _logMessage('📡 Getting host token...');
      final token = await _getToken(true); // Get host token
      
      await _agoraEngine.setClientRole(
        role: ClientRoleType.clientRoleBroadcaster,
      );
      _logMessage('✅ Client role: Broadcaster');
      
      await _agoraEngine.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 640, height: 480),
          frameRate: 15,
          bitrate: 500,
        ),
      );
      _logMessage('✅ Video encoder configured');
      
      // Start local preview
      await _agoraEngine.startPreview();
      _logMessage('✅ Local preview started');
      
      // Join as host (UID 0)
      _logMessage('📡 Joining channel as HOST...');
      await _agoraEngine.joinChannel(
        token: token,
        channelId: _channelName,
        uid: 0, // Host always uses 0
        options: const ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
          clientRoleType: ClientRoleType.clientRoleBroadcaster,
          publishCameraTrack: true,
          publishMicrophoneTrack: true,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );
      
      _logMessage('✅ Host join request sent');
      
    } catch (e) {
      _logMessage('❌ Host join failed: $e');
    }
  }

  Future<String> _getToken(bool isHost) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final authToken = prefs.getString('auth_token');
      
      final response = await http.post(
        Uri.parse('http://192.168.1.196:8080/api/social/agora/token/'),
        headers: {
          'Authorization': 'Token $authToken',
          'Content-Type': 'application/json',
        },
        body: json.encode({
          'channel_name': _channelName,
          'uid': isHost ? 0 : 123456, // Viewer will use 123456
          'role': isHost ? 'host' : 'audience',
        }),
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _logMessage('✅ Token received from server');
        return data['token'] as String;
      }
      
      // Fallback token
      _logMessage('⚠️ Using fallback token');
      return '006208176212363447eab85b6805d016d7dIAD3J0S0MYZCvB3qgNtZ4F+uZhj1m2YVlqG4J3Lwq8L9YQby1wQwgQAAAAAIgA8A4AMAAAAAAIA';
      
    } catch (e) {
      _logMessage('⚠️ Token error: $e');
      return '006208176212363447eab85b6805d016d7dIAD3J0S0MYZCvB3qgNtZ4F+uZhj1m2YVlqG4J3Lwq8L9YQby1wQwgQAAAAAIgA8A4AMAAAAAAIA';
    }
  }

  Future<void> _saveChannelInfo() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_channel_name', _channelName);
    _logMessage('💾 Saved channel name for viewer: $_channelName');
  }

  void _startKeepAliveTimer() {
    _keepAliveTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _hostDuration = timer.tick;
      });
      
      if (timer.tick % 10 == 0) {
        _logMessage('⏰ Host active for $_hostDuration seconds');
        _logMessage('📢 Viewers can join channel: $_channelName');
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
              Text('Starting host stream...', style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    }
    
    return Stack(
      children: [
        // Host's own camera
        AgoraVideoView(
          controller: VideoViewController(
            rtcEngine: _agoraEngine,
            canvas: const VideoCanvas(uid: 0),
          ),
        ),
        
        // Status overlay
        Positioned(
          top: 20,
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
                  '🎬 HOST STREAMING',
                  style: TextStyle(
                    color: _isPublishing ? Colors.green : Colors.yellow,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Channel: $_channelName',
                  style: const TextStyle(color: Colors.white),
                ),
                Text(
                  'UID: 0',
                  style: const TextStyle(color: Colors.white),
                ),
                Text(
                  'Duration: ${_hostDuration}s',
                  style: const TextStyle(color: Colors.white),
                ),
                Text(
                  _isPublishing ? '✅ Publishing video' : '⏳ Starting video...',
                  style: TextStyle(
                    color: _isPublishing ? Colors.green : Colors.yellow,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '📢 Viewers can join this channel',
                  style: TextStyle(color: Colors.blue, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Persistent Host Stream'),
        backgroundColor: Colors.green[900],
        actions: [
          IconButton(
            onPressed: () {
              _logMessage('📢 Channel: $_channelName');
              _logMessage('📢 UID: 0');
              _logMessage('📢 Status: ${_isPublishing ? "Publishing" : "Starting"}');
            },
            icon: const Icon(Icons.info),
          ),
        ],
      ),
      body: Column(
        children: [
          // Video Preview
          Container(
            height: 300,
            color: Colors.black,
            child: _buildVideoView(),
          ),
          
          // Instructions
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.blue[50],
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '📋 INSTRUCTIONS:',
                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue),
                ),
                SizedBox(height: 8),
                Text('1. Keep this screen running (host)'),
                Text('2. Go back to main.dart'),
                Text('3. Change home screen to ViewerDebugScreen'),
                Text('4. Hot restart the app'),
                Text('5. Viewer should see this host\'s video'),
              ],
            ),
          ),
          
          // Status
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Host Status:',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _buildStatusIndicator('Connected', _isConnected),
                    const SizedBox(width: 20),
                    _buildStatusIndicator('Publishing', _isPublishing),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  'Channel: $_channelName',
                  style: const TextStyle(fontFamily: 'Monospace'),
                ),
                Text(
                  'Host UID: 0',
                  style: const TextStyle(fontFamily: 'Monospace'),
                ),
                Text(
                  'Active for: $_hostDuration seconds',
                  style: const TextStyle(fontFamily: 'Monospace'),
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
    _keepAliveTimer?.cancel();
    if (_isConnected) {
      _agoraEngine.leaveChannel();
    }
    _agoraEngine.release();
    super.dispose();
  }
}