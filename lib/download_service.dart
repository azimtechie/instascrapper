import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class DownloadService {
  /// Downloads video from Instagram share link
  Future<void> downloadVideo(String shareLink) async {
    try {
      print('🎬 Starting video download process for: $shareLink');
      
      // Request storage permission
      if (!await _requestStoragePermission()) {
        print('⚠️ Storage permission denied, but continuing with app directory...');
      }
      
      // Try multiple methods to get the video URL
      String? videoUrl = await _extractVideoUrlMultipleMethods(shareLink);
      
      if (videoUrl == null || videoUrl.isEmpty) {
        throw Exception('Could not extract video URL from Instagram link');
      }
      
      print('🔗 Video URL extracted: ${videoUrl.substring(0, 100)}...');
      
      // Download the video file
      String filePath = await _downloadVideoFile(videoUrl);
      
      print('✅ Video downloaded successfully to: $filePath');
      
      // Show success notification
      await _showSuccessMessage(filePath);
      
    } catch (e) {
      print('❌ Download failed: $e');
      await _showErrorMessage(e.toString());
      rethrow; // Re-throw so the UI can handle it properly
    }
  }
  
  /// Tries multiple methods to extract video URL
  Future<String?> _extractVideoUrlMultipleMethods(String shareLink) async {
    print('🔍 Trying multiple extraction methods for: $shareLink');
    
    // Method 1: Try mobile user agent HTML scraping
    try {
      print('🔍 Trying Method 1: Mobile user agent...');
      String? url = await _extractVideoUrlMobile(shareLink);
      if (url != null && url.isNotEmpty && url.contains('.mp4')) {
        print('✅ Method 1 (Mobile) succeeded');
        return url;
      }
    } catch (e) {
      print('⚠️ Method 1 failed: $e');
    }
    
    // Method 2: Try desktop user agent
    try {
      print('🔍 Trying Method 2: Desktop user agent...');
      String? url = await _extractVideoUrlDesktop(shareLink);
      if (url != null && url.isNotEmpty && url.contains('.mp4')) {
        print('✅ Method 2 (Desktop) succeeded');
        return url;
      }
    } catch (e) {
      print('⚠️ Method 2 failed: $e');
    }
    
    // Method 3: Try with additional headers and patterns
    try {
      print('🔍 Trying Method 3: Enhanced extraction...');
      String? url = await _extractVideoUrlEnhanced(shareLink);
      if (url != null && url.isNotEmpty && url.contains('.mp4')) {
        print('✅ Method 3 (Enhanced) succeeded');
        return url;
      }
    } catch (e) {
      print('⚠️ Method 3 failed: $e');
    }
    
    print('❌ All extraction methods failed');
    return null;
  }
  
  /// Mobile user agent extraction
  Future<String?> _extractVideoUrlMobile(String shareLink) async {
    String cleanUrl = _cleanInstagramUrl(shareLink);
    print('🧹 Mobile extraction for: $cleanUrl');
    
    final response = await http.get(
      Uri.parse(cleanUrl),
      headers: {
        'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 16_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/16.0 Mobile/15E148 Safari/604.1',
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
        'Accept-Language': 'en-US,en;q=0.9',
        'Accept-Encoding': 'gzip, deflate, br',
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
        'Sec-Fetch-Dest': 'document',
        'Sec-Fetch-Mode': 'navigate',
        'Sec-Fetch-Site': 'none',
      },
    );
    
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    
    String htmlContent = response.body;
    print('📄 Mobile HTML length: ${htmlContent.length}');
    
    return _extractVideoFromHtml(htmlContent, 'Mobile');
  }
  
  /// Desktop user agent extraction
  Future<String?> _extractVideoUrlDesktop(String shareLink) async {
    String cleanUrl = _cleanInstagramUrl(shareLink);
    print('🧹 Desktop extraction for: $cleanUrl');
    
    final response = await http.get(
      Uri.parse(cleanUrl),
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/avif,image/webp,image/apng,*/*;q=0.8',
        'Accept-Language': 'en-US,en;q=0.9',
        'Accept-Encoding': 'gzip, deflate, br',
        'Cache-Control': 'no-cache',
        'Pragma': 'no-cache',
        'Sec-Ch-Ua': '"Not_A Brand";v="8", "Chromium";v="120", "Google Chrome";v="120"',
        'Sec-Ch-Ua-Mobile': '?0',
        'Sec-Ch-Ua-Platform': '"Windows"',
        'Sec-Fetch-Dest': 'document',
        'Sec-Fetch-Mode': 'navigate',
        'Sec-Fetch-Site': 'none',
        'Sec-Fetch-User': '?1',
        'Upgrade-Insecure-Requests': '1',
      },
    );
    
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    
    String htmlContent = response.body;
    print('📄 Desktop HTML length: ${htmlContent.length}');
    
    return _extractVideoFromHtml(htmlContent, 'Desktop');
  }
  
  /// Enhanced extraction with additional patterns
  Future<String?> _extractVideoUrlEnhanced(String shareLink) async {
    String cleanUrl = _cleanInstagramUrl(shareLink);
    print('🧹 Enhanced extraction for: $cleanUrl');
    
    // Try with a bot user agent that might get different content
    final response = await http.get(
      Uri.parse(cleanUrl),
      headers: {
        'User-Agent': 'facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)',
        'Accept': '*/*',
        'Accept-Language': 'en-US,en;q=0.5',
        'Accept-Encoding': 'gzip, deflate',
        'Connection': 'keep-alive',
      },
    );
    
    if (response.statusCode != 200) {
      throw Exception('HTTP ${response.statusCode}');
    }
    
    String htmlContent = response.body;
    print('📄 Enhanced HTML length: ${htmlContent.length}');
    
    return _extractVideoFromHtml(htmlContent, 'Enhanced');
  }
  
  /// Extract video URL from HTML content using comprehensive patterns
  String? _extractVideoFromHtml(String htmlContent, String method) {
    print('🔍 $method: Searching for video URLs in HTML...');
    print('📄 $method: HTML sample (first 500 chars): ${htmlContent.substring(0, htmlContent.length > 500 ? 500 : htmlContent.length)}');
    
    // First, let's check if this is actually Instagram content
    if (!htmlContent.contains('instagram') && !htmlContent.contains('Instagram')) {
      print('⚠️ $method: This doesn\'t appear to be Instagram content');
      return null;
    }
    
    // Look for JavaScript objects that might contain video data
    List<String> jsPatterns = [
      r'window\._sharedData\s*=\s*({.*?});',
      r'window\.__additionalDataLoaded\s*\(\s*"[^"]*"\s*,\s*({.*?})\s*\)',
      r'"VideoList":\s*(\[.*?\])',
      r'"video":\s*({.*?})',
    ];
    
    for (String jsPattern in jsPatterns) {
      try {
        RegExp regex = RegExp(jsPattern, dotAll: true);
        Match? match = regex.firstMatch(htmlContent);
        
        if (match != null) {
          String jsonStr = match.group(1)!;
          print('🔍 $method: Found potential JSON data, length: ${jsonStr.length}');
          
          // Try to extract video URLs from the JSON
          String? videoUrl = _extractVideoFromJson(jsonStr, method);
          if (videoUrl != null) {
            return videoUrl;
          }
        }
      } catch (e) {
        print('⚠️ $method: Error parsing JS pattern: $e');
        continue;
      }
    }
    
    // Comprehensive list of patterns to try
    List<String> patterns = [
      // Instagram specific patterns - updated for 2025
      r'"video_url":"([^"]+)"',
      r'"videoUrl":"([^"]+)"',
      r'"video_url_original":"([^"]+)"',
      r'"playback_url":"([^"]+)"',
      r'"src":"([^"]+\.mp4[^"]*)"',
      r'"video_versions":\[{"url":"([^"]+)"',
      r'"dash_manifest":"([^"]+)"',
      r'"video_codec":"[^"]*","url":"([^"]+)"',
      
      // Open Graph and Twitter meta tags
      r'<meta\s+property="og:video:url"\s+content="([^"]+)"',
      r'<meta\s+property="og:video"\s+content="([^"]+)"',
      r'<meta\s+property="og:video:secure_url"\s+content="([^"]+)"',
      r'<meta\s+name="twitter:player:stream"\s+content="([^"]+)"',
      r'<meta\s+name="twitter:player"\s+content="([^"]+)"',
      
      // Schema.org JSON-LD
      r'"contentUrl":\s*"([^"]+\.mp4[^"]*)"',
      r'"embedUrl":\s*"([^"]+)"',
      r'"url":\s*"([^"]+\.mp4[^"]*)"',
      
      // General video patterns
      r'video[_-]?url["\s]*[:=]["\s]*"([^"]+\.mp4[^"]*)"',
      r'playback[_-]?url["\s]*[:=]["\s]*"([^"]+)"',
      r'mp4[_-]?url["\s]*[:=]["\s]*"([^"]+)"',
      
      // Encoded patterns
      r'video_url&quot;:&quot;([^&]+\.mp4[^&]*)&quot;',
      r'videoUrl&quot;:&quot;([^&]+\.mp4[^&]*)&quot;',
    ];
    
    for (String pattern in patterns) {
      try {
        RegExp regex = RegExp(pattern, caseSensitive: false, dotAll: true);
        Iterable<Match> matches = regex.allMatches(htmlContent);
        
        for (Match match in matches) {
          String videoUrl = match.group(1)!;
          videoUrl = _decodeVideoUrl(videoUrl);
          
          print('🔍 $method: Testing URL from pattern "$pattern": ${videoUrl.substring(0, videoUrl.length > 100 ? 100 : videoUrl.length)}...');
          
          // Validate the URL more thoroughly
          if (_isValidVideoUrl(videoUrl)) {
            print('✅ $method: Valid video URL found with pattern: $pattern');
            print('🔗 $method: URL: ${videoUrl.substring(0, 100)}...');
            return videoUrl;
          }
        }
      } catch (e) {
        print('⚠️ $method: Error with pattern "$pattern": $e');
        continue;
      }
    }
    
    // Last resort: Look for any MP4 URLs in the content
    print('🔍 $method: Trying fallback MP4 search...');
    RegExp mp4Regex = RegExp(r'https?://[^\s"<>\\`\[\]{}|^]+\.mp4[^\s"<>\\`\[\]{}|^]*', caseSensitive: false);
    Iterable<Match> mp4Matches = mp4Regex.allMatches(htmlContent);
    
    List<String> foundUrls = [];
    for (Match match in mp4Matches) {
      String url = match.group(0)!;
      url = _decodeVideoUrl(url);
      foundUrls.add(url);
      
      if (_isValidVideoUrl(url)) {
        print('✅ $method: Fallback MP4 URL found: ${url.substring(0, 100)}...');
        return url;
      }
    }
    
    print('📋 $method: Found ${foundUrls.length} MP4 URLs but none were valid Instagram URLs');
    for (int i = 0; i < foundUrls.length && i < 3; i++) {
      print('   - ${foundUrls[i].substring(0, foundUrls[i].length > 150 ? 150 : foundUrls[i].length)}...');
    }
    
    print('❌ $method: No valid video URL found');
    return null;
  }
  
  /// Extract video URL from JSON data
  String? _extractVideoFromJson(String jsonStr, String method) {
    try {
      // Clean up the JSON string
      jsonStr = jsonStr.replaceAll(RegExp(r',\s*}'), '}').replaceAll(RegExp(r',\s*]'), ']');
      
      Map<String, dynamic> data = json.decode(jsonStr);
      
      // Recursive function to search for video URLs in nested JSON
      String? findVideoUrl(dynamic obj, [String path = '']) {
        if (obj is Map) {
          for (String key in obj.keys) {
            String currentPath = path.isEmpty ? key : '$path.$key';
            
            if (key.toLowerCase().contains('video') || 
                key.toLowerCase().contains('playback') ||
                key.toLowerCase().contains('url')) {
              
              dynamic value = obj[key];
              if (value is String && _isValidVideoUrl(value)) {
                print('✅ $method: Found video URL in JSON at path: $currentPath');
                return value;
              }
              
              if (value is List) {
                for (int i = 0; i < value.length; i++) {
                  String? result = findVideoUrl(value[i], '$currentPath[$i]');
                  if (result != null) return result;
                }
              }
              
              if (value is Map) {
                String? result = findVideoUrl(value, currentPath);
                if (result != null) return result;
              }
            }
            
            String? result = findVideoUrl(obj[key], currentPath);
            if (result != null) return result;
          }
        } else if (obj is List) {
          for (int i = 0; i < obj.length; i++) {
            String? result = findVideoUrl(obj[i], '$path[$i]');
            if (result != null) return result;
          }
        }
        
        return null;
      }
      
      return findVideoUrl(data);
      
    } catch (e) {
      print('⚠️ $method: Error parsing JSON: $e');
      return null;
    }
  }
  
  /// Check if a URL is a valid Instagram video URL
  bool _isValidVideoUrl(String url) {
    if (!url.startsWith('http')) return false;
    if (!url.contains('.mp4')) return false;
    
    // Check if it's from Instagram's CDN domains
    List<String> validDomains = [
      'instagram',
      'fbcdn',
      'cdninstagram',
      'scontent',
      'video',
    ];
    
    bool hasValidDomain = validDomains.any((domain) => url.toLowerCase().contains(domain));
    
    if (hasValidDomain) {
      print('✅ Valid Instagram video URL detected');
      return true;
    }
    
    print('⚠️ URL rejected - not from Instagram CDN: ${url.substring(0, 100)}...');
    return false;
  }
  
  /// Decodes video URL from various encodings
  String _decodeVideoUrl(String url) {
    // Decode common escape sequences
    url = url.replaceAll(r'\u0026', '&')
           .replaceAll(r'\/\/', '//')
           .replaceAll(r'\/', '/')
           .replaceAll('&amp;', '&')
           .replaceAll('&#x2F;', '/')
           .replaceAll('\\', '')
           .replaceAllMapped(RegExp(r'\\u([0-9a-fA-F]{4})'), (match) {
             return String.fromCharCode(int.parse(match.group(1)!, radix: 16));
           });
    
    return url;
  }
  
  /// Cleans Instagram URL to standard format
  String _cleanInstagramUrl(String url) {
    // Remove tracking parameters and ensure proper format
    url = url.split('?')[0]; // Remove query parameters
    
    if (!url.startsWith('http')) {
      if (url.startsWith('instagram.com')) {
        url = 'https://$url';
      } else {
        url = 'https://instagram.com${url.startsWith('/') ? url : '/' + url}';
      }
    }
    
    // Convert to standard Instagram URL format
    if (url.contains('/reel/') || url.contains('/p/') || url.contains('/tv/')) {
      return url;
    }
    
    return url;
  }
  
  /// Downloads video file from URL
  Future<String> _downloadVideoFile(String videoUrl) async {
    try {
      print('⬬ Starting file download from: $videoUrl');
      
      // Make request to download video
      final response = await http.get(
        Uri.parse(videoUrl),
        headers: {
          'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 14_6 like Mac OS X) AppleWebKit/605.1.15',
          'Accept': '*/*',
          'Connection': 'keep-alive',
        },
      );
      
      if (response.statusCode != 200) {
        throw Exception('Failed to download video: ${response.statusCode}');
      }
      
      Uint8List videoBytes = response.bodyBytes;
      print('📦 Downloaded ${videoBytes.length} bytes');
      
      // Get download directory
      Directory? downloadDir = await _getDownloadDirectory();
      if (downloadDir == null) {
        throw Exception('Could not access download directory');
      }
      
      // Generate filename
      String timestamp = DateTime.now().millisecondsSinceEpoch.toString();
      String fileName = 'instagram_video_$timestamp.mp4';
      String filePath = '${downloadDir.path}/$fileName';
      
      // Save file
      File file = File(filePath);
      await file.writeAsBytes(videoBytes);
      
      print('💾 Video saved to: $filePath');
      return filePath;
      
    } catch (e) {
      print('❌ Error downloading file: $e');
      rethrow;
    }
  }
  
  /// Gets appropriate download directory
  Future<Directory?> _getDownloadDirectory() async {
    try {
      if (Platform.isAndroid) {
        // Try app's external files directory first (no permission needed)
        Directory? externalDir = await getExternalStorageDirectory();
        if (externalDir != null) {
          Directory downloadFolder = Directory('${externalDir.path}/Downloads');
          if (!await downloadFolder.exists()) {
            await downloadFolder.create(recursive: true);
          }
          return downloadFolder;
        }
        
        // Try public Downloads directory (needs permission)
        try {
          Directory? downloadsDir = Directory('/storage/emulated/0/Download');
          if (await downloadsDir.exists()) {
            // Test if we can write to it
            String testFile = '${downloadsDir.path}/.test_write';
            File test = File(testFile);
            await test.writeAsString('test');
            await test.delete();
            return downloadsDir;
          }
        } catch (e) {
          print('⚠️ Cannot write to public Downloads directory: $e');
        }
        
        // Fallback to app documents directory
        return await getApplicationDocumentsDirectory();
        
      } else if (Platform.isIOS) {
        // For iOS, use documents directory
        return await getApplicationDocumentsDirectory();
      }
      
      // Fallback to app directory
      return await getApplicationDocumentsDirectory();
      
    } catch (e) {
      print('❌ Error getting download directory: $e');
      // Ultimate fallback
      try {
        return await getApplicationDocumentsDirectory();
      } catch (e2) {
        print('❌ Even app directory failed: $e2');
        return null;
      }
    }
  }
  
  /// Requests storage permission
  Future<bool> _requestStoragePermission() async {
    try {
      if (Platform.isAndroid) {
        // For Android 11+ (API 30+), we need different permissions
        if (await Permission.photos.isDenied) {
          await Permission.photos.request();
        }
        
        if (await Permission.videos.isDenied) {
          await Permission.videos.request();
        }
        
        // Check if we have media permissions (Android 11+)
        var photosStatus = await Permission.photos.status;
        var videosStatus = await Permission.videos.status;
        
        if (photosStatus.isGranted && videosStatus.isGranted) {
          return true;
        }
        
        // Fallback to storage permission for older Android versions
        var storageStatus = await Permission.storage.status;
        if (!storageStatus.isGranted) {
          storageStatus = await Permission.storage.request();
        }
        
        // Also try external storage permission
        var externalStorageStatus = await Permission.manageExternalStorage.status;
        if (!externalStorageStatus.isGranted) {
          externalStorageStatus = await Permission.manageExternalStorage.request();
        }
        
        return storageStatus.isGranted || externalStorageStatus.isGranted || 
               (photosStatus.isGranted && videosStatus.isGranted);
      }
      return true; // iOS doesn't need explicit storage permission for app directory
    } catch (e) {
      print('❌ Error requesting permission: $e');
      // Even if permission request fails, try to continue - maybe we can save to app directory
      return true;
    }
  }
  
  /// Shows success message
  Future<void> _showSuccessMessage(String filePath) async {
    // This would typically show a notification or success dialog
    print('🎉 SUCCESS! Video downloaded to: $filePath');
  }
  
  /// Shows error message
  Future<void> _showErrorMessage(String errorMessage) async {
    // This would typically show an error notification or dialog
    print('❌ ERROR: $errorMessage');
  }
}