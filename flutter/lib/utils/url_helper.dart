// lib/utils/url_helper.dart
import 'package:catuc/base_url/base_url.dart';

class UrlHelper {
  static String getFullImageUrl(String? url) {
    if (url == null || url.isEmpty) return '';
    
    // If it's already a full URL, return as is
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return url;
    }
    
    // If it's a relative path starting with /, construct full URL
    if (url.startsWith('/')) {
      return '${BaseUrl.baseUrl}$url';
    }
    
    // If it's just a path without starting /, add it
    return '${BaseUrl.baseUrl}/$url';
  }
  
  static String getApiUrl(String endpoint) {
    // Remove leading slash if present
    if (endpoint.startsWith('/')) {
      endpoint = endpoint.substring(1);
    }
    return '${BaseUrl.baseUrl}/api/$endpoint';
  }
}