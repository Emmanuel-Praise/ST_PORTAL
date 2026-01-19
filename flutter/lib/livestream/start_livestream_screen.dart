// lib/livestream/screens/start_livestream_screen.dart
import 'package:catuc/livestream/livestream_service.dart';
import 'package:flutter/material.dart';
import 'livestream_screen.dart';

class StartLivestreamScreen extends StatefulWidget {
  const StartLivestreamScreen({Key? key}) : super(key: key);

  @override
  State<StartLivestreamScreen> createState() => _StartLivestreamScreenState();
}

class _StartLivestreamScreenState extends State<StartLivestreamScreen> {
  final TextEditingController _titleController = TextEditingController();
  final LivestreamService _livestreamService = LivestreamService();
  bool _isStarting = false;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _startLivestream() async {
    if (_isStarting) return;

    setState(() {
      _isStarting = true;
    });

    final title = _titleController.text.trim().isEmpty
        ? 'Live Stream'
        : _titleController.text.trim();

    final result = await _livestreamService.startLivestream(title: title);

    setState(() {
      _isStarting = false;
    });

    if (result != null && mounted) {
      // Navigate to livestream screen
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => LivestreamScreen(
            isStreamer: true,
            livestreamData: result,
          ),
        ),
      );
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_livestreamService.error ?? 'Failed to start livestream'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Start Livestream',
          style: TextStyle(color: Colors.white),
        ),
      ),
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black,
                  Colors.red.shade900.withOpacity(0.3),
                  Colors.black,
                ],
              ),
            ),
          ),

          // Content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 40),

                  // Icon
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.red.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.videocam,
                        size: 80,
                        color: Colors.red,
                      ),
                    ),
                  ),

                  const SizedBox(height: 40),

                  // Title input
                  const Text(
                    'Stream Title',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _titleController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'What are you streaming?',
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                    ),
                    maxLength: 100,
                  ),

                  const SizedBox(height: 24),

                  // Info cards
                  _buildInfoCard(
                    icon: Icons.visibility,
                    title: 'Go Live',
                    description: 'Start streaming video to your followers',
                  ),
                  const SizedBox(height: 12),
                  _buildInfoCard(
                    icon: Icons.chat_bubble_outline,
                    title: 'Interact',
                    description: 'Chat with viewers in real-time',
                  ),
                  const SizedBox(height: 12),
                  _buildInfoCard(
                    icon: Icons.favorite_border,
                    title: 'Reactions',
                    description: 'See likes and emojis from your audience',
                  ),

                  const Spacer(),

                  // Start button
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _isStarting ? null : _startLivestream,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        disabledBackgroundColor: Colors.red.withOpacity(0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(28),
                        ),
                        elevation: 0,
                      ),
                      child: _isStarting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.play_arrow, size: 28),
                                SizedBox(width: 8),
                                Text(
                                  'Start Livestream',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Warning text
                  Center(
                    child: Text(
                      'Make sure you have a stable internet connection',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.6),
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withOpacity(0.1),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              color: Colors.red,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}