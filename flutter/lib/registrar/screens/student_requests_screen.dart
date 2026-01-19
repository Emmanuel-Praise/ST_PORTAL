// lib/registrar/screens/student_requests_screen.dart - COMPLETE PC VERSION - LAYOUT FIXED
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:catuc/base_url/base_url.dart';
import 'package:flutter/material.dart';
import 'package:catuc/theme/app_colors.dart';
import 'package:catuc/services/auth_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;

class StudentRequestsScreen extends StatefulWidget {
  final int currentScreenIndex;
  final Function(int) onScreenChange;

  const StudentRequestsScreen({
    super.key,
    required this.currentScreenIndex,
    required this.onScreenChange,
  });

  @override
  State<StudentRequestsScreen> createState() => _StudentRequestsScreenState();
}

class _StudentRequestsScreenState extends State<StudentRequestsScreen> {
  List<dynamic> _requests = [];
  String _filter = 'PENDING';
  bool _isLoading = true;
  bool _isUploading = false;
  String _searchQuery = '';
  String? _uploadError;
  String? _uploadSuccess;
  final Map<int, bool> _requestExpandedState = {};

  final AuthService _authService = AuthService();
  final TextEditingController _rejectionReasonController = TextEditingController();
  
  static const String _baseUrl = '${BaseUrl.baseUrl}';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRequests();
    });
  }

  Future<void> _loadRequests() async {
    try {
      setState(() {
        _isLoading = true;
      });
      
      // Check authentication
      if (!await _authService.isLoggedIn()) {
        _showErrorDialog('Please login first');
        setState(() => _isLoading = false);
        return;
      }

      final token = await _authService.getToken();
      final role = await _authService.getRole();
      
      if (token == null) {
        _showErrorDialog('Authentication failed. Please login again.');
        setState(() => _isLoading = false);
        return;
      }

      if (role != 'registrar' && role != 'dean') {
        _showErrorDialog('Only registrar or dean can view requests. Your role: $role');
        setState(() => _isLoading = false);
        return;
      }

      final url = '$_baseUrl/api/auth/admin/pending-requests/';

      final response = await http.get(
        Uri.parse(url),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode == 200) {
        try {
          final data = json.decode(response.body);
          
          if (data is List) {
            setState(() {
              _requests = List<dynamic>.from(data);
              // Initialize expanded state for all requests
              for (var request in _requests) {
                _requestExpandedState[request['id']] = false;
              }
            });
          } else if (data is Map) {
            if (data.containsKey('error')) {
              _showErrorDialog(data['error']);
            } else if (data.containsKey('detail')) {
              _showErrorDialog(data['detail']);
            }
          }
        } catch (e) {
          _showErrorDialog('Failed to parse server response');
        }
      } else if (response.statusCode == 403) {
        _showErrorDialog('Permission denied. Your role ($role) cannot access this.');
      } else if (response.statusCode == 401) {
        _showErrorDialog('Authentication expired. Please login again.');
      } else if (response.statusCode == 404) {
        _showErrorDialog('API endpoint not found (404).');
      } else {
        _showErrorDialog('Server error: ${response.statusCode}');
      }
    } on SocketException {
      _showErrorDialog('Network error. Cannot connect to server.');
    } on TimeoutException {
      _showErrorDialog('Request timeout. Server is not responding.');
    } catch (e) {
      _showErrorDialog('Unexpected error');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _filteredRequests {
    List<dynamic> filtered = _requests;
    
    // Apply status filter
    if (_filter != 'ALL') {
      filtered = filtered.where((request) => request['status'] == _filter).toList();
    }
    
    // Apply search filter
    if (_searchQuery.isNotEmpty) {
      filtered = filtered.where((request) {
        final name = '${request['first_name']} ${request['last_name']}'.toLowerCase();
        final matricule = request['matricule']?.toString().toLowerCase() ?? '';
        final email = request['email']?.toString().toLowerCase() ?? '';
        final query = _searchQuery.toLowerCase();
        
        return name.contains(query) || 
               matricule.contains(query) || 
               email.contains(query);
      }).toList();
    }
    
    return filtered;
  }

  Future<void> _approveRequest(int requestId) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        _showErrorDialog('Please login first');
        return;
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/api/auth/admin/approve-request/$requestId/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        _showSuccessDialog(
          '✅ Request approved successfully!\n'
          'Student account created.\n'
          'Password sent to: ${data['email'] ?? 'student email'}'
        );
        await _loadRequests(); // Refresh the list
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to approve request: ${response.statusCode}');
      }
    } catch (e) {
      _showErrorDialog('Failed to approve request');
    }
  }

  Future<void> _rejectRequest(int requestId) async {
    final reason = await _showRejectionReasonDialog();
    if (reason == null || reason.isEmpty) return;

    try {
      final token = await _authService.getToken();
      if (token == null) {
        _showErrorDialog('Please login first');
        return;
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/api/auth/admin/reject-request/$requestId/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({'reason': reason}),
      );

      if (response.statusCode == 200) {
        _showSuccessDialog('Request rejected successfully!');
        await _loadRequests(); // Refresh the list
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to reject request');
      }
    } catch (e) {
      _showErrorDialog('Failed to reject request');
    }
  }

  Future<String?> _showRejectionReasonDialog() async {
    _rejectionReasonController.clear();
    
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Rejection Reason'),
        content: TextField(
          controller: _rejectionReasonController,
          decoration: const InputDecoration(
            hintText: 'Enter rejection reason...',
            border: OutlineInputBorder(),
          ),
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final reason = _rejectionReasonController.text.trim();
              if (reason.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a reason')),
                );
                return;
              }
              Navigator.pop(context, reason);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
            ),
            child: const Text('Submit', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _uploadMatriculeFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'csv'],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.first;
      final bytes = file.bytes;

      if (bytes == null) {
        throw Exception('Could not read file');
      }

      setState(() {
        _isUploading = true;
        _uploadError = null;
        _uploadSuccess = null;
      });

      // Read and parse file content
      String content = utf8.decode(bytes);
      
      // Parse matricules (comma-separated or line-separated)
      final matricules = content
          .split(RegExp(r'[,;\n\r]+'))
          .map((m) => m.trim().toUpperCase())
          .where((m) => m.isNotEmpty)
          .toList();

      if (matricules.isEmpty) {
        throw Exception('No valid matricules found in file');
      }

      // Upload to server
      await _uploadMatriculesToServer(matricules);

      setState(() {
        _uploadSuccess = '✅ Successfully uploaded ${matricules.length} matricules!';
      });

      _showSuccessDialog('✅ ${matricules.length} matricules uploaded successfully!\n'
          'They are now available for student registration.');

    } catch (e) {
      setState(() => _uploadError = 'Failed to upload file');
      _showErrorDialog('Failed to upload file');
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _uploadMatriculesToServer(List<String> matricules) async {
    try {
      final token = await _authService.getToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }

      final response = await http.post(
        Uri.parse('$_baseUrl/api/auth/admin/bulk-upload-matricules/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $token',
        },
        body: json.encode({'matricules': matricules}),
      );

      if (response.statusCode == 201) {
        final data = json.decode(response.body);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['error'] ?? 'Failed to upload matricules');
      }
    } catch (e) {
      rethrow;
    }
  }

  void _showSuccessDialog(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  void _showErrorDialog(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  int get _pendingCount {
    return _requests.where((request) => request['status'] == 'PENDING').length;
  }

  int get _approvedCount {
    return _requests.where((request) => request['status'] == 'APPROVED').length;
  }

  int get _rejectedCount {
    return _requests.where((request) => request['status'] == 'REJECTED').length;
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Unknown';
    try {
      final date = DateTime.parse(dateString);
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (e) {
      return dateString;
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'PENDING':
        return Colors.amber;
      case 'APPROVED':
      case 'PROCESSED':
        return Colors.green;
      case 'REJECTED':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusText(String status) {
    switch (status) {
      case 'PENDING':
        return 'Pending Review';
      case 'APPROVED':
        return 'Approved';
      case 'PROCESSED':
        return 'Processed';
      case 'REJECTED':
        return 'Rejected';
      default:
        return status;
    }
  }

  void _toggleRequestExpansion(int requestId) {
    setState(() {
      // Close all other requests
      for (var id in _requestExpandedState.keys) {
        if (id != requestId) {
          _requestExpandedState[id] = false;
        }
      }
      // Toggle current request
      _requestExpandedState[requestId] = !(_requestExpandedState[requestId] ?? false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with Title and Actions
            Container(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Student Registration Requests',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: AppColors.lightTextPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // Upload Matricules Button
                      ElevatedButton.icon(
                        onPressed: _isUploading ? null : _uploadMatriculeFile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primaryYellow,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        icon: _isUploading
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.black),
                                ),
                              )
                            : const Icon(Icons.upload_file),
                        label: Text(_isUploading ? 'Uploading...' : 'Upload Matricules'),
                      ),
                      // Refresh Button
                      IconButton(
                        onPressed: _isLoading ? null : _loadRequests,
                        icon: Icon(
                          Icons.refresh,
                          color: _isLoading ? Colors.grey : AppColors.primaryBlue,
                          size: 24,
                        ),
                        tooltip: 'Refresh',
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Upload Status
            if (_uploadError != null || _uploadSuccess != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: _uploadError != null ? Colors.red.shade50 : Colors.green.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _uploadError != null ? Colors.red.shade100 : Colors.green.shade100,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      _uploadError != null ? Icons.error_outline : Icons.check_circle,
                      color: _uploadError != null ? Colors.red : Colors.green,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _uploadError ?? _uploadSuccess ?? '',
                        style: TextStyle(
                          color: _uploadError != null ? Colors.red.shade800 : Colors.green.shade800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () {
                        setState(() {
                          _uploadError = null;
                          _uploadSuccess = null;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ],

            // Stats Cards - FIXED: Now properly expands
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppColors.lightSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      count: _pendingCount,
                      label: 'Pending',
                      color: Colors.amber,
                      isSelected: _filter == 'PENDING',
                      onTap: () => setState(() => _filter = 'PENDING'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _StatCard(
                      count: _approvedCount,
                      label: 'Approved',
                      color: Colors.green,
                      isSelected: _filter == 'APPROVED',
                      onTap: () => setState(() => _filter = 'APPROVED'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _StatCard(
                      count: _rejectedCount,
                      label: 'Rejected',
                      color: Colors.red,
                      isSelected: _filter == 'REJECTED',
                      onTap: () => setState(() => _filter = 'REJECTED'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _StatCard(
                      count: _requests.length,
                      label: 'Total',
                      color: AppColors.primaryBlue,
                      isSelected: _filter == 'ALL',
                      onTap: () => setState(() => _filter = 'ALL'),
                    ),
                  ),
                ],
              ),
            ),

            // Search and Filter Section
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Column(
                children: [
                  // Search Bar
                  Container(
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search,
                          color: AppColors.lightTextSecondary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            onChanged: (value) {
                              setState(() => _searchQuery = value);
                            },
                            decoration: InputDecoration(
                              hintText: 'Search by name, email, or matricule...',
                              hintStyle: TextStyle(
                                color: AppColors.lightTextSecondary,
                              ),
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          IconButton(
                            icon: const Icon(Icons.clear, size: 20),
                            onPressed: () {
                              setState(() => _searchQuery = '');
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Filter Chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FilterChip(
                          label: 'All (${_requests.length})',
                          isSelected: _filter == 'ALL',
                          onTap: () => setState(() => _filter = 'ALL'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Pending (${_pendingCount})',
                          isSelected: _filter == 'PENDING',
                          onTap: () => setState(() => _filter = 'PENDING'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Approved (${_approvedCount})',
                          isSelected: _filter == 'APPROVED',
                          onTap: () => setState(() => _filter = 'APPROVED'),
                        ),
                        const SizedBox(width: 8),
                        _FilterChip(
                          label: 'Rejected (${_rejectedCount})',
                          isSelected: _filter == 'REJECTED',
                          onTap: () => setState(() => _filter = 'REJECTED'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Main Content Area - Requests List
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: _isLoading
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircularProgressIndicator(),
                            SizedBox(height: 16),
                            Text('Loading requests...'),
                          ],
                        ),
                      )
                    : _filteredRequests.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.check_circle_outline_rounded,
                                  size: 80,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No requests found',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.lightTextSecondary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 40),
                                  child: Text(
                                    _searchQuery.isNotEmpty
                                        ? 'No results for "$_searchQuery"'
                                        : _filter != 'ALL'
                                            ? 'No ${_filter.toLowerCase()} requests'
                                            : 'There are no registration requests.',
                                    style: TextStyle(
                                      fontSize: 14,
                                      color: AppColors.lightTextSecondary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                if (!_isLoading)
                                  ElevatedButton.icon(
                                    onPressed: _loadRequests,
                                    icon: const Icon(Icons.refresh),
                                    label: const Text('Refresh'),
                                  ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(8),
                            itemCount: _filteredRequests.length,
                            itemBuilder: (context, index) {
                              final request = _filteredRequests[index];
                              final isExpanded = _requestExpandedState[request['id']] ?? false;
                              return _RequestCard(
                                request: request,
                                isExpanded: isExpanded,
                                onToggleExpand: () => _toggleRequestExpansion(request['id']),
                                onApprove: () => _approveRequest(request['id']),
                                onReject: () => _rejectRequest(request['id']),
                                formatDate: _formatDate,
                                getStatusColor: _getStatusColor,
                                getStatusText: _getStatusText,
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final int count;
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _StatCard({
    required this.count,
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? color.withOpacity(0.1) : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? color : Colors.grey.shade200,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                count.toString(),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: isSelected ? color : AppColors.lightTextSecondary,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlue : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : Colors.grey.shade300,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.lightTextSecondary,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> request;
  final bool isExpanded;
  final VoidCallback onToggleExpand;
  final VoidCallback onApprove;
  final VoidCallback onReject;
  final String Function(String?) formatDate;
  final Color Function(String) getStatusColor;
  final String Function(String) getStatusText;

  const _RequestCard({
    required this.request,
    required this.isExpanded,
    required this.onToggleExpand,
    required this.onApprove,
    required this.onReject,
    required this.formatDate,
    required this.getStatusColor,
    required this.getStatusText,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = getStatusColor(request['status']);
    final statusText = getStatusText(request['status']);
    final isPending = request['status'] == 'PENDING';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: statusColor.withOpacity(0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Compact Header - Always visible
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.05),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Row(
              children: [
                // Status Indicator
                Container(
                  width: 10,
                  height: 10,
                  margin: const EdgeInsets.only(right: 12),
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                  ),
                ),
                
                // Name and Matricule
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${request['first_name']} ${request['last_name']}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Matricule: ${request['matricule']}',
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Status Badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: statusColor.withOpacity(0.3)),
                  ),
                  child: Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: statusColor,
                    ),
                  ),
                ),
                
                const SizedBox(width: 16),
                
                // Eye Icon for Expand/Collapse
                IconButton(
                  onPressed: onToggleExpand,
                  icon: Icon(
                    isExpanded ? Icons.visibility_off : Icons.visibility,
                    color: AppColors.primaryBlue,
                    size: 20,
                  ),
                  tooltip: isExpanded ? 'Hide Details' : 'View Details',
                ),
                
                // Action Buttons for Pending Requests
                if (isPending) ...[
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: onApprove,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.check, size: 16),
                        SizedBox(width: 6),
                        Text('Approve'),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: const BorderSide(color: Colors.red),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.close, size: 16),
                        SizedBox(width: 6),
                        Text('Reject'),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          
          // Expanded Details Section
          if (isExpanded)
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1, color: Colors.grey),
                  const SizedBox(height: 16),
                  
                  // Personal Information Section
                  const Text(
                    'Personal Information',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  Wrap(
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      _InfoItem(
                        icon: Icons.email,
                        label: 'Email',
                        value: request['email'] ?? 'N/A',
                      ),
                      _InfoItem(
                        icon: Icons.phone,
                        label: 'Phone',
                        value: request['phone']?.toString() ?? 'N/A',
                      ),
                      _InfoItem(
                        icon: Icons.person,
                        label: 'Gender',
                        value: request['gender'] == 'M' ? 'Male' : 'Female',
                      ),
                      _InfoItem(
                        icon: Icons.category,
                        label: 'Type',
                        value: request['registration_type'] == 'old' ? 'Old Student' : 'New Student',
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Academic Information Section
                  const Text(
                    'Academic Information',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  Wrap(
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      _InfoItem(
                        icon: Icons.school,
                        label: 'Faculty',
                        value: request['faculty']?['name'] ?? 'Unknown',
                      ),
                      _InfoItem(
                        icon: Icons.business,
                        label: 'Department',
                        value: request['department']?['name'] ?? 'Unknown',
                      ),
                      _InfoItem(
                        icon: Icons.stacked_line_chart,
                        label: 'Level',
                        value: 'Level ${request['level']}',
                      ),
                    ],
                  ),
                  
                  if (request['address'] != null && request['address'].isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const Text(
                      'Address',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      request['address'],
                      style: const TextStyle(fontSize: 14, color: Colors.grey),
                    ),
                  ],
                  
                  const SizedBox(height: 16),
                  Divider(height: 1, color: Colors.grey.shade300),
                  const SizedBox(height: 12),
                  
                  // Submission Date
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Icon(Icons.schedule, size: 14, color: Colors.grey.shade600),
                      const SizedBox(width: 6),
                      Text(
                        'Submitted: ${formatDate(request['submitted_at'])}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _InfoItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoItem({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.grey.shade600),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade600,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(left: 24),
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}