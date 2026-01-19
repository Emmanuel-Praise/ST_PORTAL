// materials_screen.dart - FIXED COMPLETE
import 'dart:io' show Platform;
import 'package:catuc/student/models/material.dart';
import 'package:catuc/student/services/material_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../theme/app_colors.dart';

class MaterialsScreen extends StatefulWidget {
  final String courseName;
  final String courseCode;
  final int courseId;

  const MaterialsScreen({
    super.key,
    required this.courseName,
    required this.courseCode,
    required this.courseId,
  });

  @override
  State<MaterialsScreen> createState() => _MaterialsScreenState();
}

class _MaterialsScreenState extends State<MaterialsScreen> {
  List<CourseMaterial> documents = [];
  List<CourseMaterial> videosAndMedia = [];
  bool isLoading = true;
  String error = '';
  String lastUpdated = '';

  @override
  void initState() {
    super.initState();
    _fetchCourseResources();
  }

  Future<void> _fetchCourseResources() async {
    try {
      setState(() {
        isLoading = true;
        error = '';
      });

      final data = await MaterialsService.getCourseResources(widget.courseId);
      
      if (data['success'] == true) {
        setState(() {
          // Parse documents
          final List<dynamic> documentsData = data['documents']['items'] ?? [];
          documents = documentsData.map((item) {
            return CourseMaterial.fromJson(item);
          }).toList();
          
          // Parse videos and media
          final List<dynamic> videosData = data['videos_and_media']['items'] ?? [];
          videosAndMedia = videosData.map((item) {
            return CourseMaterial.fromJson(item);
          }).toList();
          
          lastUpdated = data['last_updated'] ?? '';
          isLoading = false;
        });
      } else {
        setState(() {
          error = data['error'] ?? 'Failed to load course resources';
          isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        error = 'Error: $e';
        isLoading = false;
      });
      print('❌ Error in _fetchCourseResources: $e');
    }
  }

  Future<void> _handleResourceTap(CourseMaterial material) async {
    if (material.isVideo || material.url != null) {
      // Open video/link
      await _openLink(material);
    } else if (material.isDownloadable) {
      // Download file
      await _downloadFile(material);
    } else {
      // Show details
      _showResourceDetails(context, material);
    }
  }

  Future<void> _openLink(CourseMaterial material) async {
    try {
      if (material.url != null && material.url!.isNotEmpty) {
        final url = material.url!;
        
        // Platform-specific handling
        if (kIsWeb) {
          // For web platform - use dart:html or js interop
          _showSuccessMessage('Opening link...');
          // Use launchUrl for web
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );
          } else {
            _showErrorMessage('Cannot open this link');
          }
        } else if (Platform.isWindows) {
          // For Windows platform
          await _openUrlOnWindows(url);
        } else {
          // For mobile platforms
          final uri = Uri.parse(url);
          if (await canLaunchUrl(uri)) {
            await launchUrl(
              uri,
              mode: LaunchMode.externalApplication,
            );
          } else {
            _showErrorMessage('Cannot open this link on this platform');
          }
        }
      } else {
        _showWarningMessage('No link available for this resource');
      }
    } catch (e) {
      print('Error opening link: $e');
      _showErrorMessage('Error opening link: ${e.toString()}');
    }
  }

  Future<void> _downloadFile(CourseMaterial material) async {
    try {
      String? downloadUrl = material.downloadUrl;
      
      if (downloadUrl == null) {
        // Get download URL first
        final downloadInfo = await MaterialsService.getDownloadInfo(material.id);
        
        if (downloadInfo['success'] == true && downloadInfo['resource']['download_url'] != null) {
          downloadUrl = downloadInfo['resource']['download_url'];
        } else {
          _showWarningMessage('Download not available');
          return;
        }
      }
      
      // Open download URL
      final uri = Uri.parse(downloadUrl!);
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        _showSuccessMessage('Opening download...');
      } else {
        _showErrorMessage('Cannot open download link');
      }
    } catch (e) {
      print('Download failed: $e');
      _showErrorMessage('Download failed: ${e.toString()}');
    }
  }

  // Windows-specific URL opening
  Future<void> _openUrlOnWindows(String url) async {
    try {
      // Try url_launcher first
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        return;
      }
    } catch (e) {
      print('url_launcher failed: $e');
    }
    
    // Fallback: Show link with copy option
    _showWindowsLinkDialog(url);
  }

  void _showWindowsLinkDialog(String url) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Open Link'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('On Windows, you need to open this link manually:'),
            const SizedBox(height: 10),
            SelectableText(
              url,
              style: TextStyle(
                color: Colors.blue[600],
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 10),
            const Text('Copy the link and paste it in your browser.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _copyToClipboard(url);
            },
            child: const Text('Copy Link'),
          ),
        ],
      ),
    );
  }

  Future<void> _copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    _showSuccessMessage('Link copied to clipboard!');
  }

  void _showResourceDetails(BuildContext context, CourseMaterial material) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(material.title),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (material.description.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(material.description),
                ),
              if (material.fileName != null)
                _detailRow('File:', material.fileName!),
              if (material.fileSize != null)
                _detailRow('Size:', material.fileSize!),
              if (material.createdAt.isNotEmpty)
                _detailRow('Uploaded:', material.createdAt),
              _detailRow('Type:', material.resourceType),
              _detailRow('Uploaded by:', material.teacher['name'] ?? 'Unknown'),
              if (material.url != null)
                _detailRow('Link:', material.url!),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
          if (material.isDownloadable)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _downloadFile(material);
              },
              child: const Text('Download'),
            ),
          if (material.url != null)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _openLink(material);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
              ),
              child: const Text('Open Link', style: TextStyle(color: Colors.white)),
            ),
          if (material.url != null)
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _copyToClipboard(material.url!);
              },
              child: const Text('Copy Link'),
            ),
        ],
      ),
    );
  }

  // Helper methods for showing messages
  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _showWarningMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.orange,
      ),
    );
  }

  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.darkBackground : AppColors.lightBackground,
      appBar: AppBar(
        backgroundColor: AppColors.primaryBlue,
        iconTheme: const IconThemeData(color: Colors.white),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Course Materials',
              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.courseCode,
              style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: isLoading ? null : _fetchCourseResources,
          ),
        ],
      ),
      body: _buildBody(isDark),
    );
  }

  Widget _buildBody(bool isDark) {
    if (isLoading) {
      return _buildLoading();
    }

    if (error.isNotEmpty) {
      return _buildError(isDark);
    }

    final totalResources = documents.length + videosAndMedia.length;
    if (totalResources == 0) {
      return _buildNoResources(isDark);
    }

    return RefreshIndicator(
      onRefresh: _fetchCourseResources,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Documents Section
          if (documents.isNotEmpty) ...[
            _sectionHeader(isDark, 'Documents (${documents.length})'),
            ...documents.map((material) => _MaterialItem(
              material: material,
              onTap: () => _handleResourceTap(material),
            )),
            const SizedBox(height: 24),
          ],

          // Videos & Media Section
          if (videosAndMedia.isNotEmpty) ...[
            _sectionHeader(isDark, 'Videos & Media (${videosAndMedia.length})'),
            ...videosAndMedia.map((material) => _MaterialItem(
              material: material,
              onTap: () => _handleResourceTap(material),
            )),
          ],

          // Platform warning for Windows
          if (Platform.isWindows)
            _windowsWarningCard(),

          // Last updated
          if (lastUpdated.isNotEmpty) ...[
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? Colors.grey[900] : Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Last updated: ${_formatDate(lastUpdated)}',
                      style: TextStyle(
                        color: Colors.grey,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _windowsWarningCard() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.amber[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.amber[800]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Windows Desktop Notice',
                  style: TextStyle(
                    color: Colors.amber[900],
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Links will open in your default browser. Click "Copy Link" if automatic opening fails.',
                  style: TextStyle(
                    color: Colors.amber[800],
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: AppColors.primaryBlue),
          const SizedBox(height: 16),
          Text(
            'Loading course materials...',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildError(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              color: Colors.red,
              size: 50,
            ),
            const SizedBox(height: 16),
            Text(
              error,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.red,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchCourseResources,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
              ),
              child: const Text(
                'Try Again',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResources(bool isDark) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.folder_open_rounded,
              color: Colors.grey,
              size: 60,
            ),
            const SizedBox(height: 16),
            Text(
              'No Materials Yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Course materials will appear here\nonce uploaded by your teacher.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _fetchCourseResources,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
              ),
              child: const Text(
                'Refresh',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(bool isDark, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12, left: 4),
      child: Text(
        title,
        style: TextStyle(
          color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  String _formatDate(String dateString) {
    try {
      final dateTime = DateTime.parse(dateString);
      return '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    } catch (e) {
      return dateString;
    }
  }
}

class _MaterialItem extends StatelessWidget {
  final CourseMaterial material;
  final VoidCallback onTap;

  const _MaterialItem({
    required this.material,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Get icon based on resource type
    final iconInfo = MaterialsService.getResourceIcon(material.iconName, material.resourceType);
    final IconData icon = iconInfo['icon'] as IconData;
    final Color iconColor = iconInfo['color'] as Color;
    
    // Determine subtitle
    String subtitle = material.resourceType.replaceAll('_', ' ').toLowerCase();
    subtitle = subtitle[0].toUpperCase() + subtitle.substring(1);
    
    if (material.fileSize != null) {
      subtitle = '${material.fileSize} • $subtitle';
    }
    
    // Determine trailing icon
    Widget? trailingIcon;
    String? tooltip;
    
    if (material.isVideo || material.url != null) {
      trailingIcon = Icon(
        material.url?.contains('youtube') == true 
            ? Icons.video_library_rounded 
            : Icons.open_in_new_rounded,
        color: AppColors.primaryBlue,
      );
      tooltip = 'Open link';
    } else if (material.isDownloadable) {
      trailingIcon = Icon(Icons.file_download_outlined, color: AppColors.primaryBlue);
      tooltip = 'Download';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.2 : 0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        leading: Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: iconColor, size: 24),
        ),
        title: Text(
          material.title,
          style: TextStyle(
            color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subtitle,
              style: TextStyle(
                color: isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary,
                fontSize: 12,
              ),
            ),
            if (material.description.isNotEmpty)
              Text(
                material.description,
                style: TextStyle(
                  color: isDark ? Colors.white70 : Colors.black54,
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            if (material.url != null && material.url!.isNotEmpty)
              Text(
                'Link: ${_formatUrl(material.url!)}',
                style: TextStyle(
                  color: Colors.blue[400],
                  fontSize: 10,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
          ],
        ),
        trailing: trailingIcon != null
            ? IconButton(
                icon: trailingIcon,
                onPressed: onTap,
                tooltip: tooltip,
              )
            : null,
      ),
    );
  }

  String _formatUrl(String url) {
    try {
      final uri = Uri.parse(url);
      // Remove protocol and www
      String host = uri.host.replaceFirst('www.', '');
      // Shorten if too long
      if (host.length > 20) {
        host = '${host.substring(0, 17)}...';
      }
      return host;
    } catch (e) {
      return url.length > 25 ? '${url.substring(0, 22)}...' : url;
    }
  }
}