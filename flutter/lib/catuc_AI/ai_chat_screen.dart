// lib/catuc_AI/ai_chat_screen.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:catuc/theme/app_colors.dart';
import '../services/ai_service.dart';
import '../services/auth_service.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'syntax_highlighter.dart';

class AIChatScreen extends StatefulWidget {
  final String aiType;

  const AIChatScreen({super.key, required this.aiType});

  @override
  State<AIChatScreen> createState() => _AIChatScreenState();
}

class _AIChatScreenState extends State<AIChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  
  late AIService _aiService;
  List<AIMessage> _messages = [];
  List<AIConversation> _conversations = [];
  AIConversation? _currentConversation;
  bool _isLoading = false;
  bool _isSending = false;
  List<File> _attachedFiles = [];
  
  @override
  void initState() {
    super.initState();
    _initializeService();
  }

  Future<void> _initializeService() async {
    final authService = Provider.of<AuthService>(context, listen: false);
    _aiService = AIService(authService);
    await _loadConversations();
  }

  Future<void> _loadConversations() async {
    setState(() => _isLoading = true);
    try {
      print('Loading conversations for type: ${widget.aiType}');
      final conversations = await _aiService.getConversations();
      print('Loaded ${conversations.length} conversations');
      
      setState(() {
        _conversations = conversations.where((c) => c.aiType == widget.aiType).toList();
        print('Filtered to ${_conversations.length} ${widget.aiType} conversations');
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading conversations: $e');
      setState(() => _isLoading = false);
      _showError('Failed to load conversations: $e');
    }
  }

  Future<void> _loadConversation(int id) async {
    setState(() => _isLoading = true);
    try {
      final conversation = await _aiService.getConversation(id);
      setState(() {
        _currentConversation = conversation;
        _messages = conversation.messages ?? [];
        _isLoading = false;
      });
      _scrollToBottom();
      Navigator.pop(context); // Close drawer
    } catch (e) {
      setState(() => _isLoading = false);
      _showError('Failed to load conversation: $e');
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty && _attachedFiles.isEmpty) return;

    final messageText = _messageController.text.trim();
    _messageController.clear();

    // Add user message to UI immediately
    final userMessage = AIMessage(
      id: DateTime.now().millisecondsSinceEpoch,
      role: 'user',
      content: messageText,
      timestamp: DateTime.now(),
    );

    setState(() {
      _messages.add(userMessage);
      _isSending = true;
    });

    _scrollToBottom();

    try {
      // Build message with file info if attached
      String fullMessage = messageText;
      if (_attachedFiles.isNotEmpty) {
        fullMessage += '\n\n[Attached ${_attachedFiles.length} file(s)]';
        // In production, you'd upload files and include URLs/references
      }

      final response = await _aiService.sendMessage(
        conversationId: _currentConversation?.id,
        message: fullMessage,
        aiType: widget.aiType,
        conversationTitle: _currentConversation?.title ?? 
            '${widget.aiType == 'code' ? 'Code' : 'Chat'} - ${DateTime.now().day}/${DateTime.now().month}',
      );

      setState(() {
        _currentConversation = response.conversation;
        // Replace temp message with real ones
        _messages.removeLast();
        _messages.add(response.userMessage);
        _messages.add(response.assistantMessage);
        _isSending = false;
        _attachedFiles.clear();
      });

      await _loadConversations(); // Refresh conversation list
      _scrollToBottom();
    } catch (e) {
      setState(() {
        _isSending = false;
        _messages.removeLast(); // Remove temp message
      });
      _showError('Failed to send message: $e');
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image != null) {
      setState(() {
        _attachedFiles.add(File(image.path));
      });
    }
  }

  Future<void> _takePhoto() async {
    final ImagePicker picker = ImagePicker();
    final XFile? photo = await picker.pickImage(source: ImageSource.camera);
    
    if (photo != null) {
      setState(() {
        _attachedFiles.add(File(photo.path));
      });
    }
  }

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: ['pdf', 'doc', 'docx', 'txt', 'xlsx', 'pptx'],
    );

    if (result != null) {
      setState(() {
        _attachedFiles.addAll(result.paths.map((path) => File(path!)));
      });
    }
  }

  void _removeAttachment(int index) {
    setState(() {
      _attachedFiles.removeAt(index);
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _createNewChat() {
    setState(() {
      _currentConversation = null;
      _messages.clear();
    });
    Navigator.pop(context); // Close drawer
  }

  Future<void> _deleteConversation(int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Conversation'),
        content: const Text('Are you sure you want to delete this conversation?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _aiService.deleteConversation(id);
      if (success) {
        await _loadConversations();
        if (_currentConversation?.id == id) {
          _createNewChat();
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Conversation deleted')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final aiColor = widget.aiType == 'code' 
        ? AppColors.primaryBlue
        : AppColors.primaryYellow;

    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: aiColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                widget.aiType == 'code' ? Icons.code : Icons.chat_bubble_rounded,
                color: aiColor,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _currentConversation?.title ?? 
                        '${widget.aiType == 'code' ? 'Code' : 'Chat'} Assistant',
                    style: const TextStyle(fontSize: 16),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    widget.aiType == 'code' 
                        ? 'Programming Help' 
                        : 'General Questions',
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark ? Colors.grey[400] : Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // New Chat Button
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: aiColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.add, color: aiColor),
            ),
            onPressed: _createNewChat,
            tooltip: 'New Chat',
          ),
          // History Button
          IconButton(
            icon: Icon(Icons.history, color: aiColor),
            onPressed: () => _scaffoldKey.currentState?.openEndDrawer(),
            tooltip: 'Chat History',
          ),
        ],
      ),
      endDrawer: _buildHistoryDrawer(isDark, aiColor),
      body: Column(
        children: [
          // Messages List
          Expanded(
            child: _isLoading && _messages.isEmpty
                ? Center(
                    child: CircularProgressIndicator(color: aiColor),
                  )
                : _messages.isEmpty
                    ? _buildEmptyState(isDark, aiColor)
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          return _buildMessageBubble(
                            _messages[index],
                            isDark,
                            aiColor,
                          );
                        },
                      ),
          ),

          // Sending Indicator
          if (_isSending)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: aiColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: aiColor.withOpacity(0.3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: aiColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'AI is thinking...',
                    style: TextStyle(
                      color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

          // Attached Files Preview
          if (_attachedFiles.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _attachedFiles.asMap().entries.map((entry) {
                    return _buildAttachmentChip(entry.key, entry.value);
                  }).toList(),
                ),
              ),
            ),

          // Input Area
          _buildInputArea(isDark, aiColor),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool isDark, Color aiColor) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: aiColor.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              widget.aiType == 'code' ? Icons.code : Icons.chat_bubble_rounded,
              size: 64,
              color: aiColor,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Start a conversation',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48),
            child: Text(
              widget.aiType == 'code'
                  ? 'Ask me about programming, debugging, or code explanations'
                  : 'Ask me anything! I\'m here to help with your questions',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: isDark ? Colors.grey[400] : Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(AIMessage message, bool isDark, Color aiColor) {
    final isUser = message.role == 'user';
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser) ...[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: aiColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(Icons.smart_toy, color: aiColor, size: 20),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser
                        ? aiColor
                        : isDark
                            ? Colors.grey[800]
                            : Colors.grey[200],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: isUser
                      ? Text(
                          message.content,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        )
                      : _buildAIResponse(message.content, isDark, aiColor),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('HH:mm').format(message.timestamp),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.grey[500] : Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          if (isUser) ...[
            const SizedBox(width: 8),
            CircleAvatar(
              radius: 16,
              backgroundColor: aiColor.withOpacity(0.2),
              child: Icon(Icons.person, color: aiColor, size: 20),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAIResponse(String content, bool isDark, Color aiColor) {
    // Check if content contains code blocks
    final hasCode = content.contains('```');
    
    if (hasCode) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: _parseCodeBlocks(content, isDark, aiColor),
      );
    } else {
      // Regular text - make it selectable
      return SelectableText(
        content,
        style: TextStyle(
          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          fontSize: 15,
          height: 1.4,
        ),
      );
    }
  }

  List<Widget> _parseCodeBlocks(String content, bool isDark, Color aiColor) {
    List<Widget> widgets = [];
    final parts = content.split('```');
    
    for (int i = 0; i < parts.length; i++) {
      if (i % 2 == 0) {
        // Regular text - make it selectable
        if (parts[i].trim().isNotEmpty) {
          widgets.add(
            SelectableText(
              parts[i].trim(),
              style: TextStyle(
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                fontSize: 15,
                height: 1.4,
              ),
            ),
          );
          widgets.add(const SizedBox(height: 8));
        }
      } else {
        // Code block
        final lines = parts[i].split('\n');
        final language = lines.first.trim();
        final code = lines.skip(1).join('\n').trim();
        
        widgets.add(_buildCodeBlock(code, language, isDark, aiColor));
        widgets.add(const SizedBox(height: 8));
      }
    }
    
    return widgets;
  }

  Widget _buildCodeBlock(String code, String language, bool isDark, Color aiColor) {
    final highlighter = SyntaxHighlighter(isDark);
    
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1a1a1a) : const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: aiColor.withOpacity(0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header with language and copy button
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: aiColor.withOpacity(0.15),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: aiColor.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.code, size: 14, color: aiColor),
                      const SizedBox(width: 6),
                      Text(
                        language.isEmpty ? 'Code' : language.toUpperCase(),
                        style: TextStyle(
                          color: aiColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: code));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Row(
                            children: [
                              Icon(Icons.check_circle, color: Colors.white, size: 18),
                              SizedBox(width: 8),
                              Text('Code copied to clipboard!'),
                            ],
                          ),
                          backgroundColor: Colors.green[600],
                          duration: const Duration(seconds: 2),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: aiColor.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.copy_rounded, size: 14, color: aiColor),
                          const SizedBox(width: 6),
                          Text(
                            'Copy',
                            style: TextStyle(
                              color: aiColor,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Code content with syntax highlighting
          Container(
            padding: const EdgeInsets.all(16),
            child: SelectableText.rich(
              TextSpan(
                children: highlighter.highlight(code, language),
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentChip(int index, File file) {
    final fileName = file.path.split('/').last;
    final isImage = ['jpg', 'jpeg', 'png', 'gif'].any((ext) => 
        fileName.toLowerCase().endsWith(ext));
    
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.blue[100],
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue[300]!),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isImage ? Icons.image : Icons.description,
            size: 16,
            color: Colors.blue[700],
          ),
          const SizedBox(width: 6),
          Text(
            fileName.length > 20 
                ? '${fileName.substring(0, 17)}...' 
                : fileName,
            style: TextStyle(
              fontSize: 12,
              color: Colors.blue[900],
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: () => _removeAttachment(index),
            child: Icon(
              Icons.close,
              size: 16,
              color: Colors.blue[700],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputArea(bool isDark, Color aiColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // Attachment Button
          IconButton(
            icon: Icon(Icons.attach_file_rounded, color: aiColor),
            onPressed: () => _showAttachmentOptions(context, aiColor),
          ),
          const SizedBox(width: 8),
          // Text Input
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkBackground : AppColors.lightBackground,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: aiColor.withOpacity(0.2),
                ),
              ),
              child: TextField(
                controller: _messageController,
                maxLines: null,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'Type your message...',
                  border: InputBorder.none,
                  hintStyle: TextStyle(
                    color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                  ),
                ),
                style: TextStyle(
                  color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Send Button
          Container(
            decoration: BoxDecoration(
              color: aiColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: aiColor.withOpacity(0.4),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              icon: const Icon(Icons.send_rounded, color: Colors.white),
              onPressed: _isSending ? null : _sendMessage,
            ),
          ),
        ],
      ),
    );
  }

  void _showAttachmentOptions(BuildContext context, Color aiColor) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.photo_library, color: aiColor),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickImage();
              },
            ),
            ListTile(
              leading: Icon(Icons.camera_alt, color: aiColor),
              title: const Text('Take Photo'),
              onTap: () {
                Navigator.pop(context);
                _takePhoto();
              },
            ),
            ListTile(
              leading: Icon(Icons.insert_drive_file, color: aiColor),
              title: const Text('Choose File'),
              onTap: () {
                Navigator.pop(context);
                _pickFile();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryDrawer(bool isDark, Color aiColor) {
    return Drawer(
      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: aiColor,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.history, color: Colors.white, size: 28),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Chat History',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_conversations.length} conversation${_conversations.length != 1 ? 's' : ''}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            // Conversations List
            Expanded(
              child: _conversations.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.history,
                            size: 64,
                            color: isDark ? Colors.grey[700] : Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'No conversations yet',
                            style: TextStyle(
                              color: isDark ? Colors.grey[500] : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: _conversations.length,
                      itemBuilder: (context, index) {
                        final conv = _conversations[index];
                        final isActive = conv.id == _currentConversation?.id;
                        
                        return Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isActive
                                ? aiColor.withOpacity(0.1)
                                : null,
                            borderRadius: BorderRadius.circular(8),
                            border: isActive
                                ? Border.all(color: aiColor.withOpacity(0.3))
                                : null,
                          ),
                          child: ListTile(
                            leading: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: aiColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                widget.aiType == 'code' 
                                    ? Icons.code 
                                    : Icons.chat_bubble,
                                color: aiColor,
                                size: 20,
                              ),
                            ),
                            title: Text(
                              conv.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: isActive 
                                    ? FontWeight.bold 
                                    : FontWeight.normal,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${conv.messageCount} messages',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                Text(
                                  DateFormat('MMM dd, HH:mm')
                                      .format(conv.updatedAt),
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isDark 
                                        ? Colors.grey[500] 
                                        : Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              color: Colors.red,
                              onPressed: () => _deleteConversation(conv.id),
                            ),
                            onTap: () => _loadConversation(conv.id),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}