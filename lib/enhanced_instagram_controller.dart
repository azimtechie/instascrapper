import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'core/services/resource_interceptor_service.dart';
import 'core/services/download_manager_service.dart';
import 'core/models/video_resolution_data.dart';

/// Enhanced Instagram Controller with proper video-URL matching
class InstagramWebviewController extends ChangeNotifier {
  final GlobalKey webViewKey = GlobalKey();
  final ValueNotifier<double> progress = ValueNotifier<double>(0.0);
  InAppWebViewController? instaviewController;
  bool _isDisposed = false;

  final String instagramUrl = "https://www.instagram.com/";

  final ResourceInterceptorService _resourceHandlerService = ResourceInterceptorService();
  final DownloadManagerService _downloadManager = DownloadManagerService();

  final Map<String, String> audioMap = {};
  final Map<String, String> videoMap = {};
  final Map<String, List<VideoResolutionData>> videoResolutions = {};

  // Enhanced video tracking for better matching
  final Map<String, String> videoElementToUrl = {}; // Maps video element ID to actual URL
  final Map<String, DateTime> urlTimestamps = {}; // Track when URLs were captured

  InstagramWebviewController() {
    _setupResourceHandlerCallbacks();
  }

  void _setupResourceHandlerCallbacks() {
    _resourceHandlerService.onVideoDetected = (String assetId, String url) {
      if (!videoMap.containsKey(assetId)) {
        videoMap[assetId] = url;
        urlTimestamps[assetId] = DateTime.now();
        debugPrint("🎥 Video URL stored with timestamp: $assetId");
        _notifyVideoAvailable(assetId, url);
      }
    };

    _resourceHandlerService.onAudioDetected = (String assetId, String url) {
      if (!audioMap.containsKey(assetId)) {
        audioMap[assetId] = url;
        debugPrint("🎧 Audio URL stored: $assetId");
      }
    };

    _resourceHandlerService.onResolutionDetected = (String assetId, VideoResolutionData resolution) {
      if (!videoResolutions.containsKey(assetId)) {
        videoResolutions[assetId] = [];
      }
      
      bool exists = videoResolutions[assetId]!.any((data) =>
          data.quality == resolution.quality && data.height == resolution.height);

      if (!exists) {
        videoResolutions[assetId]!.add(resolution);
        debugPrint("📏 Resolution added: ${resolution.quality} (${resolution.height}px)");
      }
    };
  }

  Future<void> injectDownloadButton() async {
    if (_isDisposed || instaviewController == null) return;

    await instaviewController!.evaluateJavascript(source: """
(function () {
  window.igVideoUrlStorage = window.igVideoUrlStorage || {};
  window.igProcessedVideoIds = window.igProcessedVideoIds || new Set();
  window.videoClickQueue = window.videoClickQueue || [];

  function generateVideoId(video) {
    // Create a more stable ID that doesn't change frequently
    let idComponents = [];
    
    // Use video dimensions as part of ID (more stable than position)
    idComponents.push(video.videoWidth || 0);
    idComponents.push(video.videoHeight || 0);
    
    // Use parent element characteristics
    const parent = video.parentElement;
    if (parent) {
      // Look for Instagram-specific parent attributes
      const article = parent.closest('article');
      if (article) {
        idComponents.push(article.innerHTML.length); // Stable identifier
      }
    }
    
    // Use video source info
    const src = video.src || video.currentSrc || '';
    if (src) {
      // Extract meaningful parts from URL
      const urlParts = src.split('/');
      const filename = urlParts[urlParts.length - 1];
      if (filename) {
        idComponents.push(filename.split('?')[0]); // Remove query params
      }
    }
    
    // Create hash from components
    const idString = idComponents.join('_');
    let hash = 0;
    for (let i = 0; i < idString.length; i++) {
      const char = idString.charCodeAt(i);
      hash = ((hash << 5) - hash) + char;
      hash = hash & hash;
    }
    
    const finalId = Math.abs(hash).toString();
    console.log('🆔 Generated video ID:', finalId, 'from components:', idComponents);
    return finalId;
  }

  // Enhanced video URL storage with better mapping
  window.storeIgVideoUrlFromFlutter = function (url, hintId) {
    try {
      const id = hintId || generateVideoId({src: url});
      
      // Store the URL with priority (prefer .mp4 files over dash segments)
      const isDirectVideo = url.includes('.mp4') && !url.includes('dash_');
      const priority = isDirectVideo ? 'high' : 'low';
      
      // Store with metadata
      window.igVideoUrlStorage[id] = {
        url: url,
        priority: priority,
        timestamp: Date.now(),
        isDirectVideo: isDirectVideo
      };
      window.igProcessedVideoIds.add(id);
      
      console.log('📥 Storing video URL:', id.substring(0, 20) + '...', 
                  'Priority:', priority, 'URL:', url.substring(0, 50) + '...');
      
      // Enhanced matching with visible videos
      const visibleVideos = Array.from(document.querySelectorAll('video')).filter(video => {
        const rect = video.getBoundingClientRect();
        return rect.top >= -50 && rect.bottom <= window.innerHeight + 50;
      });
      
      console.log('👁️ Found', visibleVideos.length, 'visible videos');
      
      // Try to match with existing video elements
      document.querySelectorAll('video').forEach((video, index) => {
        const videoId = video.getAttribute('data-video-id');
        const rect = video.getBoundingClientRect();
        const isVisible = rect.top >= -50 && rect.bottom <= window.innerHeight + 50;
        
        // Priority 1: Match by existing ID
        if (videoId === id) {
          console.log('✅ Matched existing video by ID:', id);
          return;
        }
        
        // Priority 2: Match visible videos with high-priority URLs
        if (isVisible && isDirectVideo && !video.getAttribute('data-video-id')) {
          video.setAttribute('data-video-id', id);
          console.log('✅ Assigned high-priority URL to visible video:', id);
          return;
        }
        
        // Priority 3: Match by URL similarity
        if (video.src && url.includes(video.src.split('/').pop().split('?')[0])) {
          video.setAttribute('data-video-id', id);
          console.log('✅ Matched video by URL similarity:', id);
          return;
        }
      });
    } catch (e) {
      console.error('Error storing video URL:', e);
    }
  };

  function findBestVideoUrl(video) {
    const videoId = video.getAttribute('data-video-id');
    
    console.log('🔍 Finding URL for video ID:', videoId);
    console.log('📊 Available URLs:', Object.keys(window.igVideoUrlStorage).length);
    
    // Helper function to extract URL from storage entry
    function getUrl(entry) {
      return typeof entry === 'object' ? entry.url : entry;
    }
    
    function getPriority(entry) {
      return typeof entry === 'object' ? entry.priority : 'medium';
    }
    
    // Priority 1: Direct ID match
    if (videoId && window.igVideoUrlStorage[videoId]) {
      const url = getUrl(window.igVideoUrlStorage[videoId]);
      console.log('✅ Direct match found for ID:', videoId.substring(0, 20) + '...');
      console.log('🔗 URL:', url.substring(0, 80) + '...');
      return url;
    }
    
    // Priority 2: Find high-priority URLs (direct .mp4 files)
    const highPriorityEntries = Object.entries(window.igVideoUrlStorage)
      .filter(([id, entry]) => getPriority(entry) === 'high')
      .sort(([,a], [,b]) => (b.timestamp || 0) - (a.timestamp || 0)); // Most recent first
    
    if (highPriorityEntries.length > 0) {
      const url = getUrl(highPriorityEntries[0][1]);
      console.log('✅ Using high-priority URL (direct .mp4)');
      console.log('🔗 URL:', url.substring(0, 80) + '...');
      return url;
    }
    
    // Priority 3: Try to match by partial ID
    const allStoredIds = Object.keys(window.igVideoUrlStorage);
    for (let storedId of allStoredIds) {
      if (videoId && (storedId.includes(videoId.substring(0, 10)) || videoId.includes(storedId.substring(0, 10)))) {
        const url = getUrl(window.igVideoUrlStorage[storedId]);
        console.log('✅ Partial match found:', storedId.substring(0, 20) + '...');
        console.log('🔗 URL:', url.substring(0, 80) + '...');
        return url;
      }
    }
    
    // Priority 4: Use most recent URL for visible video
    const videoRect = video.getBoundingClientRect();
    const isVisible = videoRect.top >= -100 && videoRect.bottom <= window.innerHeight + 100;
    
    if (isVisible && Object.keys(window.igVideoUrlStorage).length > 0) {
      // Get the most recently added URL
      const sortedEntries = Object.entries(window.igVideoUrlStorage)
        .sort(([,a], [,b]) => (b.timestamp || 0) - (a.timestamp || 0));
      
      const url = getUrl(sortedEntries[0][1]);
      console.log('✅ Using most recent URL for visible video');
      console.log('🔗 URL:', url.substring(0, 80) + '...');
      return url;
    }
    
    // Priority 5: Fallback to video src
    const fallbackUrl = video.src || video.currentSrc || '';
    console.log('🔄 Using fallback URL:', fallbackUrl.substring(0, 50) + '...');
    return fallbackUrl;
  }

  function createDownloadButton(video, mediaType = 'video') {
    const btn = document.createElement('button');
    btn.innerHTML = `
      <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round">
        <path d="M12 5v14M18 13l-6 6M6 13l6 6"/>
      </svg>
    `;
    
    Object.assign(btn.style, {
      position: 'absolute',
      top: '60px',
      right: '15px',
      zIndex: '9999',
      width: '44px',
      height: '44px',
      backgroundColor: '#ff0069',
      borderRadius: '50%',
      display: 'flex',
      alignItems: 'center',
      justifyContent: 'center',
      cursor: 'pointer',
      border: 'none',
      boxShadow: '0 3px 12px rgba(255, 0, 105, 0.4)',
      transition: 'all 0.3s ease'
    });
    
    btn.className = 'ig-download-btn';
    btn.title = 'Download Video';

    btn.addEventListener('click', () => {
      console.log('🎬 Download button clicked');
      console.log('📊 Current storage state:', Object.keys(window.igVideoUrlStorage).length, 'URLs available');
      
      // Debug: Show all available URLs
      Object.entries(window.igVideoUrlStorage).forEach(([id, entry], index) => {
        if (index < 3) { // Show first 3 for debugging
          const url = typeof entry === 'object' ? entry.url : entry;
          const priority = typeof entry === 'object' ? entry.priority : 'unknown';
          console.log(`   \${index + 1}. ID: \${id.substring(0, 30)}... Priority: \${priority}`);
        }
      });
      
      // Assign ID if not present
      if (!video.getAttribute('data-video-id')) {
        const newId = generateVideoId(video);
        video.setAttribute('data-video-id', newId);
        console.log('🆔 Assigned new video ID:', newId);
      }
      
      const videoId = video.getAttribute('data-video-id');
      const url = findBestVideoUrl(video);
      
      console.log('📋 Final download request:');
      console.log('   Video ID:', videoId ? videoId.substring(0, 30) + '...' : 'NO ID');
      console.log('   Selected URL:', url ? url.substring(0, 100) + '...' : 'NO URL');
      console.log('   URL valid:', url && url.length > 10 ? '✅' : '❌');
      
      if (!url || url.length < 10) {
        console.error('❌ No valid URL found');
        alert("Video URL not found. Please scroll and try again.");
        return;
      }
      
      // Show loading state
      btn.style.backgroundColor = '#ffa500';
      btn.innerHTML = `
        <div style="width: 20px; height: 20px; border: 2px solid white; border-top: 2px solid transparent; border-radius: 50%; animation: spin 1s linear infinite;"></div>
        <style>
          @keyframes spin { 0% { transform: rotate(0deg); } 100% { transform: rotate(360deg); } }
        </style>
      `;

      console.log('📤 Calling Flutter handler...');
      
      if (window.flutter_inappwebview?.callHandler) {
        try {
          window.flutter_inappwebview.callHandler(
            "downloadMedia",
            videoId || 'generated_' + Date.now(),
            url,
            "video"
          );
          console.log('✅ Flutter handler called successfully');
        } catch (error) {
          console.error('❌ Error calling Flutter handler:', error);
          btn.style.backgroundColor = '#ff0069';
          btn.innerHTML = `
            <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2.5">
              <path d="M12 5v14M18 13l-6 6M6 13l6 6"/>
            </svg>
          `;
        }
      } else {
        console.error('❌ Flutter handler not available');
        alert('Download system not ready. Please refresh the page.');
        btn.style.backgroundColor = '#ff0069';
        btn.innerHTML = `
          <svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="white" stroke-width="2.5">
            <path d="M12 5v14M18 13l-6 6M6 13l6 6"/>
          </svg>
        `;
      }
    });
    
    return btn;
  }

  function injectDownloadButtons() {
    document.querySelectorAll('video').forEach(video => {
      // Skip if button already exists
      if (video.parentElement.querySelector('.ig-download-btn')) return;
      
      // Skip if video is not ready
      if (video.readyState < 2 && !video.src && !video.currentSrc) return;
      
      // Make parent relative for positioning
      video.parentElement.style.position = 'relative';
      
      // Add button
      const button = createDownloadButton(video, 'video');
      video.parentElement.appendChild(button);
      
      // Assign ID if not present
      if (!video.getAttribute('data-video-id')) {
        const newId = generateVideoId(video);
        video.setAttribute('data-video-id', newId);
        console.log('🆔 Auto-assigned video ID:', newId);
      }
    });
  }

  // Initial injection
  injectDownloadButtons();

  // Enhanced observer for better detection
  const observer = new MutationObserver(() => {
    setTimeout(injectDownloadButtons, 100);
  });

  observer.observe(document.body, {
    childList: true,
    subtree: true
  });

  // Scroll-based injection
  let scrollTimeout;
  document.addEventListener('scroll', () => {
    clearTimeout(scrollTimeout);
    scrollTimeout = setTimeout(injectDownloadButtons, 200);
  });

  // Periodic injection as backup
  setInterval(injectDownloadButtons, 2000);
  
  console.log('✅ Enhanced download system initialized');
})();
""");
  }

  Future<void> _notifyVideoAvailable(String assetId, String url) async {
    if (instaviewController != null) {
      await instaviewController!.evaluateJavascript(source: """
        window.storeIgVideoUrlFromFlutter('$url','$assetId');
      """);
    }
  }

  void setWebViewController(InAppWebViewController controller) {
    instaviewController = controller;
  }

  Future<void> onResourceLoad(LoadedResource resource) async {
    if (_isDisposed) return;

    final url = resource.url.toString();
    if (!(url.contains("instagram.com") ||
        url.contains("cdninstagram.com") ||
        url.contains("fbcdn.net"))) {
      return;
    }

    try {
      await _resourceHandlerService.processInstagramResource(
        controller: instaviewController!,
        resource: resource,
        audioMap: audioMap,
        videoMap: videoMap,
        resolutionMap: videoResolutions,
      );
    } catch (e) {
      debugPrint('Resource load error: $e');
    }
  }

  // Enhanced download method with better video-URL matching
  Future<void> showVideoDownloadBottomSheet(String videoId, String fallbackUrl) async {
    debugPrint('🎬 Download requested for video ID: $videoId');
    debugPrint('🔗 Fallback URL: ${fallbackUrl.length > 50 ? '${fallbackUrl.substring(0, 50)}...' : fallbackUrl}');
    debugPrint('📊 Available video URLs: ${videoMap.length}');
    
    try {
      // Strategy 1: Find by exact ID match
      String? bestUrl = videoMap[videoId];
      
      // Strategy 2: Find by partial ID match
      if (bestUrl == null) {
        for (String storedId in videoMap.keys) {
          if (storedId.contains(videoId) || videoId.contains(storedId)) {
            bestUrl = videoMap[storedId];
            debugPrint('✅ Found partial match: $storedId');
            break;
          }
        }
      }
      
      // Strategy 3: Use most recent URL if video is visible
      if (bestUrl == null && videoMap.isNotEmpty) {
        final sortedEntries = videoMap.entries.toList()
          ..sort((a, b) {
            final timeA = urlTimestamps[a.key] ?? DateTime.fromMillisecondsSinceEpoch(0);
            final timeB = urlTimestamps[b.key] ?? DateTime.fromMillisecondsSinceEpoch(0);
            return timeB.compareTo(timeA);
          });
        
        bestUrl = sortedEntries.first.value;
        debugPrint('✅ Using most recent URL');
      }
      
      // Strategy 4: Fallback to provided URL
      bestUrl ??= fallbackUrl;
      
      debugPrint('🎯 Final URL selected: ${bestUrl.length > 50 ? '${bestUrl.substring(0, 50)}...' : bestUrl}');
      
      // Get available resolutions
      final resolutions = _getAllResolutionsForUrl(bestUrl);
      debugPrint('📊 Available resolutions: ${resolutions.length}');
      
      await _downloadManager.showVideoDownloadOptions(
        mediaUrl: bestUrl,
        availableResolutions: resolutions,
        onDownloadStart: (String url, String quality) async {
          await _downloadVideo(url, quality);
        },
      );
    } catch (e) {
      debugPrint('❌ Error in download process: $e');
      rethrow;
    }
  }

  Future<void> showImageDownloadBottomSheet(String mediaUrl) async {
    try {
      await _downloadManager.downloadImage(mediaUrl);
    } catch (e) {
      debugPrint('❌ Error in image download: $e');
      rethrow;
    }
  }

  Future<void> _downloadVideo(String url, String quality) async {
    try {
      debugPrint("📥 Starting download: $quality");
      await _downloadManager.downloadVideo(url, quality: quality);
      debugPrint("✅ Download completed successfully");
    } catch (e) {
      debugPrint("❌ Download failed: $e");
      rethrow;
    }
  }

  List<VideoResolutionData> _getAllResolutionsForUrl(String url) {
    for (String assetId in videoResolutions.keys) {
      if (videoMap[assetId] == url) {
        return videoResolutions[assetId] ?? [];
      }
    }
    return [];
  }

  void updateProgress(double newProgress) {
    if (_isDisposed) return;
    progress.value = newProgress;
    notifyListeners();
  }

  void clearUrls() {
    audioMap.clear();
    videoMap.clear();
    videoResolutions.clear();
    videoElementToUrl.clear();
    urlTimestamps.clear();
    debugPrint('🧹 All URL maps cleared');
  }

  @override
  void dispose() {
    _isDisposed = true;
    instaviewController = null;
    _resourceHandlerService.dispose();
    _downloadManager.dispose();
    progress.dispose();
    clearUrls();
    super.dispose();
  }
}