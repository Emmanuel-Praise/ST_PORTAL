// lib/livestream/widgets/live_feed_card.dart
import 'package:catuc/livestream/livestream_screen.dart';
import 'package:catuc/livestream/livestream_service.dart';
import 'package:flutter/material.dart';


class LiveFeedCard extends StatelessWidget {
  final Map<String, dynamic> livestream;
  final LivestreamService livestreamService;

  const LiveFeedCard({
    Key? key,
    required this.livestream,
    required this.livestreamService,
  }) : super(key: key);

  Future<void> _joinLivestream(BuildContext context) async {
    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    // Join livestream
    final result = await livestreamService.joinLivestream(livestream['id']);
    
    // Close loading
    if (context.mounted) {
      Navigator.pop(context);
    }

    if (result != null && context.mounted) {
      // Navigate to livestream screen
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => LivestreamScreen(
            isStreamer: false,
            livestreamId: livestream['id'],
            livestreamData: result,
          ),
        ),
      );
    } else {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to join livestream')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final streamer = livestream['streamer'];
    final viewerCount = livestream['viewer_count'] ?? 0;
    final title = livestream['title'] ?? 'Live Stream';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () => _joinLivestream(context),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.red.shade400,
                Colors.red.shade700,
              ],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Live indicator
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Text(
                          'LIVE',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // Viewer count
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.visibility,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '$viewerCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Streamer info
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: Colors.white,
                    child: Text(
                      '${streamer['first_name'][0]}${streamer['last_name'][0]}',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${streamer['first_name']} ${streamer['last_name']}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          title,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.9),
                            fontSize: 14,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              
              const SizedBox(height: 16),
              
              // Join button
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.play_arrow,
                      color: Colors.red.shade700,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Join Livestream',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Widget to show in your social media feed
class LivestreamFeedSection extends StatefulWidget {
  const LivestreamFeedSection({Key? key}) : super(key: key);

  @override
  State<LivestreamFeedSection> createState() => _LivestreamFeedSectionState();
}

class _LivestreamFeedSectionState extends State<LivestreamFeedSection> {
  final LivestreamService _livestreamService = LivestreamService();
  List<Map<String, dynamic>> _activeLivestreams = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchLivestreams();
  }

  Future<void> _fetchLivestreams() async {
    setState(() {
      _isLoading = true;
    });

    await _livestreamService.fetchActiveLivestreams();
    
    setState(() {
      _activeLivestreams = _livestreamService.activeLivestreams;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink();
    }

    if (_activeLivestreams.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'Live Now',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
        
        ..._activeLivestreams.map((livestream) {
          return LiveFeedCard(
            livestream: livestream,
            livestreamService: _livestreamService,
          );
        }).toList(),
        
        const SizedBox(height: 16),
      ],
    );
  }
}