import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:http/http.dart' as http;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:web_socket_channel/io.dart';

class SimpleLiveStreamScreen extends StatefulWidget {
  final String postId;
  final bool isHost;
  final Map<String, dynamic>? agoraData;
  final Map<String, dynamic>? streamInfo;

  const SimpleLiveStreamScreen({
    super.key,
    required this.postId,
    required this.isHost,
    this.agoraData,
    this.streamInfo,
  });

  @override
  State<SimpleLiveStreamScreen> createState() => _SimpleLiveStreamScreenState();
}

class _SimpleLiveStreamScreenState extends State<SimpleLiveStreamScreen> {
  // Agora
  late RtcEngine _agoraEngine;
  final _remoteUsers = <int>[];
  bool _isMuted = false;
  bool _isVideoDisabled = false;
  bool _isFrontCamera = true;
  int _viewerCount = 0;
  bool _isAgoraConnected = false;

  // WebSocket
  late WebSocketChannel _channel;
  final List<Map<String, dynamic>> _messages = [];
  final TextEditingController _messageController = TextEditingController();

  // State
  bool _isConnecting = true;
  bool _hasError = false;
  String _errorMessage = '';
  bool _isWebSocketConnected = false;
  String? _actualChannelName;

  // App ID
  static const String _appId = '208176212363447eab85b6805d016d7d';

  @override
  void initState() {
    super.initState();
    print(
        '🎬 Starting live stream: Host=${widget.isHost}, PostID=${widget.postId}');
    _initializeEverything();
  }

  Future<void> _initializeEverything() async {
    try {
      // 1. Get permissions
      await _getPermissions();

      // 2. Initialize Agora FIRST
      await _initializeAgora();

      // 3. Connect WebSocket for chat
      await _connectWebSocket();
    } catch (e) {
      print('❌ Initialization error: $e');
      setState(() {
        _hasError = true;
        _errorMessage = 'Initialization failed: $e';
        _isConnecting = false;
      });
    }
  }

  Future<void> _getPermissions() async {
    try {
      final cameraStatus = await Permission.camera.request();
      final micStatus = await Permission.microphone.request();

      if (!cameraStatus.isGranted || !micStatus.isGranted) {
        print('⚠️ Camera/Mic permissions not fully granted');
      }
    } catch (e) {
      print('❌ Permission error: $e');
    }
  }

  // FIXED: Get the ACTUAL channel name from server response
  String _getActualChannelName() {
    // For HOST: Use the dynamic channel from agoraData
    if (widget.isHost && widget.agoraData != null && widget.agoraData!['channel'] != null) {
      return widget.agoraData!['channel'];
    }
    
    // For VIEWER: Get channel from streamInfo (from /api/social/live/join/)
    if (!widget.isHost && widget.streamInfo != null) {
      // Try multiple possible keys where channel might be stored
      if (widget.streamInfo!['agora_channel'] != null) {
        return widget.streamInfo!['agora_channel'];
      }
      if (widget.streamInfo!['channel_name'] != null) {
        return widget.streamInfo!['channel_name'];
      }
      if (widget.streamInfo!['agora'] != null && widget.streamInfo!['agora']['channel'] != null) {
        return widget.streamInfo!['agora']['channel'];
      }
    }
    
    // Fallback: Use post ID (this is what's causing the issue)
    print('⚠️ WARNING: Using fallback channel name based on post ID');
    return 'live_${widget.postId}';
  }

  Future<void> _initializeAgora() async {
    try {
      print('🎬 Initializing Agora...');

      // Create engine
      _agoraEngine = createAgoraRtcEngine();

      // Initialize with App ID
      await _agoraEngine.initialize(
        RtcEngineContext(
          appId: _appId,
        ),
      );

      print('✅ Agora initialized');

      // Enable video
      await _agoraEngine.enableVideo();

      // Set video configuration
      await _agoraEngine.setVideoEncoderConfiguration(
        const VideoEncoderConfiguration(
          dimensions: VideoDimensions(width: 640, height: 360),
          frameRate: 15,
          bitrate: 400,
        ),
      );

      // Setup event handlers
      _setupAgoraEventHandlers();

      // Join channel with WORKING TOKEN
      await _joinChannel();

      setState(() {
        _isConnecting = false;
      });
    } catch (e) {
      print('❌ Agora init error: $e');
      setState(() {
        _hasError = true;
        _errorMessage = 'Video connection failed. Chat is working!';
        _isConnecting = false;
      });
    }
  }

  Future<void> _joinChannel() async {
    try {
      // FIXED: Get the ACTUAL channel name that matches the host
      _actualChannelName = _getActualChannelName();
      
      print('🔍 Channel name resolution:');
      print('   Is Host: ${widget.isHost}');
      print('   AgoraData: ${widget.agoraData}');
      print('   StreamInfo: ${widget.streamInfo}');
      print('   Actual Channel: $_actualChannelName');
      
      // Use UID: 0 for host, random for viewer
      final uid = widget.isHost ? 0 : Random().nextInt(100000) + 1000;

      print(
          '🎬 Joining channel: $_actualChannelName as ${widget.isHost ? 'HOST' : 'VIEWER'}');
      print('   UID: $uid');

      // Get token for the actual channel
      final token = await _getWorkingToken(_actualChannelName!, uid);
      print('🔑 Token obtained: ${token.substring(0, 30)}...');

      // Set client role
      await _agoraEngine.setClientRole(
        role: widget.isHost
            ? ClientRoleType.clientRoleBroadcaster
            : ClientRoleType.clientRoleAudience,
      );

      // Join channel
      await _agoraEngine.joinChannel(
        token: token,
        channelId: _actualChannelName!,
        uid: uid,
        options: ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
          clientRoleType: widget.isHost
              ? ClientRoleType.clientRoleBroadcaster
              : ClientRoleType.clientRoleAudience,
          publishCameraTrack: widget.isHost,
          publishMicrophoneTrack: widget.isHost,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );

      print('✅ Join request sent for channel: $_actualChannelName');
    } catch (e) {
      print('❌ Join channel error: $e');
      // Try to get channel from server if viewer can't join
      if (!widget.isHost) {
        await _tryGetChannelFromServer();
      }
    }
  }

  // FIXED: Viewer tries to get actual channel from server
  Future<void> _tryGetChannelFromServer() async {
    try {
      print('🔄 Viewer: Trying to get actual channel from server...');
      
      final prefs = await SharedPreferences.getInstance();
      final authToken = prefs.getString('auth_token');
      
      if (authToken == null) return;
      
      // Call the join endpoint to get actual channel info
      final response = await http.post(
        Uri.parse('http://192.168.1.196:8080/api/social/live/join/${widget.postId}/'),
        headers: {
          'Authorization': 'Token $authToken',
          'Content-Type': 'application/json',
        },
      );
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('📥 Server join response: $data');
        
        // Update streamInfo with new data
        if (data['success'] == true) {
          // Try to extract channel name
          String? newChannel;
          
          if (data['channel_name'] != null) {
            newChannel = data['channel_name'];
          } else if (data['agora_channel'] != null) {
            newChannel = data['agora_channel'];
          } else if (data['agora'] != null && data['agora']['channel'] != null) {
            newChannel = data['agora']['channel'];
          }
          
          if (newChannel != null && newChannel != _actualChannelName) {
            // print('🔄 Updating channel from $actualChannelName to $newChannel');
            _actualChannelName = newChannel;
            
            // Try joining again with correct channel
            await _rejoinWithCorrectChannel();
          }
        }
      }
    } catch (e) {
      print('❌ Error getting channel from server: $e');
    }
  }

  Future<void> _rejoinWithCorrectChannel() async {
    try {
      // Leave current channel
      await _agoraEngine.leaveChannel();
      await Future.delayed(Duration(milliseconds: 500));
      
      // Join with correct channel
      final uid = Random().nextInt(100000) + 1000;
      final token = await _getWorkingToken(_actualChannelName!, uid);
      
      await _agoraEngine.joinChannel(
        token: token,
        channelId: _actualChannelName!,
        uid: uid,
        options: const ChannelMediaOptions(
          channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
          clientRoleType: ClientRoleType.clientRoleAudience,
          publishCameraTrack: false,
          publishMicrophoneTrack: false,
          autoSubscribeAudio: true,
          autoSubscribeVideo: true,
        ),
      );
      
      print('✅ Rejoined with correct channel: $_actualChannelName');
    } catch (e) {
      print('❌ Failed to rejoin: $e');
    }
  }

  Future<String> _getWorkingToken(String channelName, int uid) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final authToken = prefs.getString('auth_token');

      if (authToken != null) {
        print('🔑 Requesting token from Django server...');

        final response = await http.post(
          Uri.parse('http://192.168.1.196:8080/api/social/agora/token/'),
          headers: {
            'Authorization': 'Token $authToken',
            'Content-Type': 'application/json',
          },
          body: json.encode({
            'channel_name': channelName,
            'uid': uid,
            'role': widget.isHost ? 'host' : 'audience',
          }),
        );

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['token'] != null) {
            final token = data['token'] as String;
            print('✅ Got valid token from server for channel: $channelName');
            return token;
          }
        }
      }
    } catch (e) {
      print('⚠️ Failed to get token from server: $e');
    }

    // FALLBACK: Use the actual test token that's working
    const testToken =
        '006208176212363447eab85b6805d016d7dIAD3J0S0MYZCvB3qgNtZ4F+uZhj1m2YVlqG4J3Lwq8L9YQby1wQwgQAAAAAIgA8A4AMAAAAAAIA';

    print('⚠️ Using fallback test token for channel: $channelName');
    return testToken;
  }

  void _setupAgoraEventHandlers() {
    _agoraEngine.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          print('🎉 Joined channel successfully!');
          print('   Channel: ${connection.channelId}');
          print('   Your UID: ${connection.localUid}');
          print('   Expected Channel: $_actualChannelName');
          
          setState(() {
            _isAgoraConnected = true;
          });
        },
        
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          print('👤 User joined: $remoteUid');
          print('   Channel: ${connection.channelId}');

          if (!_remoteUsers.contains(remoteUid)) {
            setState(() {
              _remoteUsers.add(remoteUid);
            });
          }
        },
        
        onUserOffline: (RtcConnection connection, int remoteUid,
            UserOfflineReasonType reason) {
          print('👤 User left: $remoteUid');
          print('   Reason: $reason');

          setState(() {
            _remoteUsers.remove(remoteUid);
          });
        },
        
        onRemoteVideoStateChanged: (RtcConnection connection,
            int remoteUid,
            RemoteVideoState state,
            RemoteVideoStateReason reason,
            int elapsed) {
          print('📹 Video state for $remoteUid: $state');
          print('   Reason: $reason');
          print('   Channel: ${connection.channelId}');
          
          if (state == RemoteVideoState.remoteVideoStateStarting ||
              state == RemoteVideoState.remoteVideoStateDecoding) {
            print('✅ Remote video is starting/decoding');
          }
        },
        
        onFirstRemoteVideoFrame: (RtcConnection connection,
            int remoteUid, int width, int height, int elapsed) {
          print('🎬 First remote video frame received!');
          print('   UID: $remoteUid');
          print('   Resolution: ${width}x$height');
          print('   Elapsed: ${elapsed}ms');
        },
        
        onError: (ErrorCodeType err, String msg) {
          print('❌ Agora error: $err - $msg');
          
          // If viewer can't see host, try to get correct channel
          if (!widget.isHost && err == ErrorCodeType.errJoinChannelRejected) {
            print('⚠️ Viewer join rejected. Trying to get correct channel...');
            _tryGetChannelFromServer();
          }
        },
        
        onConnectionStateChanged: (RtcConnection connection,
            ConnectionStateType state, ConnectionChangedReasonType reason) {
          print('🔌 Connection state changed: $state');
          print('   Reason: $reason');
          print('   Connected Channel: ${connection.channelId}');
          print('   Expected Channel: $_actualChannelName');
        },
      ),
    );
  }

  Future<void> _connectWebSocket() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token') ?? '';

      final wsUrl = 'ws://192.168.1.196:8080/ws/live/${widget.postId}/';
      print('🔗 Connecting WebSocket: $wsUrl');

      _channel = IOWebSocketChannel.connect(
        Uri.parse(wsUrl),
        headers: {
          'Authorization': 'Token $token',
        },
      );

      // Listen for messages
      _channel.stream.listen(
        (message) {
          _handleWebSocketMessage(message);
        },
        onError: (error) {
          print('❌ WebSocket error: $error');
        },
        onDone: () {
          print('🔌 WebSocket closed');
        },
      );

      setState(() {
        _isWebSocketConnected = true;
      });
    } catch (e) {
      print('❌ WebSocket error: $e');
    }
  }

  void _handleWebSocketMessage(String message) {
    try {
      final data = jsonDecode(message);
      final type = data['type'] as String?;

      switch (type) {
        case 'chat_message':
          final username = data['username'] ?? 'Unknown';
          final msg = data['message'] ?? '';
          _addMessage(username, msg);
          break;

        case 'viewer_update':
          final count = data['viewer_count'] ?? 0;
          setState(() {
            _viewerCount = count;
          });
          break;

        case 'heart':
          final username = data['username'] ?? 'Someone';
          _addMessage('System', '❤️ $username sent a heart!');
          break;
          
        case 'channel_update':
          // If server sends channel update
          final newChannel = data['channel_name'];
          if (newChannel != null && !widget.isHost) {
            print('🔄 Server sent channel update: $newChannel');
            if (newChannel != _actualChannelName) {
              _actualChannelName = newChannel;
              _rejoinWithCorrectChannel();
            }
          }
          break;
      }
    } catch (e) {
      print('❌ Error parsing message: $e');
    }
  }

  void _addMessage(String username, String message) {
    setState(() {
      _messages.insert(0, {
        'username': username,
        'message': message,
        'timestamp': DateTime.now(),
      });
    });
  }

  // Camera Controls
  Future<void> _toggleMute() async {
    try {
      setState(() => _isMuted = !_isMuted);
      await _agoraEngine.muteLocalAudioStream(_isMuted);
      print('🎤 Audio ${_isMuted ? 'muted' : 'unmuted'}');
    } catch (e) {
      print('❌ Error toggling mute: $e');
    }
  }

  Future<void> _toggleVideo() async {
    try {
      setState(() => _isVideoDisabled = !_isVideoDisabled);
      await _agoraEngine.muteLocalVideoStream(_isVideoDisabled);
      print('📹 Video ${_isVideoDisabled ? 'disabled' : 'enabled'}');
    } catch (e) {
      print('❌ Error toggling video: $e');
    }
  }

  Future<void> _switchCamera() async {
    try {
      setState(() => _isFrontCamera = !_isFrontCamera);
      await _agoraEngine.switchCamera();
      print('🔄 Switched to ${_isFrontCamera ? 'front' : 'rear'} camera');
    } catch (e) {
      print('❌ Error switching camera: $e');
    }
  }

  Future<void> _endStream() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Stream'),
        content: const Text('Are you sure you want to end the live stream?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              await _actuallyEndStream();
            },
            child:
                const Text('End Stream', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _actuallyEndStream() async {
    try {
      // Leave Agora channel
      await _agoraEngine.leaveChannel();

      // Notify via WebSocket
      _channel.sink.add(jsonEncode({
        'type': 'stream_ended',
        'message': 'Stream ended',
      }));
    
      // Navigate back
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (e) {
      print('❌ Error ending stream: $e');
    }
  }

  void _sendMessage() {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    try {
      _channel.sink.add(jsonEncode({
        'type': 'chat_message',
        'message': message,
        'timestamp': DateTime.now().toIso8601String(),
      }));

      _addMessage('You', message);
      _messageController.clear();
    } catch (e) {
      print('❌ Error sending message: $e');
    }
  }

  void _sendHeart() {
    try {
      _channel.sink.add(jsonEncode({
        'type': 'heart',
        'timestamp': DateTime.now().toIso8601String(),
      }));

      _addMessage('You', '❤️ sent a heart!');
    } catch (e) {
      print('❌ Error sending heart: $e');
    }
  }

  @override
  void dispose() {
    _channel.sink.close();
    _agoraEngine.leaveChannel();
    _agoraEngine.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Video View
          _buildVideoView(),

          // Top Bar
          Positioned(
            top: MediaQuery.of(context).padding.top,
            left: 0,
            right: 0,
            child: _buildTopBar(),
          ),

          // Host Controls
          if (widget.isHost && _isAgoraConnected)
            Positioned(
              bottom: 200,
              right: 20,
              child: _buildHostControls(),
            ),

          // Viewer Controls
          if (!widget.isHost && _isAgoraConnected)
            Positioned(
              bottom: 200,
              right: 20,
              child: _buildViewerControls(),
            ),

          // Chat Section
          _buildChatSection(),

          // Loading Overlay
          if (_isConnecting) _buildLoadingOverlay(),

          // Error Overlay
          if (_hasError) _buildErrorOverlay(),
          
          // Debug info
          if (_actualChannelName != null)
            Positioned(
              top: 80,
              left: 10,
              child: Container(
                padding: EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Channel: ${_actualChannelName!.substring(0, min(20, _actualChannelName!.length))}...',
                  style: TextStyle(color: Colors.white, fontSize: 10),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVideoView() {
    if (_isConnecting) {
      return _buildLoadingView();
    }

    if (!_isAgoraConnected) {
      return _buildConnectionView();
    }

    if (widget.isHost) {
      // Host sees their own camera
      return AgoraVideoView(
        controller: VideoViewController(
          rtcEngine: _agoraEngine,
          canvas: const VideoCanvas(uid: 0),
        ),
      );
    } else {
      // Viewer logic
      return _buildViewerVideoView();
    }
  }

  Widget _buildLoadingView() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              widget.isHost ? 'Starting stream...' : 'Joining stream...',
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 10),
            if (_actualChannelName != null)
              Text(
                'Channel: $_actualChannelName',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionView() {
    return Container(
      color: Colors.black,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.videocam_off, color: Colors.white54, size: 60),
            const SizedBox(height: 20),
            const Text('Connecting to video...',
                style: TextStyle(color: Colors.white)),
            const SizedBox(height: 10),
            if (_actualChannelName != null)
              Text('Channel: $_actualChannelName',
                  style: const TextStyle(color: Colors.white54)),
            const SizedBox(height: 20),
            if (!widget.isHost)
              ElevatedButton(
                onPressed: _tryGetChannelFromServer,
                child: const Text('Refresh Channel'),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewerVideoView() {
    if (_remoteUsers.isEmpty) {
      return Container(
        color: Colors.black,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.videocam_off, color: Colors.white54, size: 60),
              const SizedBox(height: 20),
              const Text('Waiting for host video...',
                  style: TextStyle(color: Colors.white)),
              const SizedBox(height: 10),
              Text('Channel: $_actualChannelName',
                  style: const TextStyle(color: Colors.white54)),
              Text('Users in channel: ${_remoteUsers.length}',
                  style: const TextStyle(color: Colors.white54)),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _tryGetChannelFromServer,
                child: const Text('Check Channel'),
              ),
            ],
          ),
        ),
      );
    }

    // Show the first remote user
    final remoteUid = _remoteUsers.first;
    return AgoraVideoView(
      controller: VideoViewController.remote(
        rtcEngine: _agoraEngine,
        canvas: VideoCanvas(uid: remoteUid),
        connection: RtcConnection(channelId: _actualChannelName ?? ''),
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.black.withOpacity(0.8), Colors.transparent],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.circle, color: Colors.white, size: 12),
                const SizedBox(width: 6),
                Text(
                  "LIVE • $_viewerCount viewers",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHostControls() {
    return Column(
      children: [
        _ControlButton(
          icon: _isMuted ? Icons.mic_off : Icons.mic,
          label: _isMuted ? 'Unmute' : 'Mute',
          color: _isMuted ? Colors.red : Colors.white,
          onPressed: _toggleMute,
        ),
        const SizedBox(height: 15),
        _ControlButton(
          icon: _isVideoDisabled ? Icons.videocam_off : Icons.videocam,
          label: _isVideoDisabled ? 'Enable' : 'Disable',
          color: _isVideoDisabled ? Colors.red : Colors.white,
          onPressed: _toggleVideo,
        ),
        const SizedBox(height: 15),
        _ControlButton(
          icon: Icons.flip_camera_android,
          label: 'Switch',
          color: Colors.white,
          onPressed: _switchCamera,
        ),
        const SizedBox(height: 15),
        _ControlButton(
          icon: Icons.stop,
          label: 'End',
          color: Colors.red,
          onPressed: _endStream,
        ),
      ],
    );
  }

  Widget _buildViewerControls() {
    return Column(
      children: [
        _ControlButton(
          icon: Icons.favorite,
          label: 'Heart',
          color: Colors.red,
          onPressed: _sendHeart,
        ),
        const SizedBox(height: 15),
        _ControlButton(
          icon: Icons.fullscreen,
          label: 'Full',
          color: Colors.white,
          onPressed: () {
            // Toggle full screen
          },
        ),
        const SizedBox(height: 15),
        _ControlButton(
          icon: Icons.refresh,
          label: 'Refresh',
          color: Colors.blue,
          onPressed: _tryGetChannelFromServer,
        ),
      ],
    );
  }

  Widget _buildChatSection() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        height: 200,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: ListView.builder(
                reverse: true,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[_messages.length - 1 - index];
                  return _buildMessageBubble(message);
                },
              ),
            ),
            Container(
              padding: const EdgeInsets.all(8),
              color: Colors.black.withOpacity(0.5),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white10,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: TextField(
                        controller: _messageController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          hintText: "Send a message...",
                          hintStyle: TextStyle(color: Colors.white54),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                        ),
                        onSubmitted: (_) => _sendMessage(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                      ),
                      child:
                          const Icon(Icons.send, color: Colors.white, size: 20),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sendHeart,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.8),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.favorite,
                          color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> message) {
    final isYou = message['username'] == 'You';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Align(
        alignment: isYou ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.7,
          ),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isYou
                ? Colors.blue.withOpacity(0.8)
                : Colors.grey[800]!.withOpacity(0.7),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isYou)
                Text(
                  message['username'],
                  style: const TextStyle(
                    color: Colors.blue,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              if (!isYou) const SizedBox(height: 2),
              Text(
                message['message'],
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.7),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 20),
            Text(
              widget.isHost
                  ? 'Starting live stream...'
                  : 'Joining live stream...',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            const SizedBox(height: 10),
            if (_isWebSocketConnected)
              const Text(
                'Chat connected ✓',
                style: TextStyle(color: Colors.green, fontSize: 12),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.8),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 60),
              const SizedBox(height: 16),
              const Text(
                'Stream Error',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: _initializeEverything,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                child: const Text('Try Again'),
              ),
              const SizedBox(height: 16),
              if (!widget.isHost)
                ElevatedButton(
                  onPressed: _tryGetChannelFromServer,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                  child: const Text('Get Correct Channel'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onPressed;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onPressed,
          child: Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.6),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white30, width: 1),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 10),
        ),
      ],
    );
  }
}