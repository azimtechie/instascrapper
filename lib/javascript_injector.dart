class JavaScriptInjector {
  /// Closes the Instagram share popup
  static String get closeSharePopupScript => '''
    (function() {
      try {
        console.log('🔍 Looking for close button in share popup...');
        
        var closeButton = null;
        
        // Strategy 1: Look for the exact close button structure from your HTML
        console.log('🔍 Strategy 1: Looking for exact close button structure...');
        
        // Find the specific close button with exact classes
        var closeDivs = document.querySelectorAll('div.x6s0dn4.x78zum5.x19l4sor.x1c4vz4f.x2lah0s.xl56j7k');
        
        for (var i = 0; i < closeDivs.length; i++) {
          var closeDiv = closeDivs[i];
          
          // Check if this div contains the close button structure
          var closeButtonInner = closeDiv.querySelector('div[aria-label="Close"][role="button"]');
          var closeSvg = closeDiv.querySelector('svg[aria-label="Close"]');
          
          if (closeButtonInner || closeSvg) {
            // Find the clickable element - could be the inner div or the outer container
            closeButton = closeButtonInner || closeDiv;
            console.log('✅ Found close button via exact structure');
            break;
          }
        }
        
        // Strategy 2: Look for the inner close button with exact classes
        if (!closeButton) {
          console.log('🔍 Strategy 2: Looking for inner close button...');
          var innerCloseBtns = document.querySelectorAll('div.x1i10hfl.x972fbf.x10w94by.x1qhh985.x14e42zd.x9f619.x3ct3a4.xdj266r.x14z9mp.xat24cr.x1lziwak.x16tdsg8.x1hl2dhg.xggy1nq.x1a2a7pz.x6s0dn4.xjbqb8w.x1ejq31n.x18oe1m7.x1sy0etr.xstzfhl.x1ypdohk.x78zum5.xl56j7k.xcdnw81.xexx8yu.xyri2b.x18d9i69.x1c1uobl[role="button"][aria-label="Close"]');
          
          if (innerCloseBtns.length > 0) {
            closeButton = innerCloseBtns[0];
            console.log('✅ Found close button via inner button classes');
          }
        }
        
        // Strategy 3: Look for close SVG with exact line pattern from your HTML
        if (!closeButton) {
          console.log('🔍 Strategy 3: Looking for close SVG with exact lines...');
          var closeSvgs = document.querySelectorAll('svg[aria-label="Close"]');
          
          for (var j = 0; j < closeSvgs.length; j++) {
            var svg = closeSvgs[j];
            var lines = svg.querySelectorAll('line');
            
            // Check for the exact line pattern from your HTML (X pattern with specific coordinates)
            var hasCorrectLines = false;
            if (lines.length >= 2) {
              var line1 = lines[0];
              var line2 = lines[1];
              
              // Check for the crossing lines pattern: 21,3 to 3,21 and 21,21 to 3,3
              if ((line1.getAttribute('x1') === '21' && line1.getAttribute('y1') === '3' && 
                   line1.getAttribute('x2') === '3' && line1.getAttribute('y2') === '21') ||
                  (line2.getAttribute('x1') === '21' && line2.getAttribute('y1') === '21' && 
                   line2.getAttribute('x2') === '3' && line2.getAttribute('y2') === '3')) {
                hasCorrectLines = true;
              }
            }
            
            if (hasCorrectLines) {
              // Find the clickable parent
              closeButton = svg.closest('div[role="button"]') || 
                           svg.closest('[role="button"]') || 
                           svg.closest('button');
              
              if (closeButton) {
                console.log('✅ Found close button via exact SVG line pattern');
                break;
              }
            }
          }
        }
        
        // Strategy 4: Fallback - Look for close button by aria-label
        if (!closeButton) {
          console.log('🔍 Strategy 4: Fallback close button search...');
          var closeSvgs = document.querySelectorAll('svg[aria-label="Close"], svg[aria-label="close"], svg[aria-label="Fermer"]');
          
          for (var k = 0; k < closeSvgs.length; k++) {
            var svg = closeSvgs[k];
            var lines = svg.querySelectorAll('line');
            
            // Check if this is the close button (has two crossing lines)
            if (lines.length >= 2) {
              closeButton = svg.closest('[role="button"]') || svg.closest('button');
              if (closeButton) {
                console.log('✅ Found close button by aria-label with crossing lines');
                break;
              }
            }
          }
        }
        
        // Strategy 5: Look for X icon patterns in SVG paths
        if (!closeButton) {
          console.log('🔍 Strategy 5: Looking for X icon patterns...');
          var allSvgs = document.querySelectorAll('svg');
          
          for (var l = 0; l < allSvgs.length; l++) {
            var svg = allSvgs[l];
            var paths = svg.querySelectorAll('path');
            var lines = svg.querySelectorAll('line');
            
            // Check for X pattern in paths
            for (var m = 0; m < paths.length; m++) {
              var d = paths[m].getAttribute('d');
              if (d && (d.includes('M18 6L6 18') || // Common X pattern
                       d.includes('M6 6l12 12') ||
                       d.includes('m6 6 12 12'))) {
                closeButton = svg.closest('[role="button"]') || svg.closest('button');
                if (closeButton) {
                  console.log('✅ Found close button by X path pattern');
                  break;
                }
              }
            }
            
            if (closeButton) break;
            
            // Check for X pattern in lines (two crossing lines)
            if (lines.length >= 2) {
              var line1 = lines[0];
              var line2 = lines[1];
              
              if (line1 && line2) {
                var x1 = line1.getAttribute('x1');
                var y1 = line1.getAttribute('y1');
                var x2 = line1.getAttribute('x2');
                var y2 = line1.getAttribute('y2');
                
                // Simple check for diagonal lines (X pattern)
                if (x1 && y1 && x2 && y2 && x1 !== x2 && y1 !== y2) {
                  closeButton = svg.closest('[role="button"]') || svg.closest('button');
                  if (closeButton) {
                    console.log('✅ Found close button by crossing lines pattern');
                    break;
                  }
                }
              }
            }
          }
        }
        
        // Strategy 6: Look in modal/dialog container for top-right positioned button
        if (!closeButton) {
          console.log('🔍 Strategy 6: Looking in dialog container...');
          var dialog = document.querySelector('[role="dialog"]') || 
                      document.querySelector('.modal') ||
                      document.querySelector('div[style*="position: fixed"]');
          
          if (dialog) {
            var dialogButtons = dialog.querySelectorAll('button, [role="button"]');
            
            // Usually close button is in top area and has SVG
            for (var n = 0; n < dialogButtons.length; n++) {
              var btn = dialogButtons[n];
              var rect = btn.getBoundingClientRect();
              var svg = btn.querySelector('svg');
              
              // Look for buttons in top area with SVG (likely close button)
              if (svg && rect.top < window.innerHeight * 0.3) {
                closeButton = btn;
                console.log('✅ Found close button in dialog top area');
                break;
              }
            }
          }
        }
        
        // Strategy 7: Look for any button with × or close text
        if (!closeButton) {
          console.log('🔍 Strategy 7: Looking for close text patterns...');
          var allButtons = document.querySelectorAll('button, [role="button"]');
          
          for (var p = 0; p < allButtons.length; p++) {
            var btn = allButtons[p];
            var text = (btn.textContent || btn.innerText || '').trim();
            
            if (text === '×' || text === '✕' || text === 'Close' || 
                text === 'close' || text === 'Fermer' || text === 'Schließen') {
              closeButton = btn;
              console.log('✅ Found close button by text:', text);
              break;
            }
          }
        }
        
        if (closeButton) {
          console.log('🔒 Clicking close button...');
          
          // Try multiple click methods for reliability
          try {
            closeButton.click();
            console.log('✅ Standard close click succeeded');
          } catch (e1) {
            try {
              var clickEvent = new MouseEvent('click', {
                bubbles: true,
                cancelable: true,
                view: window
              });
              closeButton.dispatchEvent(clickEvent);
              console.log('✅ Close dispatch event succeeded');
            } catch (e2) {
              closeButton.focus();
              var enterEvent = new KeyboardEvent('keydown', {
                key: 'Enter',
                code: 'Enter',
                bubbles: true
              });
              closeButton.dispatchEvent(enterEvent);
              console.log('✅ Close enter key event succeeded');
            }
          }
          
          return 'Share popup closed successfully';
        }
        
        console.log('❌ Close button not found with any strategy');
        return 'Close button not found';
        
      } catch (error) {
        console.error('❌ Error closing popup:', error);
        return 'Error: ' + error.message;
      }
    })();
  ''';

  /// Injects a download button above the like button in Instagram posts with silent automation
  static String get injectDownloadButtonScript => '''
    (function() {
      try {
        console.log('🚀 Starting download button injection...');
        
        // Remove any existing custom download buttons first
        var existingBtns = document.querySelectorAll('[id^="custom-download-btn"]');
        existingBtns.forEach(function(btn) {
          if (btn._repositionInterval) {
            clearInterval(btn._repositionInterval);
          }
          btn.remove();
        });
        
        var buttonsCreated = 0;
        
        // Find all articles (posts/reels containers) - including reel page containers
        var articles = document.querySelectorAll('article, [role="presentation"] > div, section > div > div > div, main section > div > div');
        console.log('📄 Found', articles.length, 'potential post containers');
        
        // Also specifically look for reel containers
        var reelContainers = document.querySelectorAll('div[style*="transform"], div[style*="translate"], div > video');
        reelContainers.forEach(function(container) {
          // Find the parent container that likely contains the buttons
          var parent = container.closest('div[role]') || container.parentElement?.parentElement || container.parentElement;
          if (parent && !Array.from(articles).includes(parent)) {
            articles = Array.from(articles).concat([parent]);
          }
        });
        
        console.log('📄 After adding reel containers, found', articles.length, 'total containers');
        
        articles.forEach(function(article, index) {
          // Skip if this article already has a download button
          if (article.querySelector('[id^="custom-download-btn"]')) {
            return;
          }
          
          // Skip if article is too small (likely not a post container)
          var rect = article.getBoundingClientRect();
          if (rect.width < 100 || rect.height < 100) {
            return;
          }
          
          var likeButton = null;
          var shareButton = null;
          
          // Look for like button within this article
          var likeSvgs = article.querySelectorAll('svg[aria-label="Like"]');
          for (var i = 0; i < likeSvgs.length; i++) {
            var svg = likeSvgs[i];
            var paths = svg.querySelectorAll('path');
            
            for (var j = 0; j < paths.length; j++) {
              var path = paths[j];
              var d = path.getAttribute('d');
              
              // Check for the exact like button path
              if (d && d.includes('M16.792 3.904A4.989 4.989 0 0 1 21.5 9.122')) {
                likeButton = svg.closest('button') || svg.closest('[role="button"]');
                console.log('✅ Found like button in article', index);
                break;
              }
            }
            if (likeButton) break;
          }
          
          // Look for share button within this article for positioning reference
          var shareSvgs = article.querySelectorAll('svg[aria-label="Share"]');
          for (var k = 0; k < shareSvgs.length; k++) {
            var svg = shareSvgs[k];
            // Check for share button by looking for the specific path pattern
            var lines = svg.querySelectorAll('line');
            var polygons = svg.querySelectorAll('polygon');
            
            if (lines.length > 0 && polygons.length > 0) {
              shareButton = svg.closest('button') || svg.closest('[role="button"]');
              if (shareButton) {
                console.log('✅ Found share button in article', index);
                break;
              }
            }
          }
          
          // Use either like button or share button for positioning
          var referenceButton = likeButton || shareButton;
          
          // If no buttons found, check if this container has video (likely a reel)
          if (!referenceButton && article.querySelector('video')) {
            console.log('🎬 Found video container, creating download button anyway for article', index);
            referenceButton = article; // Use the container itself as reference
          }
          
          if (referenceButton) {
            console.log('🎯 Creating download button for article', index);
            
            // Create unique download button for this post/reel
            var downloadBtn = document.createElement('button');
            var buttonId = 'custom-download-btn-' + index + '-' + Date.now();
            downloadBtn.id = buttonId;
            downloadBtn.innerHTML = '⬇️';
            
            // Position relative to the article container, not fixed to viewport
            downloadBtn.style.cssText = `
              position: absolute;
              top: 10px;
              right: 10px;
              z-index: 999999;
              background: linear-gradient(45deg, #833ab4, #fd1d1d, #fcb045);
              color: white;
              border: 2px solid rgba(255,255,255,0.8);
              padding: 8px 12px;
              border-radius: 20px;
              font-size: 16px;
              font-weight: bold;
              cursor: pointer;
              box-shadow: 0 4px 20px rgba(0,0,0,0.6);
              backdrop-filter: blur(10px);
              transition: all 0.3s ease;
              font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
              min-width: 44px;
              min-height: 44px;
              text-align: center;
              display: flex;
              align-items: center;
              justify-content: center;
            `;
            
            // Hover effects
            downloadBtn.onmouseover = function() {
              if (!this.disabled) {
                this.style.transform = 'scale(1.1)';
                this.style.boxShadow = '0 6px 25px rgba(0,0,0,0.7)';
                this.innerHTML = '⬇️ Download';
                this.style.padding = '8px 16px';
                this.style.minWidth = '120px';
              }
            };
            
            downloadBtn.onmouseout = function() {
              if (!this.disabled) {
                this.style.transform = 'scale(1)';
                this.style.boxShadow = '0 4px 20px rgba(0,0,0,0.6)';
                this.innerHTML = '⬇️';
                this.style.padding = '8px 12px';
                this.style.minWidth = '44px';
              }
            };
            
            downloadBtn.onclick = function(e) {
              e.preventDefault();
              e.stopPropagation();
              console.log('🎬 Download button clicked - starting silent automation for article', index);
              
              // Update button to show processing
              this.innerHTML = '🔄';
              this.disabled = true;
              this.style.background = 'linear-gradient(45deg, #4CAF50, #45a049)';
              this.style.transform = 'scale(0.95)';
              
              // Add rotating animation
              this.style.animation = 'spin 1s linear infinite';
              
              // Add CSS for rotation if not exists
              if (!document.getElementById('download-btn-styles')) {
                var style = document.createElement('style');
                style.id = 'download-btn-styles';
                style.textContent = `
                  @keyframes spin {
                    0% { transform: rotate(0deg) scale(0.95); }
                    100% { transform: rotate(360deg) scale(0.95); }
                  }
                `;
                document.head.appendChild(style);
              }
              
              // Notify Flutter that download was requested
              if (window.flutter_inappwebview && window.flutter_inappwebview.callHandler) {
                window.flutter_inappwebview.callHandler('downloadRequested', {
                  articleIndex: index,
                  buttonId: buttonId
                });
              }
              
              // Find and click the share button in this specific article
              var shareBtn = article.querySelector('svg[aria-label="Share"]');
              if (shareBtn) {
                var shareClickTarget = shareBtn.closest('button') || shareBtn.closest('[role="button"]');
                if (shareClickTarget) {
                  console.log('📤 Auto-clicking share button for silent download - article', index);
                  shareClickTarget.click();
                  
                  // Set up success/failure timeout
                  setTimeout(() => {
                    // Reset button after 10 seconds if still processing
                    if (this.disabled && this.innerHTML === '🔄') {
                      this.innerHTML = '✅';
                      this.style.background = 'linear-gradient(45deg, #4CAF50, #45a049)';
                      this.style.animation = 'none';
                      this.style.transform = 'scale(1)';
                      
                      setTimeout(() => {
                        this.innerHTML = '⬇️';
                        this.disabled = false;
                        this.style.background = 'linear-gradient(45deg, #833ab4, #fd1d1d, #fcb045)';
                      }, 2000);
                    }
                  }, 10000);
                  
                } else {
                  console.log('❌ Share button not clickable for article', index);
                  this.innerHTML = '❌';
                  this.style.background = 'linear-gradient(45deg, #ff4444, #cc0000)';
                  this.style.animation = 'none';
                  this.style.transform = 'scale(1)';
                  
                  setTimeout(() => {
                    this.innerHTML = '⬇️';
                    this.disabled = false;
                    this.style.background = 'linear-gradient(45deg, #833ab4, #fd1d1d, #fcb045)';
                  }, 2000);
                }
              } else {
                console.log('❌ Share button not found for article', index);
                this.innerHTML = '❌';
                this.style.background = 'linear-gradient(45deg, #ff4444, #cc0000)';
                this.style.animation = 'none';
                this.style.transform = 'scale(1)';
                
                setTimeout(() => {
                  this.innerHTML = '⬇️';
                  this.disabled = false;
                  this.style.background = 'linear-gradient(45deg, #833ab4, #fd1d1d, #fcb045)';
                }, 2000);
              }
            };
            
            // Make sure the article has relative positioning
            var articleComputedStyle = window.getComputedStyle(article);
            if (articleComputedStyle.position === 'static') {
              article.style.position = 'relative';
            }
            
            // Append to the article container
            article.appendChild(downloadBtn);
            buttonsCreated++;
            
            console.log('✅ Silent download button created for article', index, 'with ID:', buttonId);
          } else {
            console.log('❌ No reference button found for article', index);
          }
        });
        
        console.log('🎉 Total silent download buttons created:', buttonsCreated);
        return 'Created ' + buttonsCreated + ' silent download buttons';
        
      } catch (error) {
        console.error('❌ Error injecting download button:', error);
        return 'Error: ' + error.message;
      }
    })();
  ''';

  /// Resets the download button text and state
  static String get resetDownloadButtonScript => '''
    (function() {
      var downloadBtns = document.querySelectorAll('[id^="custom-download-btn"]');
      downloadBtns.forEach(function(btn) {
        if (btn) {
          btn.innerHTML = '⬇️';
          btn.disabled = false;
          btn.style.background = 'linear-gradient(45deg, #833ab4, #fd1d1d, #fcb045)';
          btn.style.animation = 'none';
          btn.style.transform = 'scale(1)';
        }
      });
      return 'All download buttons reset';
    })();
  ''';
}