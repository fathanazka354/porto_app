import 'dart:io';
import 'package:http/http.dart' as http;

class NetworkHelper {
  static Future<bool> hasInternetConnection() async {
    try {
      // Test multiple endpoints
      final List<String> testUrls = [
        'google.com',
        'cloudflare.com',
        '8.8.8.8'
      ];
      
      for (String url in testUrls) {
        try {
          final result = await InternetAddress.lookup(url)
              .timeout(const Duration(seconds: 5));
          if (result.isNotEmpty && result[0].rawAddress.isNotEmpty) {
            return true;
          }
        } catch (e) {
          continue;
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<bool> canReachUrl(String url) async {
    try {
      final response = await http.head(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      return response.statusCode >= 200 && response.statusCode < 400;
    } catch (e) {
      print('Cannot reach URL $url: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>> checkConnectivity() async {
    final hasInternet = await hasInternetConnection();
    
    if (!hasInternet) {
      return {
        'hasConnection': false,
        'message': 'Tidak ada koneksi internet',
        'canProceed': false,
      };
    }

    return {
      'hasConnection': true,
      'message': 'Koneksi internet tersedia',
      'canProceed': true,
    };
  }
}
