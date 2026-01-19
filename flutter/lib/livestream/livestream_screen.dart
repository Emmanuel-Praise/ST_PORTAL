// lib/livestream/screens/livestream_screen.dart
import 'package:flutter/material.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:async';
import 'livestream_service.dart';

class LivestreamScreen extends StatefulWidget {
  final bool isStreamer;
  final int? livestreamId;
  final Map<String, dynamic>? livestreamData;

  const LivestreamScreen({
    Key? key,
    required this.isStreamer,
    this.livestreamId,
    this.livestreamData,
  }) : super(key: key);

  @override
  State<LivestreamScreen> createState() => _LivestreamScreenState();
}

class _LivestreamScreenState extends State<LivestreamScreen>
    with TickerProviderStateMixin {
  RtcEngine? _engine;
  bool _isInitialized = false;
  bool _isMuted = false;
  bool _isCameraOff = false;
  int _viewerCount = 0;
  Timer? _commentFetchTimer;
  Timer? _statsTimer;
  
  final LivestreamService _livestreamService = LivestreamService();
  final TextEditingController _commentController = TextEditingController();
  final ScrollController _commentScrollController = ScrollController();

  List<Map<String, dynamic>> _comments = [];
  List<FloatingReaction> _floatingReactions = [];

  String? _channelName;
  String? _token;
  int? _uid;
  String? _appId;

  @override
  void initState() {
    super.initState();
    _initializeLivestream();
  }

  Future<void> _initializeLivestream() async {
    if (widget.isStreamer) {
      // Start new livestream
      final result = await _livestreamService.startLivestream(
        title: "Live Stream",
      );
      
      if (result != null) {
        _channelName = result['channel_name'];
        _token = result['agora_token'];
        _uid = result['uid'];
        _appId = result['agora_app_id'];
        _viewerCount = result['livestream']['viewer_count'] ?? 0;
        
        await _initializeAgora();
        _startTimers();
      } else {
        _showError('Failed to start livestream');
      }
    } else {
      // Join existing livestream
      if (widget.livestreamData != null) {
        _channelName = widget.livestreamData!['channel_name'];
        _token = widget.livestreamData!['agora_token'];
        _uid = widget.livestreamData!['uid'];
        _appId = widget.livestreamData!['agora_app_id'];
        _viewerCount = widget.livestreamData!['livestream']['viewer_count'] ?? 0;
        
        await _initializeAgora();
        _startTimers();
      }
    }
  }

  Future<void> _initializeAgora() async {
    // Request permissions
    await [Permission.camera, Permission.microphone].request();

    // Initialize Agora engine
    _engine = createAgoraRtcEngine();
    await _engine!.initialize(RtcEngineContext(
      appId: _appId!,
      channelProfile: ChannelProfileType.channelProfileLiveBroadcasting,
    ));

    _engine!.registerEventHandler(
      RtcEngineEventHandler(
        onJoinChannelSuccess: (RtcConnection connection, int elapsed) {
          print('✅ Joined channel: ${connection.channelId}');
          setState(() {
            _isInitialized = true;
          });
        },
        onUserJoined: (RtcConnection connection, int remoteUid, int elapsed) {
          print('👤 User joined: $remoteUid');
        },
        onUserOffline: (RtcConnection connection, int remoteUid,
            UserOfflineReasonType reason) {
          print('👋 User left: $remoteUid');
        },
        onError: (ErrorCodeType err, String msg) {
          print('❌ Agora Error: $err - $msg');
        },
      ),
    );

    if (widget.isStreamer) {
      // Enable video for streamer
      await _engine!.enableVideo();
      await _engine!.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
      await _engine!.startPreview();
    } else {
      // Enable video for viewer
      await _engine!.enableVideo();
      await _engine!.setClientRole(role: ClientRoleType.clientRoleAudience);
    }

    // Join channel
    await _engine!.joinChannel(
      token: _token!,
      channelId: _channelName!,
      uid: _uid!,
      options: const ChannelMediaOptions(),
    );
  }

  void _startTimers() {
    // Fetch comments every 2 seconds
    _commentFetchTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      _fetchComments();
    });

    // Update viewer count every 5 seconds
    if (widget.isStreamer) {
      _statsTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
        _updateStats();
      });
    }
  }

  Future<void> _fetchComments() async {
    final id = widget.isStreamer 
        ? widget.livestreamData?['livestream']?['id'] 
        : widget.livestreamId;
    
    if (id != null) {
      final comments = await _livestreamService.getComments(id);
      if (mounted) {
        setState(() {
          _comments = comments;
        });
      }
    }
  }

  Future<void> _updateStats() async {
    // Fetch updated livestream data
    await _livestreamService.fetchActiveLivestreams();
  }

  Future<void> _sendComment() async {
    final text = _commentController.text.trim();
    if (text.isEmpty) return;

    final id = widget.isStreamer 
        ? widget.livestreamData?['livestream']?['id'] 
        : widget.livestreamId;

    if (id != null) {
      final success = await _livestreamService.sendComment(id, text);
      if (success) {
        _commentController.clear();
        _fetchComments();
      }
    }
  }

  void _addReaction(String emoji) {
    setState(() {
      _floatingReactions.add(FloatingReaction(
        emoji: emoji,
        controller: AnimationController(
          duration: const Duration(seconds: 3),
          vsync: this,
        )..forward(),
      ));
    });

    // Remove after animation
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _floatingReactions.removeWhere((r) => r.emoji == emoji);
        });
      }
    });
  }

  Future<void> _endLivestream() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('End Livestream'),
        content: const Text('Are you sure you want to end this livestream?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('End'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _livestreamService.endLivestream();
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
    });
    _engine?.muteLocalAudioStream(_isMuted);
  }

  void _toggleCamera() {
    setState(() {
      _isCameraOff = !_isCameraOff;
    });
    _engine?.muteLocalVideoStream(_isCameraOff);
  }

  void _switchCamera() {
    _engine?.switchCamera();
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _commentFetchTimer?.cancel();
    _statsTimer?.cancel();
    _commentController.dispose();
    _commentScrollController.dispose();
    
    // Leave livestream
    final id = widget.isStreamer 
        ? widget.livestreamData?['livestream']?['id'] 
        : widget.livestreamId;
    if (id != null) {
      _livestreamService.leaveLivestream(id);
    }
    
    _engine?.leaveChannel();
    _engine?.release();
    
    for (var reaction in _floatingReactions) {
      reaction.controller.dispose();
    }
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // Video view
            _buildVideoView(),

            // Top bar with viewer count
            _buildTopBar(),

            // Comments section
            Positioned(
              left: 16,
              right: 80,
              bottom: 120,
              child: _buildComments(),
            ),

            // Floating reactions
            ..._floatingReactions.map((reaction) => _buildFloatingReaction(reaction)),

            // Bottom controls
            _buildBottomControls(),

            // Reaction buttons
            _buildReactionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildVideoView() {
    if (!_isInitialized) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.white),
      );
    }

    return widget.isStreamer
        ? AgoraVideoView(
            controller: VideoViewController(
              rtcEngine: _engine!,
              canvas: const VideoCanvas(uid: 0),
            ),
          )
        : AgoraVideoView(
            controller: VideoViewController.remote(
              rtcEngine: _engine!,
              canvas: VideoCanvas(uid: _uid!),
              connection: RtcConnection(channelId: _channelName!),
            ),
          );
  }

  Widget _buildTopBar() {
    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: Row(
        children: [
          // Close button
          IconButton(
            onPressed: () {
              if (widget.isStreamer) {
                _endLivestream();
              } else {
                Navigator.pop(context);
              }
            },
            icon: const Icon(Icons.close, color: Colors.white, size: 28),
          ),
          
          const Spacer(),
          
          // Viewer count
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.red,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.visibility, color: Colors.white, size: 16),
                const SizedBox(width: 4),
                Text(
                  '$_viewerCount',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComments() {
    return Container(
      height: 200,
      child: ListView.builder(
        controller: _commentScrollController,
        reverse: true,
        itemCount: _comments.length,
        itemBuilder: (context, index) {
          final comment = _comments[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(20),
            ),
            child: RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: '${comment['user_name']}: ',
                    style: const TextStyle(
                      color: Colors.yellow,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                  TextSpan(
                    text: comment['text'],
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFloatingReaction(FloatingReaction reaction) {
    return AnimatedBuilder(
      animation: reaction.controller,
      builder: (context, child) {
        final dx = 50.0 * (reaction.controller.value - 0.5);
        final dy = -300.0 * reaction.controller.value;
        
        return Positioned(
          right: 40 + dx,
          bottom: 200 + dy,
          child: Opacity(
            opacity: 1.0 - reaction.controller.value,
            child: Transform.scale(
              scale: 1.0 + (reaction.controller.value * 0.5),
              child: Text(
                reaction.emoji,
                style: const TextStyle(fontSize: 32),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBottomControls() {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 40,
      child: Row(
        children: [
          // Comment input
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(25),
              ),
              child: TextField(
                controller: _commentController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'Add a comment...',
                  hintStyle: TextStyle(color: Colors.white70),
                  border: InputBorder.none,
                ),
                onSubmitted: (_) => _sendComment(),
              ),
            ),
          ),
          
          const SizedBox(width: 8),
          
          // Send button
          IconButton(
            onPressed: _sendComment,
            icon: const Icon(Icons.send, color: Colors.white, size: 28),
          ),
          
          if (widget.isStreamer) ...[
            // Mute button
            IconButton(
              onPressed: _toggleMute,
              icon: Icon(
                _isMuted ? Icons.mic_off : Icons.mic,
                color: Colors.white,
                size: 28,
              ),
            ),
            
            // Camera toggle
            IconButton(
              onPressed: _toggleCamera,
              icon: Icon(
                _isCameraOff ? Icons.videocam_off : Icons.videocam,
                color: Colors.white,
                size: 28,
              ),
            ),
            
            // Switch camera
            IconButton(
              onPressed: _switchCamera,
              icon: const Icon(Icons.flip_camera_ios, color: Colors.white, size: 28),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReactionButtons() {
    final reactions = ['❤️', '😂', '😮', '👏', '🔥'];
    
    return Positioned(
      right: 16,
      bottom: 200,
      child: Column(
        children: reactions.map((emoji) {
          return GestureDetector(
            onTap: () => _addReaction(emoji),
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.3),
                shape: BoxShape.circle,
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 24)),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class FloatingReaction {
  final String emoji;
  final AnimationController controller;

  FloatingReaction({
    required this.emoji,
    required this.controller,
  });
}