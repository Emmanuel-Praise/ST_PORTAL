// lib/teacher/screens/course/resources/resources_list_screen.dart
import 'package:catuc/teacher/serivices/resource_service.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';

import 'package:catuc/services/auth_service.dart';
import '../models/resource.dart';
import 'resource_upload_screen.dart';
import 'video_link_screen.dart';

class ResourcesListScreen extends StatefulWidget {
  final int courseId;
  final String courseCode;

  const ResourcesListScreen({
    super.key,
    required this.courseId,
    required this.courseCode,
  });

  @override
  State<ResourcesListScreen> createState() => _ResourcesListScreenState();
}

class _ResourcesListScreenState extends State<ResourcesListScreen> {
  final ResourceService _resourceService = ResourceService();
  final AuthService _authService = AuthService();
  
  List<CourseResource> _resources = [];
  bool _isLoading = true;
  String _error = '';
  String? _teacherId;
  
  // Filters
  String _currentFilter = 'all'; // 'all', 'file', 'video', 'link'

  @override
  void initState() {
    super.initState();
    _loadResources();
  }

  Future<void> _loadResources() async {
    setState(() {
      _isLoading = true;
      _error = '';
    });

    try {
      // Get teacher ID from auth service
      _teacherId = await _authService.getMatricForMessaging();
      
      if (_teacherId == null || _teacherId!.isEmpty) {
        setState(() {
          _error = 'Teacher ID not found';
          _isLoading = false;
        });
        return;
      }

      // Load resources without teacher_id filter for viewing
      final response = await _resourceService.getCourseResources(
        widget.courseId,
        // Don't pass teacher_id for viewing - students should see resources too
        type: _currentFilter == 'all' ? null : _currentFilter,
      );
      
      if (response['success'] == true) {
        final data = response['data'];
        final resourcesData = data['resources'] as List<dynamic>;
        
        setState(() {
          _resources = resourcesData.map((json) => CourseResource.fromJson(json)).toList();
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = response['error'] ?? 'Failed to load resources';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'Error loading resources: $e';
        _isLoading = false;
      });
    }
  }

  void _applyFilter(String filter) {
    setState(() {
      _currentFilter = filter;
    });
    _loadResources();
  }

  Future<void> _deleteResource(CourseResource resource) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Resource'),
        content: Text('Are you sure you want to delete "${resource.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed == true && _teacherId != null) {
      try {
        final response = await _resourceService.deleteResource(
          resource.id, 
          _teacherId!, // Pass as string "TE-1111"
        );
        
        if (response['success'] == true) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Resource "${resource.title}" deleted'),
                backgroundColor: Colors.green,
              ),
            );
          }
          _loadResources();
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Failed to delete: ${response['error']}'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error deleting: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Resources - ${widget.courseCode}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadResources,
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoading()
          : _error.isNotEmpty
              ? _buildError()
              : _buildContent(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: Theme.of(context).cardColor,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            builder: (context) {
              return SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      'Add Resource',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                      leading: Icon(Icons.cloud_upload_outlined, color: AppColors.primaryBlue),
                      title: const Text('Upload Files'),
                      subtitle: const Text('Documents, presentations, files'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ResourceUploadScreen(
                              courseId: widget.courseId,
                              courseCode: widget.courseCode,
                            ),
                          ),
                        ).then((_) => _loadResources());
                      },
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.video_library_outlined, color: Colors.red[400]),
                      title: const Text('Add Video Link'),
                      subtitle: const Text('YouTube, Vimeo, video links'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => VideoLinkScreen(
                              courseId: widget.courseId,
                              courseCode: widget.courseCode,
                            ),
                          ),
                        ).then((_) => _loadResources());
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              );
            },
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add Resource'),
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text('Loading resources...'),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 60, color: Colors.red),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _error,
              style: const TextStyle(color: Colors.red),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadResources,
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        // Filter chips
        SizedBox(
          height: 50,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _buildFilterChip('All', 'all'),
              _buildFilterChip('Files', 'file'),
              _buildFilterChip('Videos', 'video'),
              _buildFilterChip('Links', 'link'),
            ],
          ),
        ),

        // Stats
        if (_resources.isNotEmpty) _buildStats(),

        // Resources list
        Expanded(
          child: _resources.isEmpty
              ? _buildEmpty()
              : RefreshIndicator(
                  onRefresh: _loadResources,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _resources.length,
                    itemBuilder: (context, index) {
                      final resource = _resources[index];
                      return _buildResourceCard(resource);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: _currentFilter == value,
        onSelected: (_) => _applyFilter(value),
        backgroundColor: Theme.of(context).cardColor,
        selectedColor: AppColors.primaryBlue.withOpacity(0.2),
        labelStyle: TextStyle(
          color: _currentFilter == value ? AppColors.primaryBlue : null,
        ),
        checkmarkColor: AppColors.primaryBlue,
      ),
    );
  }

  Widget _buildStats() {
    final total = _resources.length;
    final files = _resources.where((r) => r.resourceType == 'file').length;
    final videos = _resources.where((r) => r.resourceType == 'video').length;
    final links = _resources.where((r) => r.resourceType == 'link').length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          _buildStatCard('Total', total.toString(), Colors.blue),
          _buildStatCard('Files', files.toString(), Colors.green),
          _buildStatCard('Videos', videos.toString(), Colors.red),
          _buildStatCard('Links', links.toString(), Colors.purple),
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text('$label: ', style: const TextStyle(fontSize: 12)),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.folder_open, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'No Resources Yet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Add your first resource using the + button',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildResourceCard(CourseResource resource) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: Theme.of(context).cardColor,
      child: ListTile(
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: _getResourceColor(resource.resourceType).withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            _getResourceIcon(resource.iconName),
            color: _getResourceColor(resource.resourceType),
            size: 24,
          ),
        ),
        title: Text(
          resource.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (resource.description != null && resource.description!.isNotEmpty)
              Text(
                resource.description!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  resource.resourceType.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _getResourceColor(resource.resourceType),
                  ),
                ),
                const SizedBox(width: 8),
                if (resource.fileSizeDisplay != '0 B')
                  Text(
                    '• ${resource.fileSizeDisplay}',
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                  ),
                const SizedBox(width: 8),
                Text(
                  '• ${resource.createdAtFormatted}',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              ],
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) {
            if (value == 'delete') {
              _deleteResource(resource);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getResourceColor(String type) {
    switch (type) {
      case 'video':
        return Colors.red;
      case 'file':
        return Colors.blue;
      case 'link':
        return Colors.green;
      case 'document':
        return Colors.orange;
      case 'presentation':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  IconData _getResourceIcon(String iconName) {
    switch (iconName) {
      case 'video':
        return Icons.video_library;
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'document':
        return Icons.description;
      case 'presentation':
        return Icons.slideshow;
      case 'spreadsheet':
        return Icons.table_chart;
      case 'archive':
        return Icons.archive;
      case 'image':
        return Icons.image;
      case 'code':
        return Icons.code;
      default:
        return Icons.insert_drive_file;
    }
  }
}