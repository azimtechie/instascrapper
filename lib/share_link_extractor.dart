class ShareLinkExtractor {
  /// Extracts share link by automating Instagram's share functionality
  static String get extractShareLinkScript => '''
    (async function() {
      try {
        console.log('🔍 Starting share link extraction process...');
        
        // Step 1: Find and click the share button with updated selectors
        var shareButton = null;
        
        // First try to find by the specific structure you provided
        console.log('🔍 Looking for share button with role="button" and SVG...');
        var roleButtons = document.querySelectorAll('div[role="button"]');
        
        for (var i = 0; i < roleButtons.length; i++) {
          var btn = roleButtons[i];
          var svg = btn.querySelector('svg[aria-label="Share"]');
          if (svg) {
            shareButton = btn;
            console.log('✅ Found share button with role="button" structure!');
            break;
          }
        }
        
        // Fallback selectors
        if (!shareButton) {
          console.log('🔍 Trying fallback share button selectors...');
          var selectors = [
            'svg[aria-label="Share"]',
            'button[aria-label="Share"]',
            'button[aria-label*="Share"]',
            '[data-testid="share-button"]'
          ];
          
          for (var j = 0; j < selectors.length; j++) {
            var element = document.querySelector(selectors[j]);
            if (element) {
              if (element.tagName === 'SVG') {
                shareButton = element.closest('button') || element.closest('div[role="button"]');
              } else {
                shareButton = element;
              }
              
              if (shareButton) {
                console.log('✅ Share button found with selector:', selectors[j]);
                break;
              }
            }
          }
        }
        
        if (!shareButton) {
          throw new Error('Share button not found');
        }
        
        console.log('✅ Share button found, clicking...');
        shareButton.click();
        
        // Step 2: Wait longer for share dialog and find copy link button with new detection
        console.log('⏳ Waiting for share dialog to load...');
        await new Promise(resolve => setTimeout(resolve, 3000)); // Increased wait time
        
        var copyLinkButton = null;
        var attempts = 0;
        var maxAttempts = 25; // Increased attempts
        
        while (!copyLinkButton && attempts < maxAttempts) {
          console.log(`🔍 Attempt \${attempts + 1} to find copy link button...`);
          
          // First try to find by the specific SVG structure you provided
          var copyLinkSvgs = document.querySelectorAll('svg[aria-label="Copy Link"]');
          if (copyLinkSvgs.length > 0) {
            for (var k = 0; k < copyLinkSvgs.length; k++) {
              var svg = copyLinkSvgs[k];
              copyLinkButton = svg.closest('div[class*="html-div"]') || svg.closest('button') || svg.closest('div[role="button"]');
              if (copyLinkButton) {
                console.log('✅ Found copy link button via SVG aria-label!');
                break;
              }
            }
          }
          
          // Try to find by the span text "Copy Link"
          if (!copyLinkButton) {
            var spanElements = document.querySelectorAll('span');
            for (var l = 0; l < spanElements.length; l++) {
              var span = spanElements[l];
              var text = span.textContent || span.innerText || '';
              if (text.trim() === 'Copy Link') {
                copyLinkButton = span.closest('div[class*="html-div"]') || span.closest('button') || span.closest('div[role="button"]');
                if (copyLinkButton) {
                  console.log('✅ Found copy link button via span text: "Copy Link"');
                  break;
                }
              }
            }
          }
          
          // Fallback: search by any element containing "copy" and "link"
          if (!copyLinkButton) {
            var allElements = document.querySelectorAll('button, div[role="button"], div, span');
            for (var m = 0; m < allElements.length; m++) {
              var elem = allElements[m];
              var text = elem.textContent || elem.innerText || '';
              var ariaLabel = elem.getAttribute('aria-label') || '';
              
              if ((text.toLowerCase().includes('copy') && text.toLowerCase().includes('link')) ||
                  (ariaLabel.toLowerCase().includes('copy') && ariaLabel.toLowerCase().includes('link'))) {
                copyLinkButton = elem;
                console.log('✅ Found copy link button via text/aria-label: "' + (text || ariaLabel) + '"');
                break;
              }
            }
          }
          
          if (!copyLinkButton) {
            await new Promise(resolve => setTimeout(resolve, 800)); // Longer wait between attempts
            attempts++;
          }
        }
        
        if (!copyLinkButton) {
          throw new Error('Copy link button not found after ' + maxAttempts + ' attempts');
        }
        
        console.log('✅ Copy link button found, clicking...');
        copyLinkButton.click();
        
        // Step 3: Wait longer for link to be copied
        await new Promise(resolve => setTimeout(resolve, 1500));
        
        var pageUrl = window.location.href;
        console.log('📋 Current page URL:', pageUrl);
        
        var copiedLink = '';
        try {
          if (navigator.clipboard && navigator.clipboard.readText) {
            copiedLink = await navigator.clipboard.readText();
            console.log('📋 Clipboard content:', copiedLink);
          }
        } catch (clipboardError) {
          console.log('⚠️ Clipboard read failed (expected):', clipboardError.message);
          copiedLink = pageUrl;
        }
        
        try {
          var closeButton = document.querySelector('button[aria-label="Close"]') ||
                           document.querySelector('svg[aria-label="Close"]')?.closest('button') ||
                           document.querySelector('[data-testid="modal-close-button"]');
          if (closeButton) {
            console.log('🔄 Closing share dialog...');
            closeButton.click();
          }
        } catch (closeError) {
          console.log('⚠️ Could not close share dialog:', closeError.message);
        }
        
        var result = {
          success: true,
          shareLink: copiedLink || pageUrl,
          pageUrl: pageUrl,
          timestamp: Date.now()
        };
        
        console.log('✅ Share link extraction completed:', result);
        return JSON.stringify(result);
        
      } catch (error) {
        console.error('❌ Share link extraction failed:', error);
        return JSON.stringify({
          success: false,
          error: error.message,
          pageUrl: window.location.href,
          timestamp: Date.now()
        });
      }
    })();
  ''';
}