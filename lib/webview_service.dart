import 'dart:async';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'javascript_injector.dart';
import 'download_service.dart';

class WebViewService {
  late InAppWebViewController controller;
  String currentUrl = '';
  final DownloadService _downloadService = DownloadService();

  void setController(InAppWebViewController webViewController) {
    controller = webViewController;
  }

  void updateCurrentUrl(String url) {
    currentUrl = url;
  }

  /// Injects the download button into Instagram posts
  Future<void> injectDownloadButton() async {
    try {
      if (currentUrl.contains('instagram.com')) {
        await controller.evaluateJavascript(
          source: JavaScriptInjector.injectDownloadButtonScript
        );
      }
    } catch (e) {
      print('❌ Error injecting download button: $e');
    }
  }

  /// Extracts share link from Instagram share popup - Fully automated
  Future<String?> extractShareLink() async {
    try {
      print('🔗 Starting automated share link extraction...');
      
      var result = await controller.evaluateJavascript(source: '''
        (function() {
          return new Promise(async function(resolve) {
            try {
              console.log('🔍 Starting share link extraction with proper waiting...');
              
              var copyLinkButton = null;
              var maxAttempts = 15; // Try for 15 seconds
              var attempt = 0;
              var found = false;
              
              // Function to search for copy button with all strategies
              function findCopyButton() {
                console.log('🔍 Attempt', attempt + 1, '- Looking for copy button...');
                
                var copyLinkButton = null;
                
                // Strategy 1: Look for the exact structure from HTML
                var outerDivs = document.querySelectorAll('div.html-div.xdj266r.x14z9mp.xat24cr.x1lziwak.x9f619.x16ye13r.x5lhr3w.xjbqb8w.x78zum5.x15mokao.x1ga7v0g.x16uus16.xbiv7yw.xwib8y2.x1y1aw1k.x1uhb9sk.x1plvlek.xryxfnj.x1c4vz4f.x2lah0s.xdt5ytf.xqjyukv.x6s0dn4.x1oa3qoh.x1nhvcw1.x11lfxj5.x135b78x');
                
                for (var i = 0; i < outerDivs.length; i++) {
                  var outerDiv = outerDivs[i];
                  var copyLinkSvg = outerDiv.querySelector('svg[aria-label="Copy Link"]');
                  var copyLinkText = outerDiv.querySelector('span');
                  
                  if (copyLinkSvg || (copyLinkText && copyLinkText.textContent && copyLinkText.textContent.includes('Copy Link'))) {
                    copyLinkButton = outerDiv;
                    console.log('✅ Found Copy Link button via exact structure');
                    break;
                  }
                }
                
                // Strategy 2: Look for SVG with aria-label="Copy Link"
                if (!copyLinkButton) {
                  var svgs = document.querySelectorAll('svg[aria-label="Copy Link"]');
                  
                  for (var j = 0; j < svgs.length; j++) {
                    var svg = svgs[j];
                    var paths = svg.querySelectorAll('path');
                    var lines = svg.querySelectorAll('line');
                    
                    // Check for the exact path pattern
                    var hasCorrectPath = false;
                    for (var k = 0; k < paths.length; k++) {
                      var d = paths[k].getAttribute('d');
                      if (d && (d.includes('m9.726 5.123') || d.includes('1.228-1.228a6.47'))) {
                        hasCorrectPath = true;
                        break;
                      }
                    }
                    
                    // Check for the exact line coordinates
                    var hasCorrectLine = false;
                    for (var l = 0; l < lines.length; l++) {
                      var line = lines[l];
                      if (line.getAttribute('x1') === '8.471' && 
                          line.getAttribute('x2') === '15.529' && 
                          line.getAttribute('y1') === '15.529' && 
                          line.getAttribute('y2') === '8.471') {
                        hasCorrectLine = true;
                        break;
                      }
                    }
                    
                    if (hasCorrectPath || hasCorrectLine) {
                      copyLinkButton = svg.closest('div.html-div') || 
                                      svg.closest('[role="button"]') || 
                                      svg.closest('button');
                      
                      if (!copyLinkButton) {
                        var parent = svg.parentElement;
                        while (parent && parent !== document.body) {
                          if (parent.classList.contains('html-div') || 
                              parent.getAttribute('role') === 'button' ||
                              parent.style.cursor === 'pointer') {
                            copyLinkButton = parent;
                            break;
                          }
                          parent = parent.parentElement;
                        }
                      }
                      
                      if (copyLinkButton) {
                        console.log('✅ Found Copy Link button via SVG pattern');
                        break;
                      }
                    }
                  }
                }
                
                // Strategy 3: Look for Copy Link text
                if (!copyLinkButton) {
                  var spans = document.querySelectorAll('span');
                  
                  for (var m = 0; m < spans.length; m++) {
                    var span = spans[m];
                    var text = (span.textContent || span.innerText || '').trim();
                    
                    if (text === 'Copy Link' || text === 'Copy link') {
                      copyLinkButton = span.closest('div.html-div') || 
                                      span.closest('[role="button"]') || 
                                      span.closest('button');
                      
                      if (!copyLinkButton) {
                        var parent = span.parentElement;
                        while (parent && parent !== document.body) {
                          if (parent.classList.contains('html-div') || 
                              parent.onclick || 
                              parent.style.cursor === 'pointer') {
                            copyLinkButton = parent;
                            break;
                          }
                          parent = parent.parentElement;
                        }
                      }
                      
                      if (copyLinkButton) {
                        console.log('✅ Found Copy Link button via text');
                        break;
                      }
                    }
                  }
                }
                
                // Strategy 4: Look in share dialog
                if (!copyLinkButton) {
                  var shareDialog = document.querySelector('[role="dialog"]');
                  
                  if (shareDialog) {
                    var clickableElements = shareDialog.querySelectorAll('div[role="button"], button, [onclick]');
                    
                    for (var p = 0; p < clickableElements.length; p++) {
                      var elem = clickableElements[p];
                      var hasLinkSvg = elem.querySelector('svg[aria-label*="Link"], svg[aria-label*="Copy"]');
                      var hasLinkText = elem.textContent && (
                        elem.textContent.includes('Copy Link') || 
                        elem.textContent.includes('Copy link')
                      );
                      
                      if (hasLinkSvg || hasLinkText) {
                        copyLinkButton = elem;
                        console.log('✅ Found copy button in dialog');
                        break;
                      }
                    }
                  }
                }
                
                return copyLinkButton;
              }
              
              // Wait and retry loop
              while (attempt < maxAttempts && !found) {
                copyLinkButton = findCopyButton();
                
                if (copyLinkButton) {
                  console.log('📋 Found copy button on attempt', attempt + 1, '- clicking now...');
                  found = true;
                  
                  // Try multiple click methods
                  var clickSuccess = false;
                  
                  try {
                    copyLinkButton.click();
                    console.log('✅ Standard click succeeded');
                    clickSuccess = true;
                  } catch (e1) {
                    try {
                      var clickEvent = new MouseEvent('click', {
                        bubbles: true,
                        cancelable: true,
                        view: window
                      });
                      copyLinkButton.dispatchEvent(clickEvent);
                      console.log('✅ Dispatch event succeeded');
                      clickSuccess = true;
                    } catch (e2) {
                      try {
                        copyLinkButton.focus();
                        var enterEvent = new KeyboardEvent('keydown', {
                          key: 'Enter',
                          code: 'Enter',
                          bubbles: true
                        });
                        copyLinkButton.dispatchEvent(enterEvent);
                        console.log('✅ Enter key event succeeded');
                        clickSuccess = true;
                      } catch (e3) {
                        console.log('❌ All click methods failed:', e3);
                      }
                    }
                  }
                  
                  if (clickSuccess) {
                    // Wait for copy operation to complete
                    console.log('⏳ Waiting for copy operation to complete...');
                    await new Promise(resolve => setTimeout(resolve, 2000));
                    
                    // Return current page URL as the copied link
                    var currentUrl = window.location.href;
                    
                    // Extract clean Instagram URL
                    var postMatch = currentUrl.match(/\\/p\\/([A-Za-z0-9_-]+)/);
                    var reelMatch = currentUrl.match(/\\/reel\\/([A-Za-z0-9_-]+)/);
                    
                    if (postMatch) {
                      resolve('https://www.instagram.com/p/' + postMatch[1] + '/');
                      return;
                    } else if (reelMatch) {
                      resolve('https://www.instagram.com/reel/' + reelMatch[1] + '/');
                      return;
                    }
                    
                    // Return clean current URL
                    resolve(currentUrl.split('?')[0]);
                    return;
                  }
                }
                
                attempt++;
                
                if (attempt < maxAttempts) {
                  console.log('⏳ Copy button not found, waiting 1 second before retry...');
                  await new Promise(resolve => setTimeout(resolve, 1000));
                }
              }
              
              if (!found) {
                console.log('❌ Copy button not found after', maxAttempts, 'attempts');
                
                // Debug: Log what's available in the dialog
                var dialog = document.querySelector('[role="dialog"]');
                if (dialog) {
                  console.log('🔍 DEBUG: Share dialog exists, checking contents...');
                  var allButtons = dialog.querySelectorAll('button, [role="button"]');
                  console.log('📋 Found', allButtons.length, 'buttons in dialog');
                  
                  for (var q = 0; q < Math.min(allButtons.length, 5); q++) {
                    var btn = allButtons[q];
                    var text = (btn.textContent || btn.innerText || '').trim();
                    var ariaLabel = btn.getAttribute('aria-label') || '';
                    var svg = btn.querySelector('svg');
                    var svgLabel = svg ? svg.getAttribute('aria-label') || '' : '';
                    
                    console.log('  Button', q + 1, ':', {
                      text: text.substring(0, 30),
                      ariaLabel: ariaLabel,
                      svgLabel: svgLabel,
                      hasOnClick: !!btn.onclick
                    });
                  }
                } else {
                  console.log('❌ No share dialog found');
                }
                
                resolve(null);
              }
              
            } catch (error) {
              console.error('❌ Error in share link extraction:', error);
              resolve(null);
            }
          });
        })();
      ''');
      
      if (result != null && result.toString().isNotEmpty && result.toString() != 'null') {
        var extractedUrl = result.toString();
        print('✅ Share link extracted successfully: $extractedUrl');
        return extractedUrl;
      }
      
      print('❌ No share link found after waiting and retrying');
      return null;
      
    } catch (e) {
      print('❌ Error in automated extractShareLink: $e');
      return null;
    }
  }

  /// Closes the Instagram share popup automatically
  Future<void> closeSharePopup() async {
    try {
      print('🔒 Auto-closing share popup...');
      await controller.evaluateJavascript(
        source: JavaScriptInjector.closeSharePopupScript
      );
      await Future.delayed(Duration(milliseconds: 300));
    } catch (e) {
      print('❌ Error auto-closing share popup: $e');
    }
  }

  /// Downloads video silently using the download service
  Future<void> downloadVideo(String shareLink) async {
    try {
      print('📥 Starting silent video download for: $shareLink');
      await _downloadService.downloadVideo(shareLink);
      print('✅ Silent download completed successfully');
    } catch (e) {
      print('❌ Silent download failed: $e');
      rethrow; // Re-throw so the UI can handle the error
    }
  }

  /// Resets download button state after completion
  Future<void> resetDownloadButton(String buttonId) async {
    try {
      await controller.evaluateJavascript(
        source: '''
          (function() {
            var btn = document.getElementById('$buttonId');
            if (btn) {
              btn.innerHTML = '⬇️';
              btn.disabled = false;
              btn.style.background = 'linear-gradient(45deg, #833ab4, #fd1d1d, #fcb045)';
              console.log('✅ Download button reset');
            }
          })();
        '''
      );
    } catch (e) {
      print('⚠️ Error resetting download button: $e');
    }
  }

  void dispose() {
    // Cleanup resources
  }
}