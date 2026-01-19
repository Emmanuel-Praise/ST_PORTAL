// lib/teacher/screens/course/resources/video_link_screen.dart
import 'package:catuc/teacher/serivices/resource_service.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';

import 'package:catuc/services/auth_service.dart';

class VideoLinkScreen extends StatefulWidget {
  final int courseId;
  final String courseCode;

  const VideoLinkScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
  });

  @override
  State<VideoLinkScreen> createState() => _VideoLinkScreenState();
}

class _VideoLinkScreenState extends State<VideoLinkScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _linkController = TextEditingController();
  final _descriptionController = TextEditingController();
  final ResourceService _resourceService = ResourceService();
  final AuthService _authService = AuthService();

  bool _isSubmitting = false;
  String _selectedPlatform = 'youtube';

  Future<void> _submitVideo() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Get teacher ID from auth service
      final teacherId = await _authService.getMatricForMessaging();

      if (teacherId == null || teacherId.isEmpty) {
        throw Exception('Teacher ID not found');
      }

      print('🔍 Using teacher ID: $teacherId');

      final videoData = {
        'title': _titleController.text.trim(),
        'description': _descriptionController.text.trim(),
        'platform': _selectedPlatform,
        'url': _linkController.text.trim(),
      };

      final response = await _resourceService.createVideoResource(
        widget.courseId,
        teacherId, // Pass as string "TE-1111"
        videoData,
      );

      if (response['success'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content:
                  Text('Video "${_titleController.text}" added successfully!'),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to add video: ${response['error']}'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      print('❌ Error adding video: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error adding video: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _linkController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Add Video - ${widget.courseCode}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Add Video Resource',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: Theme.of(context).textTheme.headlineSmall?.color,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                'Add YouTube, Vimeo, or other video links for students',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).textTheme.bodyMedium?.color,
                    ),
              ),
              const SizedBox(height: 30),

              // Preview Card
              Card(
                color: Theme.of(context).cardColor,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(
                        Icons.video_library_outlined,
                        size: 60,
                        color: Colors.red[400],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Video Resource',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.color,
                                ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Students will be able to watch this video directly in the app',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color:
                                  Theme.of(context).textTheme.bodySmall?.color,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Platform Selection
              Text(
                'Video Platform',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildPlatformChip('YouTube', 'youtube'),
                  _buildPlatformChip('Vimeo', 'vimeo'),
                  _buildPlatformChip('Direct Link', 'direct'),
                  _buildPlatformChip('Other', 'other'),
                ],
              ),
              const SizedBox(height: 20),

              // Title Field
              Text(
                'Video Title *',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _titleController,
                decoration: InputDecoration(
                  hintText: 'e.g., Introduction to Programming, Lecture 5',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter video title';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Video Link Field
              Text(
                'Video Link *',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _linkController,
                decoration: InputDecoration(
                  hintText: _getLinkHint(),
                  prefixIcon: const Icon(Icons.link),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter video link';
                  }
                  if (!value.startsWith('http')) {
                    return 'Please enter a valid URL starting with http/https';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 20),

              // Description Field
              Text(
                'Description (Optional)',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: 'Brief description of the video content...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                ),
              ),
              const SizedBox(height: 30),

              // Platform Info
              Card(
                color: Colors.blue[50],
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Supported platforms: YouTube, Vimeo, MP4 links, and other embeddable video platforms.',
                          style: TextStyle(color: Colors.blue, fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 30),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitVideo,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[400],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 3,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Add Video Resource',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPlatformChip(String label, String value) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedPlatform == value,
      onSelected: (selected) {
        setState(() {
          _selectedPlatform = value;
        });
      },
      selectedColor: Colors.red[400],
      labelStyle: TextStyle(
        color: _selectedPlatform == value ? Colors.white : null,
      ),
    );
  }

  String _getLinkHint() {
    switch (_selectedPlatform) {
      case 'youtube':
        return 'https://youtube.com/watch?v=... or https://youtu.be/...';
      case 'vimeo':
        return 'https://vimeo.com/...';
      case 'direct':
        return 'https://example.com/video.mp4';
      default:
        return 'Enter video URL';
    }
  }
}
