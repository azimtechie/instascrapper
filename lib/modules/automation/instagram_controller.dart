import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../../core/services/resource_interceptor_service.dart';
import '../../core/services/download_manager_service.dart';
import '../../core/models/video_resolution_data.dart';

class InstagramController extends ChangeNotifier {
  final GlobalKey webViewKey = GlobalKey();
  final ValueNotifier<double> progress = ValueNotifier<double>(0.0);
  InAppWebViewController? webViewController;
  
  final ResourceInterceptorService _resourceInterceptor = ResourceInterceptorService();
  final DownloadManagerService _downloadManager = DownloadManagerService();
  
  // Track video URLs with metadata for debugging
  final Map<String, VideoUrlData> videoUrls = {};
  
  bool isLoading = false;
  String currentUrl = '';
  String instagramUrl = 'https://www.instagram.com';
  
  InstagramController() {
    // No initialization needed for these services
  }
  
  void setWebViewController(InAppWebViewController controller) {
    webViewController = controller;
    setupWebViewHandlers(controller);
  }
  
  void clearUrls() {
    videoUrls.clear();
    notifyListeners();
  }
  
  void updateProgress(double value) {
    progress.value = value;
  }
  
  Future<void> onResourceLoad(LoadedResource resource) async {
    // Process Instagram resources for video detection
    final Map<String, String> audioMap = {};
    final Map<String, String> videoMap = {};
    final Map<String, List<VideoResolutionData>> resolutionMap = {};
    
    await _resourceInterceptor.processInstagramResource(
      controller: webViewController!,
      resource: resource,
      audioMap: audioMap,
      videoMap: videoMap,
      resolutionMap: resolutionMap,
    );
    
    // Store the intercepted video URLs in our videoUrls map
    videoMap.forEach((assetId, url) {
      if (url.contains('instagram') && url.contains('fbcdn.net')) {
        print('[DEBUG] Storing intercepted video URL - Asset: $assetId, URL: ${url.length > 100 ? '${url.substring(0, 100)}...' : url}');
        videoUrls[assetId] = VideoUrlData(
          url: url,
          timestamp: DateTime.now(),
          assetId: assetId,
        );
        print('🎥 Video URL stored: $assetId');
      }
    });
    
    // Also store resolution data if available (prefer this over videoMap)
    resolutionMap.forEach((assetId, resolutions) {
      if (resolutions.isNotEmpty) {
        // Sort by quality and pick the best one
        resolutions.sort((a, b) => (b.width * b.height).compareTo(a.width * a.height));
        final bestResolution = resolutions.first;
        
        if (bestResolution.url.contains('instagram') && bestResolution.url.contains('fbcdn.net')) {
          print('[DEBUG] Storing resolution data - Asset: $assetId, Quality: ${bestResolution.quality} (${bestResolution.width}x${bestResolution.height})');
          videoUrls[assetId] = VideoUrlData(
            url: bestResolution.url,
            timestamp: DateTime.now(),
            assetId: assetId,
          );
          print('🎥 High-quality video URL stored: $assetId');
        }
      }
    });
    
    if (videoUrls.isNotEmpty) {
      print('[DEBUG] Total intercepted URLs stored: ${videoUrls.length}');
      videoUrls.forEach((assetId, data) {
        print('[DEBUG] Asset $assetId: ${data.url.length > 80 ? '${data.url.substring(0, 80)}...' : data.url}');
      });
      notifyListeners(); // Update UI if needed
    }
  }
  
  Future<void> showVideoDownloadBottomSheet(BuildContext context) async {
    // Show video download options
    print('[DEBUG] Showing video download options');
  }
  
  Future<void> showImageDownloadBottomSheet(BuildContext context) async {
    // Show image download options  
    print('[DEBUG] Showing image download options');
  }
  
  Future<void> loadUrl(String url) async {
    if (webViewController != null) {
      currentUrl = url;
      isLoading = true;
      notifyListeners();
      
      await webViewController!.loadUrl(urlRequest: URLRequest(url: WebUri(url)));
      
      isLoading = false;
      notifyListeners();
    }
  }
  
  Future<void> goBack() async {
    if (webViewController != null && await webViewController!.canGoBack()) {
      await webViewController!.goBack();
    }
  }
  
  Future<void> goForward() async {
    if (webViewController != null && await webViewController!.canGoForward()) {
      await webViewController!.goForward();
    }
  }
  
  Future<void> reload() async {
    if (webViewController != null) {
      await webViewController!.reload();
    }
  }
  
  // Extract asset ID from Instagram URL for tracking
  Future<void> injectDownloadButton() async {
    if (webViewController == null) return;
    
    final jsCode = '''
(function() {
  console.log('[DEBUG] Starting Instagram-specific download button injection');
  
  // Remove existing download buttons
  document.querySelectorAll('.instagram-download-btn').forEach(btn => btn.remove());
  
  // Instagram-specific selectors for different page types
  const instagramSelectors = [
    // Instagram Reels and Posts - main video containers
    'article[role="presentation"]',
    'article div[role="button"]', 
    // Instagram Stories
    'section[role="dialog"] video',
    // Profile videos
    'article video',
    // General fallback
    'video'
  ];
  
  let processedVideos = 0;
  
  // Function to find the currently visible/active video
  function findActiveVideo() {
    const videos = document.querySelectorAll('video');
    let activeVideo = null;
    let bestScore = -1;
    
    videos.forEach((video, index) => {
      if (!video.src && !video.currentSrc) return;
      
      const rect = video.getBoundingClientRect();
      const viewportHeight = window.innerHeight;
      const viewportWidth = window.innerWidth;
      
      // Calculate visibility score
      const visibleArea = Math.max(0, Math.min(rect.bottom, viewportHeight) - Math.max(rect.top, 0)) *
                         Math.max(0, Math.min(rect.right, viewportWidth) - Math.max(rect.left, 0));
      const totalArea = rect.width * rect.height;
      const visibilityRatio = totalArea > 0 ? visibleArea / totalArea : 0;
      
      // Score based on visibility, playing state, and position
      let score = visibilityRatio * 100;
      if (!video.paused) score += 50; // Playing videos get priority
      if (video.currentTime > 0) score += 25; // Videos that have played get priority
      if (Math.abs(rect.top - viewportHeight/2) < viewportHeight/4) score += 25; // Center videos get priority
      
      console.log('[DEBUG] Video ' + index + ' score: ' + score + ', visibility: ' + (visibilityRatio * 100).toFixed(1) + '%, paused: ' + video.paused);
      
      if (score > bestScore) {
        bestScore = score;
        activeVideo = video;
      }
    });
    
    return activeVideo;
  }
  
  // Function to find Instagram post/reel container for a video
  function findInstagramContainer(video) {
    let element = video;
    let attempts = 0;
    
    while (element && element !== document.body && attempts < 10) {
      // Instagram post containers usually have these characteristics
      if (element.tagName === 'ARTICLE' || 
          element.getAttribute('role') === 'presentation' ||
          element.classList.contains('_aagv') ||
          element.classList.contains('_aagw') ||
          element.classList.contains('_aao9') ||
          element.querySelector('video') === video) {
        return element;
      }
      element = element.parentElement;
      attempts++;
    }
    
    return video.parentElement;
  }
  
  // Process only the currently active/visible video
  const activeVideo = findActiveVideo();
  
  if (activeVideo) {
    console.log('[DEBUG] Found active video:', activeVideo);
    console.log('[DEBUG] Active video src:', activeVideo.src || activeVideo.currentSrc);
    
    const videoSrc = activeVideo.src || activeVideo.currentSrc || '';
    const container = findInstagramContainer(activeVideo);
    
    // Check if this container already has a download button
    const existingBtn = container.querySelector('.instagram-download-btn');
    if (existingBtn) {
      console.log('[DEBUG] Container already has download button, refreshing...');
      existingBtn.remove();
    }
    
    // Create download button for the active video only
    const downloadBtn = document.createElement('button');
    downloadBtn.innerHTML = '⬇️ Download';
    downloadBtn.className = 'instagram-download-btn';
    downloadBtn.setAttribute('data-video-src', videoSrc);
    downloadBtn.setAttribute('data-timestamp', Date.now());
    downloadBtn.style.cssText = `
      position: absolute;
      top: 15px;
      right: 15px;
      z-index: 99999;
      background: linear-gradient(45deg, #E4405F, #C13584);
      color: white;
      border: none;
      border-radius: 25px;
      padding: 10px 18px;
      font-size: 13px;
      font-weight: bold;
      cursor: pointer;
      box-shadow: 0 4px 12px rgba(0,0,0,0.4);
      transition: all 0.3s ease;
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
    `;
    
    // Add hover effect
    downloadBtn.onmouseover = function() {
      this.style.transform = 'scale(1.1) translateY(-2px)';
      this.style.boxShadow = '0 6px 16px rgba(0,0,0,0.5)';
    };
    downloadBtn.onmouseout = function() {
      this.style.transform = 'scale(1) translateY(0)';
      this.style.boxShadow = '0 4px 12px rgba(0,0,0,0.4)';
    };
    
    // Add click handler - this will ONLY reference the active video
    downloadBtn.onclick = function(e) {
      e.preventDefault();
      e.stopPropagation();
        
      console.log('🎯 [DEBUG] ========== ACTIVE VIDEO DOWNLOAD CLICKED ==========');
      console.log('[DEBUG] Button clicked at: ' + new Date().toISOString());
      console.log('[DEBUG] Button timestamp: ' + downloadBtn.getAttribute('data-timestamp'));
      
      // Re-verify this is still the active video at click time
      const currentActiveVideo = findActiveVideo();
      const isStillActive = currentActiveVideo === activeVideo;
      
      console.log('[DEBUG] Is still the active video: ' + isStillActive);
      console.log('[DEBUG] Active video element:', activeVideo);
      console.log('[DEBUG] Active video properties:');
      console.log('  - src: ' + activeVideo.src);
      console.log('  - currentSrc: ' + activeVideo.currentSrc);
      console.log('  - duration: ' + activeVideo.duration);
      console.log('  - videoWidth: ' + activeVideo.videoWidth);
      console.log('  - videoHeight: ' + activeVideo.videoHeight);
      console.log('  - paused: ' + activeVideo.paused);
      console.log('  - currentTime: ' + activeVideo.currentTime);
      
      // Get video position info
      const rect = activeVideo.getBoundingClientRect();
      console.log('[DEBUG] Video position: top=' + Math.round(rect.top) + ', left=' + Math.round(rect.left) + 
                 ', width=' + Math.round(rect.width) + ', height=' + Math.round(rect.height));
      console.log('[DEBUG] Viewport: width=' + window.innerWidth + ', height=' + window.innerHeight);
      
      // Calculate video center position for identification
      const videoCenterY = rect.top + rect.height / 2;
      const videoCenterX = rect.left + rect.width / 2;
      console.log('[DEBUG] Video center: x=' + Math.round(videoCenterX) + ', y=' + Math.round(videoCenterY));
      
      const actualVideoSrc = activeVideo.src || activeVideo.currentSrc || '';
      
      // Create video ID with position info for better matching
      const videoId = 'active_video_' + Math.round(videoCenterY) + '_' + Date.now();
      console.log('[DEBUG] Generated video ID: ' + videoId);
      console.log('[DEBUG] Calling Flutter handler for ACTIVE video:');
      console.log('  - mediaId: ' + videoId);
      console.log('  - mediaUrl: ' + actualVideoSrc);
      console.log('  - mediaType: video');
      console.log('  - centerY: ' + Math.round(videoCenterY));
      
      // Send message to Flutter with the ACTIVE video URL
      window.flutter_inappwebview.callHandler('downloadMedia', videoId, actualVideoSrc, 'video')
          .then(function(result) {
            console.log('✅ [DEBUG] Download Flutter response: ' + result);
          })
          .catch(function(error) {
            console.log('❌ [DEBUG] Download Flutter error: ' + error);
            console.log('❌ [DEBUG] Error details:', error);
          });
      
      console.log('🎯 [DEBUG] ========== ACTIVE VIDEO DOWNLOAD COMPLETED ==========');
    };
    
    // Attach button to the Instagram container
    const currentPosition = window.getComputedStyle(container).position;
    if (currentPosition === 'static') {
      container.style.position = 'relative';
    }
    
    console.log('[DEBUG] Attaching button to Instagram container:', container.tagName, container.className);
    console.log('[DEBUG] Container element:', container);
    container.appendChild(downloadBtn);
    
    processedVideos = 1;
  } else {
    console.log('[DEBUG] No active video found');
  }
  
  console.log('[DEBUG] Instagram download button injection completed - processed ' + processedVideos + ' videos');
})();
''';
    
    try {
      await webViewController!.evaluateJavascript(source: jsCode);
      print('[DEBUG] Download buttons injected successfully');
    } catch (e) {
      print('[DEBUG] Error injecting download buttons: $e');
    }
  }
  
  void setupWebViewHandlers(InAppWebViewController controller) {
    webViewController = controller;
    
    // Setup resource interception
    _setupResourceInterception(controller);
  }
  
  void _setupResourceInterception(InAppWebViewController controller) {
    // Setup callbacks for the resource interceptor
    _resourceInterceptor.onResolutionDetected = (assetId, resolution) {
      print('[DEBUG] Video resolution detected: ${resolution.quality}');
      
      // Inject download button after detecting video
      Future.delayed(const Duration(milliseconds: 500), () {
        injectDownloadButton();
      });
    };
  }
  
  Future<void> downloadVideo(String videoUrl) async {
    try {
      print('[DEBUG] 🎯 ========== DOWNLOAD REQUEST ==========');
      print('[DEBUG] Download requested for DOM video URL: $videoUrl');
      print('[DEBUG] Request time: ${DateTime.now()}');
      
      // Clean up old URLs (older than 30 seconds) to prevent confusion
      final cutoff = DateTime.now().subtract(const Duration(seconds: 30));
      videoUrls.removeWhere((key, value) {
        final isOld = value.timestamp.isBefore(cutoff);
        if (isOld) {
          print('[DEBUG] Removing old URL: $key (${DateTime.now().difference(value.timestamp).inSeconds}s old)');
        }
        return isOld;
      });
      
      // Show currently tracked URLs
      print('[DEBUG] Currently tracked video URLs (${videoUrls.length} total):');
      videoUrls.forEach((assetId, data) {
        final age = DateTime.now().difference(data.timestamp).inSeconds;
        print('[DEBUG] Asset $assetId (${age}s old): ${data.url.length > 80 ? '${data.url.substring(0, 80)}...' : data.url}');
      });
      
      String finalDownloadUrl = videoUrl;
      
      // Check if the passed URL is a blob URL (which we can't download)
      bool isBlobUrl = videoUrl.startsWith('blob:');
      if (isBlobUrl) {
        print('[DEBUG] 🚫 Detected blob URL, must use intercepted Instagram URLs');
      } else {
        print('[DEBUG] ✅ DOM URL appears to be direct (not blob)');
      }
      
      // If we have intercepted URLs, ALWAYS use them (especially for blob URLs)
      if (videoUrls.isNotEmpty) {
        print('[DEBUG] ========== URL MATCHING PROCESS ==========');
        
        // For blob URLs or when we have intercepted URLs, choose the best one
        // Since Instagram often has multiple resolutions, pick the highest quality
        String? bestUrl;
        String? bestAssetId;
        DateTime? mostRecentTime;
        
        print('[DEBUG] Looking for the video URL matching the active/clicked video');
        print('[DEBUG] Click time: ${DateTime.now()}');
        
        // Strategy: Find the video URL that was most recently intercepted (within last 10 seconds)
        // This should correspond to the currently active video that the user clicked
        final now = DateTime.now();
        final cutoffTime = now.subtract(const Duration(seconds: 10));
        
        List<MapEntry<String, VideoUrlData>> recentUrls = [];
        
        // Filter for recent URLs only
        videoUrls.forEach((assetId, data) {
          if (data.timestamp.isAfter(cutoffTime)) {
            recentUrls.add(MapEntry(assetId, data));
            print('[DEBUG] Recent URL found: $assetId (${now.difference(data.timestamp).inSeconds}s ago)');
          }
        });
        
        print('[DEBUG] Found ${recentUrls.length} recent URLs out of ${videoUrls.length} total');
        
        if (recentUrls.isNotEmpty) {
          // Sort by timestamp (most recent first) and quality
          recentUrls.sort((a, b) {
            // First, prefer more recent
            final timeDiff = b.value.timestamp.compareTo(a.value.timestamp);
            if (timeDiff != 0) return timeDiff;
            
            // Then prefer baseline video quality
            try {
              final aDecoded = utf8.decode(base64Decode(a.key));
              final bDecoded = utf8.decode(base64Decode(b.key));
              
              final aIsBaseline = aDecoded.contains('baseline') && !aDecoded.contains('audio');
              final bIsBaseline = bDecoded.contains('baseline') && !bDecoded.contains('audio');
              
              if (aIsBaseline && !bIsBaseline) return -1;
              if (!aIsBaseline && bIsBaseline) return 1;
              
              // Prefer higher quality baseline
              if (aDecoded.contains('baseline_3_v1') && !bDecoded.contains('baseline_3_v1')) return -1;
              if (!aDecoded.contains('baseline_3_v1') && bDecoded.contains('baseline_3_v1')) return 1;
              
            } catch (e) {
              // If decode fails, no preference
            }
            
            return 0;
          });
          
          final selected = recentUrls.first;
          bestUrl = selected.value.url;
          bestAssetId = selected.key;
          mostRecentTime = selected.value.timestamp;
          
          print('[DEBUG] ✅ SELECTED MOST RECENT VIDEO URL:');
          print('[DEBUG] Asset ID: $bestAssetId');
          print('[DEBUG] Age: ${now.difference(mostRecentTime).inSeconds} seconds ago');
          print('[DEBUG] URL: ${bestUrl.length > 100 ? '${bestUrl.substring(0, 100)}...' : bestUrl}');
          
          try {
            final decodedInfo = utf8.decode(base64Decode(bestAssetId));
            print('[DEBUG] Quality info: $decodedInfo');
          } catch (e) {
            print('[DEBUG] Could not decode quality info');
          }
        }
        
        // Fallback: if no baseline found, use the first video URL
        if (bestUrl == null && videoUrls.isNotEmpty) {
          final firstEntry = videoUrls.entries.first;
          bestUrl = firstEntry.value.url;
          bestAssetId = firstEntry.key;
          print('[DEBUG] 🔄 Fallback: Using first available URL');
        }
        
        if (bestUrl != null && bestUrl.isNotEmpty) {
          finalDownloadUrl = bestUrl;
          print('[DEBUG] ✅ SELECTED FINAL URL: $finalDownloadUrl');
          print('[DEBUG] ✅ ASSET ID: $bestAssetId');
          print('[DEBUG] Using intercepted URL instead of ${isBlobUrl ? "blob" : "DOM"} URL');
        } else {
          print('[DEBUG] ❌ No suitable URL found in intercepted URLs');
          if (isBlobUrl) {
            throw Exception('Cannot download blob URL and no suitable intercepted URLs available');
          }
        }
        
        print('[DEBUG] =========================================');
      } else {
        print('[DEBUG] No intercepted URLs available');
        if (isBlobUrl) {
          throw Exception('Cannot download blob URL and no intercepted URLs available. Please wait for video to load completely and try again.');
        }
        print('[DEBUG] Using DOM URL directly');
      }
      
      print('[DEBUG] Final download URL: $finalDownloadUrl');
      
      await _downloadManager.downloadVideo(
        finalDownloadUrl,
        quality: 'HD',
      );
      
      print('[DEBUG] Download completed successfully');
    } catch (e) {
      print('[DEBUG] Download failed: $e');
      rethrow;
    }
  }
  
  @override
  void dispose() {
    progress.dispose();
    _resourceInterceptor.dispose();
    _downloadManager.dispose();
    super.dispose();
  }
}

// Data class to track video URLs with metadata
class VideoUrlData {
  final String url;
  final DateTime timestamp;
  final String assetId;

  VideoUrlData({
    required this.url,
    required this.timestamp,
    required this.assetId,
  });
}