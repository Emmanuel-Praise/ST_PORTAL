// lib/services/media_service.dart - UPDATED VERSION
import 'dart:io';
import 'package:catuc/base_url/base_url.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'api_base_service.dart';

class MediaService extends ApiBaseService {
  static const String _baseUrl = '${BaseUrl.baseUrl}/api/social';

  // ============ UPLOAD SINGLE MEDIA ============
// In lib/services/media_service.dart, update the uploadMedia method:
Future<Map<String, dynamic>> uploadMedia({
  required File file,
  required String mediaType, // 'image' or 'video'
}) async {
  try {
    final headers = await getMultipartHeaders();
    
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/upload-media/'),
    );
    
    request.headers.addAll(headers);
    
    // Add file
    request.files.add(
      await http.MultipartFile.fromPath(
        'file',
        file.path,
        contentType: _getContentType(file),
      ),
    );
    
    // Add type
    request.fields['type'] = mediaType;
    
    print('📤 Uploading $mediaType: ${file.path}');
    print('  Size: ${file.lengthSync()} bytes');
    
    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);
    
    final result = handleResponse(response);
    print('📥 Upload response: $result');
    
    return result;
  } catch (e) {
    print('❌ Error uploading media: $e');
    return {'error': e.toString()};
  }
}


  // ============ UPLOAD MULTIPLE MEDIA ============
  Future<Map<String, dynamic>> uploadMultipleMedia({
    required List<File> files,
    required String mediaType,
  }) async {
    try {
      final headers = await getMultipartHeaders();
      
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/upload-multiple-media/'),
      );
      
      request.headers.addAll(headers);
      
      // Add files
      for (var file in files) {
        request.files.add(
          await http.MultipartFile.fromPath(
            'files',
            file.path,
            contentType: _getContentType(file),
          ),
        );
      }
      
      // Add type
      request.fields['type'] = mediaType;
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      return handleResponse(response);
    } catch (e) {
      print('❌ Error uploading multiple media: $e');
      return {'error': e.toString()};
    }
  }
  
  // ============ UPLOAD PROFILE PICTURE ============
  Future<Map<String, dynamic>> uploadProfilePicture(File imageFile) async {
    try {
      final headers = await getMultipartHeaders();
      
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/upload-profile-picture/'),
      );
      
      request.headers.addAll(headers);
      
      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          imageFile.path,
          contentType: _getContentType(imageFile),
        ),
      );
      
      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      
      return handleResponse(response);
    } catch (e) {
      print('❌ Error uploading profile picture: $e');
      return {'error': e.toString()};
    }
  }
  
  // Helper method to get content type
  MediaType? _getContentType(File file) {
    final extension = file.path.split('.').last.toLowerCase();
    switch (extension) {
      case 'jpg':
      case 'jpeg':
        return MediaType('image', 'jpeg');
      case 'png':
        return MediaType('image', 'png');
      case 'gif':
        return MediaType('image', 'gif');
      case 'mp4':
        return MediaType('video', 'mp4');
      case 'mov':
        return MediaType('video', 'quicktime');
      case 'avi':
        return MediaType('video', 'x-msvideo');
      case 'mkv':
        return MediaType('video', 'x-matroska');
      default:
        return null;
    }
  }
}