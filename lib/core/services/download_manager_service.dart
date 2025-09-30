import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/video_resolution_data.dart';

/// Enhanced download manager for Instagram media with quality selection
/// Similar to popular video downloader apps on Play Store
class DownloadManagerService {
  static const String _userAgent = 'Mozilla/5.0 (Linux; Android 12; SM-G973F) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36';

  /// Show video download options with quality selection
  Future<void> showVideoDownloadOptions({
    required String mediaUrl,
    required List<VideoResolutionData> availableResolutions,
    required Function(String url, String quality) onDownloadStart,
  }) async {
    debugPrint('🎯 Showing video download options');
    debugPrint('📊 Available resolutions: ${availableResolutions.length}');
    
    // This will be implemented in the UI components module
    // For now, just download the default quality
    if (availableResolutions.isNotEmpty) {
      final bestQuality = _getBestQuality(availableResolutions);
      debugPrint('🎯 Selected best quality: ${bestQuality.quality}');
      onDownloadStart(bestQuality.url, bestQuality.quality);
    } else {
      debugPrint('🎯 No resolutions available, using default URL');
      onDownloadStart(mediaUrl, 'Default');
    }
  }

  /// Get the best available quality (highest resolution)
  VideoResolutionData _getBestQuality(List<VideoResolutionData> resolutions) {
    resolutions.sort((a, b) => b.height.compareTo(a.height));
    return resolutions.first;
  }

  /// Download video with specified quality
  Future<void> downloadVideo(String videoUrl, {String quality = 'Default'}) async {
    try {
      debugPrint('🎬 Starting video download: $quality');
      debugPrint('🔗 Video URL: ${videoUrl.length > 100 ? '${videoUrl.substring(0, 100)}...' : videoUrl}');
      debugPrint('🎯 ========== FINAL DOWNLOAD URL ==========');
      debugPrint('📥 DOWNLOADING: $videoUrl');
      debugPrint('🎯 ==========================================');
      
      // Request storage permission
      debugPrint('🔐 Checking storage permissions...');
      if (!await _requestStoragePermission()) {
        debugPrint('⚠️ Storage permission denied, using app directory');
        // Don't throw error, continue with app directory
      }

      // Get download directory
      debugPrint('📁 Getting download directory...');
      final directory = await _getDownloadDirectory();
      final fileName = 'Instagram_Video_${DateTime.now().millisecondsSinceEpoch}.mp4';
      final filePath = '${directory.path}/$fileName';

      debugPrint('📁 Download path: $filePath');
      debugPrint('📊 Starting HTTP request...');

      // Download the video
      debugPrint('🌐 Making HTTP GET request...');
      final response = await http.get(
        Uri.parse(videoUrl),
        headers: {
          'User-Agent': _userAgent,
          'Accept': 'video/mp4,video/*;q=0.9,*/*;q=0.8',
          'Accept-Language': 'en-US,en;q=0.5',
          'Accept-Encoding': 'identity',
          'Connection': 'keep-alive',
          'Upgrade-Insecure-Requests': '1',
        },
      );

      debugPrint('📡 HTTP Response: ${response.statusCode}');
      debugPrint('📊 Content-Length: ${response.headers['content-length']}');
      debugPrint('📝 Content-Type: ${response.headers['content-type']}');

      if (response.statusCode == 200) {
        debugPrint('✅ HTTP request successful, writing file...');
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);
        
        debugPrint('✅ Video downloaded successfully');
        debugPrint('📍 Saved to: $filePath');
        debugPrint('💾 File size: ${(response.bodyBytes.length / (1024 * 1024)).toStringAsFixed(2)} MB');
        
        // Verify file exists
        if (await file.exists()) {
          debugPrint('✅ File verification: EXISTS');
          final stat = await file.stat();
          debugPrint('📊 File stats: ${stat.size} bytes');
        } else {
          debugPrint('❌ File verification: MISSING');
        }
      } else {
        debugPrint('❌ HTTP Error: ${response.statusCode} ${response.reasonPhrase}');
        debugPrint('📄 Response body: ${response.body.substring(0, response.body.length > 500 ? 500 : response.body.length)}');
        throw Exception('Failed to download video: HTTP ${response.statusCode} - ${response.reasonPhrase}');
      }
    } catch (e) {
      debugPrint('❌ Video download failed: $e');
      rethrow;
    }
  }

  /// Download image
  Future<void> downloadImage(String imageUrl) async {
    try {
      debugPrint('🖼️ Starting image download');
      
      // Request storage permission
      if (!await _requestStoragePermission()) {
        throw Exception('Storage permission required for downloads');
      }

      // Get download directory
      final directory = await _getDownloadDirectory();
      final fileName = 'Instagram_Image_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final filePath = '${directory.path}/$fileName';

      debugPrint('📁 Download path: $filePath');

      // Download the image
      final response = await http.get(
        Uri.parse(imageUrl),
        headers: {
          'User-Agent': _userAgent,
          'Accept': 'image/webp,image/apng,image/*,*/*;q=0.8',
          'Accept-Language': 'en-US,en;q=0.5',
          'Connection': 'keep-alive',
        },
      );

      if (response.statusCode == 200) {
        final file = File(filePath);
        await file.writeAsBytes(response.bodyBytes);
        
        debugPrint('✅ Image downloaded successfully');
        debugPrint('📍 Saved to: $filePath');
        debugPrint('💾 File size: ${(response.bodyBytes.length / (1024)).toStringAsFixed(2)} KB');
      } else {
        throw Exception('Failed to download image: HTTP ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('❌ Image download failed: $e');
      rethrow;
    }
  }

  /// Request storage permission
  Future<bool> _requestStoragePermission() async {
    try {
      debugPrint('🔐 Requesting storage permission...');
      
      if (Platform.isAndroid) {
        // Simplified permission handling to avoid DeviceInfo dependency issues
        debugPrint('📱 Android detected - requesting storage permission');
        
        // Try MANAGE_EXTERNAL_STORAGE first (for Android 11+)
        var status = await Permission.manageExternalStorage.status;
        debugPrint('🔍 MANAGE_EXTERNAL_STORAGE status: $status');
        
        if (!status.isGranted) {
          debugPrint('🔒 Requesting MANAGE_EXTERNAL_STORAGE permission...');
          status = await Permission.manageExternalStorage.request();
          debugPrint('📋 MANAGE_EXTERNAL_STORAGE result: $status');
        }
        
        if (status.isGranted) {
          debugPrint('✅ MANAGE_EXTERNAL_STORAGE granted');
          return true;
        }
        
        // Fallback to regular storage permission
        debugPrint('🔄 Fallback to regular storage permission...');
        var storageStatus = await Permission.storage.status;
        debugPrint('🔍 Storage permission status: $storageStatus');
        
        if (!storageStatus.isGranted) {
          debugPrint('🔒 Requesting storage permission...');
          storageStatus = await Permission.storage.request();
          debugPrint('📋 Storage permission result: $storageStatus');
        }
        
        return storageStatus.isGranted;
      } else if (Platform.isIOS) {
        debugPrint('🍎 iOS detected - requesting photos permission');
        var status = await Permission.photos.status;
        if (!status.isGranted) {
          status = await Permission.photos.request();
        }
        debugPrint('📋 iOS photos permission result: $status');
        return status.isGranted;
      }
      
      debugPrint('✅ Platform does not require storage permission');
      return true;
    } catch (e) {
      debugPrint('❌ Permission request failed: $e');
      debugPrint('🔄 Continuing without permission (will use app directory)');
      return false; // Continue without permission, use app directory
    }
  }

  /// Get appropriate download directory
  Future<Directory> _getDownloadDirectory() async {
    try {
      if (Platform.isAndroid) {
        // Try to get the Downloads directory
        final directories = [
          '/storage/emulated/0/Download/InstagramDownloader',
          '/storage/emulated/0/Download',
          '/sdcard/Download/InstagramDownloader',
          '/sdcard/Download',
        ];

        for (String dirPath in directories) {
          try {
            final dir = Directory(dirPath);
            if (await dir.exists() || await dir.create(recursive: true).then((_) => true)) {
              return dir;
            }
          } catch (e) {
            continue;
          }
        }

        // Fallback to app's documents directory
        return await getApplicationDocumentsDirectory();
      } else if (Platform.isIOS) {
        // iOS - Use documents directory
        return await getApplicationDocumentsDirectory();
      } else {
        // Other platforms
        return await getApplicationDocumentsDirectory();
      }
    } catch (e) {
      debugPrint('❌ Error getting download directory: $e');
      return await getApplicationDocumentsDirectory();
    }
  }

  /// Extract video URL from Instagram share link (backup method)
  Future<String?> extractVideoUrlFromShareLink(String shareLink) async {
    try {
      debugPrint('🔍 Extracting video URL from share link: $shareLink');

      final response = await http.get(
        Uri.parse(shareLink),
        headers: {
          'User-Agent': _userAgent,
          'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8',
          'Accept-Language': 'en-US,en;q=0.5',
          'Accept-Encoding': 'gzip, deflate',
          'Connection': 'keep-alive',
          'Upgrade-Insecure-Requests': '1',
        },
      );

      if (response.statusCode == 200) {
        final html = response.body;
        
        // Look for video URL patterns in the HTML
        final videoUrlPatterns = [
          RegExp(r'"video_url":"([^"]+)"'),
          RegExp(r'<meta property="og:video" content="([^"]+)"'),
          RegExp(r'<meta property="og:video:secure_url" content="([^"]+)"'),
          RegExp(r'"src":"([^"]*\.mp4[^"]*)"'),
          RegExp(r'videoUrl":"([^"]+)"'),
        ];

        for (RegExp pattern in videoUrlPatterns) {
          final match = pattern.firstMatch(html);
          if (match != null) {
            String videoUrl = match.group(1)!;
            // Decode escaped characters
            videoUrl = videoUrl.replaceAll(r'\u0026', '&');
            videoUrl = videoUrl.replaceAll(r'\\/', '/');
            
            if (videoUrl.contains('.mp4') || videoUrl.contains('video')) {
              debugPrint('✅ Video URL extracted: ${videoUrl.substring(0, 100)}...');
              return videoUrl;
            }
          }
        }
      }

      throw Exception('Could not extract video URL');
    } catch (e) {
      debugPrint('❌ Error extracting video URL: $e');
      return null;
    }
  }

  /// Dispose of resources
  void dispose() {
    // Clean up any ongoing downloads or resources
    debugPrint('🧹 DownloadManagerService disposed');
  }
}

// DeviceInfo classes removed - using simplified permission handling instead