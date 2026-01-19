import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../theme/app_colors.dart';
import '/providers/post_provider.dart';

class CreateTextPostScreen extends StatefulWidget {
  const CreateTextPostScreen({super.key});

  @override
  State<CreateTextPostScreen> createState() => _CreateTextPostScreenState();
}

class _CreateTextPostScreenState extends State<CreateTextPostScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  
  Color _selectedBg = const Color(0xFFFDF5E6); // Off-white/cream
  final double _textSize = 24.0;
  final FontWeight _fontWeight = FontWeight.w600;
  final TextAlign _textAlign = TextAlign.center;
  bool _isPosting = false;
  String _errorMessage = '';
  
  final List<Color> _bgColors = [
    const Color(0xFFFDF5E6), // Off-white/Cream
    const Color(0xFFF0F8FF), // Alice Blue
    const Color(0xFFFAF0E6), // Linen
    const Color(0xFFF5FFFA), // Mint Cream
    const Color(0xFFF8F8FF), // Ghost White
    const Color(0xFFF5F5DC), // Beige
    Colors.black,
    const Color(0xFF3b5998), // Facebook Blue
    const Color(0xFFE1306C), // Instagram Pink
    const Color(0xFF1DA1F2), // Twitter Blue
  ];
  
  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }
  
  Future<void> _createPost() async {
    final content = _controller.text.trim();
    
    if (content.isEmpty) {
      setState(() => _errorMessage = 'Please write something first! 📝');
      return;
    }
    
    setState(() {
      _isPosting = true;
      _errorMessage = '';
    });
    
    try {
      final postProvider = Provider.of<PostProvider>(context, listen: false);
      
      // Convert color to hex string (remove alpha channel if present)
      String bgColorHex = _selectedBg.value.toRadixString(16);
      if (bgColorHex.length == 8) {
        bgColorHex = bgColorHex.substring(2); // Remove alpha (FF)
      }
      bgColorHex = '#$bgColorHex';
      
      final success = await postProvider.createTextPost(
        content: content,
        bgColor: bgColorHex,
        visibility: 'public',
      );
      
      if (success) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Posted successfully! 🎉'),
              ],
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        throw Exception('Failed to create post. Please try again.');
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error: ${e.toString()}';
        _isPosting = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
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
          "Create Text Post",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        actions: [
          if (!_isPosting) Padding(
            padding: const EdgeInsets.only(right: 16),
            child: ElevatedButton(
              onPressed: _createPost,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: const Text(
                'Post',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background with blur effect
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.black,
                  Colors.purple.shade900.withOpacity(0.3),
                ],
              ),
            ),
          ),
          
          // Main Content
          Column(
            children: [
              // Error Message
              if (_errorMessage.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error, color: Colors.red),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              
              // Preview Area
              Expanded(
                child: GestureDetector(
                  onTap: () => _focusNode.requestFocus(),
                  child: Container(
                    margin: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _selectedBg,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        alignment: Alignment.center,
                        child: TextField(
                          controller: _controller,
                          focusNode: _focusNode,
                          maxLines: null,
                          textAlign: _textAlign,
                          style: TextStyle(
                            fontSize: _textSize,
                            fontWeight: _fontWeight,
                            color: _selectedBg.computeLuminance() > 0.5 ? Colors.black : Colors.white,
                            height: 1.3,
                          ),
                          decoration: const InputDecoration(
                            border: InputBorder.none,
                            hintText: "What's on your mind? 🤔",
                            hintStyle: TextStyle(color: Colors.grey),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              
              // Controls
              Container(
                height: 120,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.8),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  children: [
                    const Text(
                      'Choose Background',
                      style: TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    const SizedBox(height: 12),
                    
                    // Color Palette
                    SizedBox(
                      height: 50,
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _bgColors.length,
                        itemBuilder: (context, index) => GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedBg = _bgColors[index];
                            });
                          },
                          child: Container(
                            width: 40,
                            height: 40,
                            margin: const EdgeInsets.only(right: 12),
                            decoration: BoxDecoration(
                              color: _bgColors[index],
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _selectedBg == _bgColors[index]
                                    ? Colors.white
                                    : Colors.transparent,
                                width: 3,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.2),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          
          // Loading Overlay
          if (_isPosting) Container(
            color: Colors.black.withOpacity(0.7),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryBlue),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Posting...',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}