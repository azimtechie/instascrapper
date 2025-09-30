import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../models/video_resolution_data.dart';

/// Service for intercepting Instagram media URLs from network requests
/// This is the core of the direct download method - no share button clicking needed
class ResourceInterceptorService {
  // Callbacks for different media types
  Function(String assetId, String url)? onVideoDetected;
  Function(String assetId, String url)? onAudioDetected;
  Function(String assetId, VideoResolutionData resolution)? onResolutionDetected;

  /// Main method to process Instagram resources
  Future<void> processInstagramResource({
    required InAppWebViewController controller,
    required LoadedResource resource,
    required Map<String, String> audioMap,
    required Map<String, String> videoMap,
    required Map<String, List<VideoResolutionData>> resolutionMap,
  }) async {
    final cleanUrl = resource.url.toString();
    final url = cleanUrl.replaceAll(RegExp(r'&bytestart=\d+&byteend=\d+'), '');

    // Only process video/audio URLs, skip other resources
    if (!_isVideoOrAudioUrl(url)) {
      return;
    }

    // Debug: Print video/audio URLs only
    debugPrint("🔍 Media resource: ${url.length > 150 ? '${url.substring(0, 150)}...' : url}");

    final assetId = _extractAssetId(url);
    if (assetId == null || assetId.isEmpty) {
      debugPrint("⚠️ Could not extract asset ID from URL");
      return;
    }

    final isAudioStream = _isAudioUrl(url);
    debugPrint("🎯 Stream detected | assetId: $assetId | isAudio: $isAudioStream");

    if (isAudioStream) {
      if (!audioMap.containsKey(assetId)) {
        audioMap[assetId] = url;
        debugPrint("🎧 Audio stream stored: $assetId");
        onAudioDetected?.call(assetId, url);
      }
      return;
    }

    // Process video stream with better quality detection
    final resolution = await _getVideoResolution(url, assetId);

    if (!resolutionMap.containsKey(assetId)) {
      resolutionMap[assetId] = [];
    }

    bool exists = resolutionMap[assetId]!.any((data) =>
        data.quality == resolution.quality && data.height == resolution.height);

    if (!exists) {
      resolutionMap[assetId]!.add(resolution);
      debugPrint("📏 Resolution added - $assetId: ${resolution.quality} (${resolution.height}px)");
      onResolutionDetected?.call(assetId, resolution);
    }

    // Store the video URL and notify JavaScript
    if (!videoMap.containsKey(assetId)) {
      videoMap[assetId] = url;
      debugPrint("🎥 Video URL stored: $assetId");
      onVideoDetected?.call(assetId, url);

      // Create multiple ID variations to match with JavaScript
      final alternativeIds = _generateAlternativeIds(url, assetId);
      
      for (String id in alternativeIds) {
        await controller.evaluateJavascript(source: """
          window.storeIgVideoUrlFromFlutter('$url','$id');
        """);
      }
    }
  }

  /// Extract asset ID from Instagram URL
  String? _extractAssetId(String url) {
    try {
      // Instagram video URLs contain unique identifiers
      final uri = Uri.parse(url);
      
      // Method 1: Extract from path segments
      final pathSegments = uri.pathSegments;
      for (String segment in pathSegments) {
        if (segment.length > 10 && segment.contains(RegExp(r'^[a-zA-Z0-9_-]+$'))) {
          return segment;
        }
      }

      // Method 2: Extract from query parameters
      final queryParams = uri.queryParameters;
      if (queryParams.containsKey('efg')) {
        return queryParams['efg'];
      }

      // Method 3: Use host + path combination as fallback
      return '${uri.host}_${uri.path}'.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    } catch (e) {
      debugPrint('❌ Error extracting asset ID: $e');
      return null;
    }
  }

  /// Check if URL is a video or audio stream (filter out other resources)
  bool _isVideoOrAudioUrl(String url) {
    return (url.contains("instagram.com") || url.contains("cdninstagram.com") || url.contains("fbcdn.net")) &&
           (url.contains('.mp4') || 
            url.contains('.m4a') || 
            url.contains('.mp3') ||
            url.contains('video/') ||
            url.contains('audio/') ||
            url.contains('bytestart=') || // Instagram video segments
            url.contains('range=') ||
            url.endsWith('.mp4') ||
            url.endsWith('.m4a'));
  }

  /// Check if URL is specifically an audio stream
  bool _isAudioUrl(String url) {
    return url.contains('audio') || 
           url.contains('.m4a') || 
           url.contains('.mp3') ||
           url.contains('audio/') ||
           (url.contains('range=') && url.contains('audio'));
  }

  /// Generate alternative ID variations to match with JavaScript video elements
  List<String> _generateAlternativeIds(String url, String assetId) {
    List<String> ids = [assetId];
    
    try {
      final uri = Uri.parse(url);
      
      // Add different variations of IDs
      // 1. Hash of the URL
      final urlHash = url.hashCode.abs().toString();
      ids.add(urlHash);
      
      // 2. Hash of just the path
      final pathHash = uri.path.hashCode.abs().toString();
      ids.add(pathHash);
      
      // 3. Extract any numeric IDs from the URL
      final numericRegex = RegExp(r'\d{10,}'); // Look for long numeric sequences
      final matches = numericRegex.allMatches(url);
      for (var match in matches) {
        ids.add(match.group(0)!);
      }
      
      // 4. Create ID from filename if exists
      final pathSegments = uri.pathSegments;
      if (pathSegments.isNotEmpty) {
        final lastSegment = pathSegments.last;
        if (lastSegment.contains('.')) {
          final nameWithoutExt = lastSegment.split('.').first;
          if (nameWithoutExt.length > 5) {
            ids.add(nameWithoutExt);
          }
        }
      }
      
      debugPrint("🔑 Generated IDs for URL: ${ids.join(', ')}");
    } catch (e) {
      debugPrint("⚠️ Error generating alternative IDs: $e");
    }
    
    return ids.toSet().toList(); // Remove duplicates
  }

  /// Determine video resolution from URL and content
  Future<VideoResolutionData> _getVideoResolution(String url, String assetId) async {
    try {
      // Try to extract resolution from URL content

      int height = 720; // default
      int width = 1280; // default
      String quality = 'HD';

      // Look for resolution hints in URL
      if (url.contains('720')) {
        height = 720;
        width = 1280;
        quality = 'HD';
      } else if (url.contains('1080')) {
        height = 1080;
        width = 1920;
        quality = 'Full HD';
      } else if (url.contains('480')) {
        height = 480;
        width = 854;
        quality = 'SD';
      } else if (url.contains('360')) {
        height = 360;
        width = 640;
        quality = 'Low';
      }

      // Try to get actual file size (approximate)
      double fileSize = 0.0;
      try {
        final response = await HttpClient().headUrl(Uri.parse(url));
        final request = await response.close();
        final contentLength = request.headers.contentLength;
        if (contentLength > 0) {
          fileSize = contentLength / (1024 * 1024); // Convert to MB
        }
      } catch (e) {
        debugPrint('Could not get file size: $e');
      }

      return VideoResolutionData(
        quality: quality,
        url: url,
        height: height,
        width: width,
        fileSize: fileSize,
      );
    } catch (e) {
      debugPrint('❌ Error determining video resolution: $e');
      return VideoResolutionData(
        quality: 'Unknown',
        url: url,
        height: 720,
        width: 1280,
        fileSize: 0.0,
      );
    }
  }

  /// Dispose of resources
  void dispose() {
    onVideoDetected = null;
    onAudioDetected = null;
    onResolutionDetected = null;
  }
}