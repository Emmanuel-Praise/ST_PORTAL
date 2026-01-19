// create_post_screen.dart - FIXED VERSION
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../../theme/app_colors.dart';
import '/providers/post_provider.dart';
import '/providers/live_stream_provider.dart';
import 'create_text_post_screen.dart'; // Import the new simple screen

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final TextEditingController _captionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  File? _selectedImage;
  File? _selectedVideo;
  List<File> _selectedImages = [];
  String _postType = 'text';
  bool _isUploading = false;
  bool _isStartingLive = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 85,
      );
      
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _selectedImages = [File(image.path)];
          _selectedVideo = null;
          _postType = 'image';
        });
      }
    } catch (e) {
      print('Error picking image: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _pickMultipleImages() async {
    try {
      final List<XFile> images = await _picker.pickMultiImage(
        maxWidth: 1080,
        maxHeight: 1080,
        imageQuality: 85,
      );
      
      if (images != null && images.isNotEmpty) {
        setState(() {
          _selectedImages = images.map((xfile) => File(xfile.path)).toList();
          _selectedImage = _selectedImages.first;
          _selectedVideo = null;
          _postType = 'image';
        });
      }
    } catch (e) {
      print('Error picking multiple images: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _pickVideo() async {
    try {
      final XFile? video = await _picker.pickVideo(
        source: ImageSource.gallery,
        maxDuration: const Duration(minutes: 5),
      );
      
      if (video != null) {
        setState(() {
          _selectedVideo = File(video.path);
          _selectedImage = null;
          _selectedImages.clear();
          _postType = 'video';
        });
      }
    } catch (e) {
      print('Error picking video: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // SIMPLE LIVE STREAM METHOD
  Future<void> _startSimpleLiveStream() async {
    final content = _captionController.text.trim();
    
    if (content.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add a title for your live stream'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isStartingLive = true);

    try {
      final liveProvider = Provider.of<LiveStreamProvider>(context, listen: false);
      
      // Use the simple method from LiveStreamProvider
      final result = await liveProvider.startSimpleLiveStream(
        context,
        title: content,
      );
      
      if (result != null) {
        // Navigation happens inside startSimpleLiveStream method
        print('✅ Live stream started successfully');
      } else {
        throw Exception('Failed to start live stream');
      }
    } catch (e) {
      print('❌ Error starting live stream: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error starting live stream: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isStartingLive = false);
      }
    }
  }

  Future<void> _createTextPost() async {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateTextPostScreen(),
      ),
    );
  }
  
  Future<void> _createImagePost() async {
    final content = _captionController.text.trim();
    
    if (_selectedImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select at least one image'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    setState(() => _isUploading = true);
    
    try {
      final postProvider = Provider.of<PostProvider>(context, listen: false);
      bool success;
      
      if (_selectedImages.length == 1) {
        success = await postProvider.createImagePost(
          content: content,
          imageFile: _selectedImages.first,
          visibility: 'public',
        );
      } else {
        success = await postProvider.createMultipleImagePost(
          content: content,
          imageFiles: _selectedImages,
          visibility: 'public',
        );
      }
      
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Post created successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception(postProvider.error ?? 'Failed to create post');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }
  
  Future<void> _createVideoPost() async {
    final content = _captionController.text.trim();
    
    if (_selectedVideo == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a video'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    setState(() => _isUploading = true);
    
    try {
      final postProvider = Provider.of<PostProvider>(context, listen: false);
      
      final success = await postProvider.createVideoPost(
        content: content,
        videoFile: _selectedVideo!,
        visibility: 'public',
      );
      
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Video post created successfully'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception(postProvider.error ?? 'Failed to create video post');
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }
  
  Future<void> _createPost() async {
    if (_postType == 'live') {
      await _startSimpleLiveStream(); // Changed to simple method
    } else if (_postType == 'text') {
      await _createTextPost();
    } else if (_postType == 'image') {
      await _createImagePost();
    } else if (_postType == 'video') {
      await _createVideoPost();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a post type'),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  void _clearMedia() {
    setState(() {
      _selectedImage = null;
      _selectedVideo = null;
      _selectedImages.clear();
      _postType = 'text';
    });
  }

  Widget _buildMediaPreview() {
    if (_selectedImages.length > 1) {
      return Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: Colors.grey[100],
        ),
        child: GridView.builder(
          padding: const EdgeInsets.all(8),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
          ),
          itemCount: _selectedImages.length,
          itemBuilder: (context, index) {
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                image: DecorationImage(
                  image: FileImage(_selectedImages[index]),
                  fit: BoxFit.cover,
                ),
              ),
            );
          },
        ),
      );
    } else if (_selectedImage != null) {
      return Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          image: DecorationImage(
            image: FileImage(_selectedImage!),
            fit: BoxFit.cover,
          ),
        ),
      );
    } else if (_selectedVideo != null) {
      return Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.videocam, size: 50, color: Colors.white.withOpacity(0.7)),
              const SizedBox(height: 8),
              Text(
                'Video selected',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    } else if (_postType == 'live') {
      return Container(
        height: 200,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.red.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red, width: 2),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.live_tv, size: 60, color: Colors.red),
              const SizedBox(height: 12),
              Text(
                'Ready to Go Live!',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Title: ${_captionController.text.isNotEmpty ? _captionController.text : "Add a title above"}',
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 14,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info, color: Colors.white, size: 16),
                    const SizedBox(width: 8),
                    Text(
                      'Simple Live Stream',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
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
    
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_photo_alternate_outlined, size: 40, color: Colors.grey[400]),
            const SizedBox(height: 8),
            Text(
              'Add media or write text',
              style: TextStyle(color: Colors.grey[500]),
            ),
          ],
        ),
      ),
    );
  }

  bool get _canPost {
    if (_postType == 'live') {
      return _captionController.text.trim().isNotEmpty;
    } else if (_postType == 'text') {
      return true; // Can always open text post screen
    } else if (_postType == 'image') {
      return _selectedImages.isNotEmpty || _selectedImage != null;
    } else if (_postType == 'video') {
      return _selectedVideo != null;
    }
    return false;
  }

  String get _postButtonText {
    if (_postType == 'live') return 'GO LIVE';
    if (_isUploading) return 'POSTING...';
    if (_isStartingLive) return 'STARTING...';
    return 'NEXT';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          _postType == 'live' ? 'Start Simple Live Stream' : 'Create Post',
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.w600,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: TextButton(
              onPressed: (_isUploading || _isStartingLive || !_canPost) 
                  ? null 
                  : _createPost,
              style: TextButton.styleFrom(
                foregroundColor: _postType == 'live' ? Colors.red : AppColors.primaryBlue,
              ),
              child: _isUploading || _isStartingLive
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(
                      _postButtonText,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: _postType == 'live' ? Colors.red : AppColors.primaryBlue,
                      ),
                    ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // CAPTION/TITLE TEXT FIELD
            TextField(
              controller: _captionController,
              maxLines: _postType == 'live' ? 2 : 4,
              maxLength: _postType == 'live' ? 100 : 500,
              decoration: InputDecoration(
                hintText: _postType == 'live' 
                    ? "What's your live stream about? (e.g., 'Study Session', 'Q&A')"
                    : "What's on your mind? Write a description...",
                hintStyle: TextStyle(color: Colors.grey[500], fontSize: 16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey[300]!),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(
                    color: _postType == 'live' ? Colors.red : AppColors.primaryBlue,
                  ),
                ),
                contentPadding: const EdgeInsets.all(16),
              ),
              style: const TextStyle(fontSize: 16),
              onChanged: (value) => setState(() {}),
            ),
            
            const SizedBox(height: 20),

            // Media Preview Section
            Text(
              _postType == 'live' ? 'Live Stream Preview' : 'Media Preview',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 12),
            
            GestureDetector(
              onTap: () {
                if (_postType == 'text') {
                  FocusScope.of(context).requestFocus(FocusNode());
                }
              },
              child: _buildMediaPreview(),
            ),
            
            const SizedBox(height: 20),

            // Add to your post section
            const Text(
              'Select Post Type',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 16),

            // Media options - INCLUDING LIVE STREAM
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                // Text Post Option
                _buildMediaOption(
                  icon: Icons.text_fields,
                  label: 'Text',
                  color: AppColors.primaryBlue,
                  onTap: _createTextPost,
                  isSelected: _postType == 'text' && _selectedImages.isEmpty && _selectedVideo == null,
                ),
                
                // Single Image Option
                _buildMediaOption(
                  icon: Icons.photo_library_outlined,
                  label: 'Photo',
                  color: Colors.green,
                  onTap: _pickImage,
                  isSelected: _selectedImage != null && _selectedImages.length == 1,
                ),
                
                // Multiple Images Option
                _buildMediaOption(
                  icon: Icons.collections,
                  label: 'Album',
                  color: Colors.purple,
                  onTap: _pickMultipleImages,
                  isSelected: _selectedImages.length > 1,
                ),
                
                // Video Option
                _buildMediaOption(
                  icon: Icons.videocam_outlined,
                  label: 'Video',
                  color: Colors.blue,
                  onTap: _pickVideo,
                  isSelected: _selectedVideo != null,
                ),
                
                // Live Stream Option
                _buildMediaOption(
                  icon: Icons.live_tv,
                  label: 'Live',
                  color: Colors.red,
                  onTap: () {
                    setState(() {
                      _postType = 'live';
                      _selectedImage = null;
                      _selectedVideo = null;
                      _selectedImages.clear();
                    });
                  },
                  isSelected: _postType == 'live',
                ),
              ],
            ),

            // Selected media info
            if (_selectedImage != null || _selectedVideo != null || _selectedImages.isNotEmpty) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      _selectedVideo != null 
                          ? Icons.videocam_outlined
                          : Icons.photo_library_outlined,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedVideo != null
                            ? '1 video selected'
                            : _selectedImages.length > 1
                                ? '${_selectedImages.length} photos selected'
                                : '1 photo selected',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    TextButton(
                      onPressed: _clearMedia,
                      child: const Text(
                        'Clear All',
                        style: TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Live stream requirements - SIMPLIFIED
            if (_postType == 'live') ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 20),
                        const SizedBox(width: 8),
                        const Text(
                          'Simple Live Stream Ready',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildRequirementItem(
                      icon: Icons.check_circle,
                      text: 'Video streaming with chat',
                      color: Colors.green,
                    ),
                    const SizedBox(height: 8),
                    _buildRequirementItem(
                      icon: Icons.check_circle,
                      text: 'Real-time viewer count',
                      color: Colors.green,
                    ),
                    const SizedBox(height: 8),
                    _buildRequirementItem(
                      icon: Icons.check_circle,
                      text: 'Camera & audio controls',
                      color: Colors.green,
                    ),
                    const SizedBox(height: 8),
                    _buildRequirementItem(
                      icon: Icons.check_circle,
                      text: 'Live chat with hearts',
                      color: Colors.green,
                    ),
                  ],
                ),
              ),
            ],

            // Image count indicator for multiple images
            if (_selectedImages.length > 1) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primaryBlue.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.photo_library, size: 16, color: AppColors.primaryBlue),
                    const SizedBox(width: 8),
                    Text(
                      '${_selectedImages.length} photos ready to upload',
                      style: TextStyle(
                        color: AppColors.primaryBlue,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Video size warning
            if (_selectedVideo != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.orange.withOpacity(0.3)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.orange),
                    const SizedBox(width: 8),
                    const Text(
                      'Video may take longer to upload',
                      style: TextStyle(
                        color: Colors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // Live stream disclaimer
            if (_postType == 'live') ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'This is a simplified live stream for better performance.',
                        style: TextStyle(
                          color: Colors.blue[800],
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildMediaOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
    bool isSelected = false,
  }) {
    return SizedBox(
      width: 100,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.15) : color.withOpacity(0.05),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? color : color.withOpacity(0.2), 
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(icon, color: isSelected ? color : color.withOpacity(0.8), size: 28),
              const SizedBox(height: 8),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? color : Colors.grey[700],
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRequirementItem({
    required IconData icon,
    required String text,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: color, size: 16),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }
}