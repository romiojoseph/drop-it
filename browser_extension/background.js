// The bridge only accepts this extension's pinned origin (see the "key"
// field in manifest.json and AppConstants.localBridgeExtensionOrigin).
const BRIDGE_URL = 'http://127.0.0.1:47832/add';
const NATIVE_HOST_NAME = 'com.dropit.native_host';

async function flashBadge(tabId, text, color) {
  await chrome.action.setBadgeBackgroundColor({ tabId, color });
  await chrome.action.setBadgeText({ tabId, text });
  setTimeout(() => {
    chrome.action.setBadgeText({ tabId, text: '' }).catch(() => {});
  }, 2000);
}

chrome.action.onClicked.addListener(async (tab) => {
  if (!tab?.id || !tab.url) return;

  let tabUrl;
  try {
    const parsed = new URL(tab.url);
    if (parsed.protocol !== 'http:' && parsed.protocol !== 'https:') return;
    tabUrl = parsed.href;
  } catch {
    return;
  }

  let title = tab.title || '';
  let description = '';

  try {
    const [result] = await chrome.scripting.executeScript({
      target: { tabId: tab.id },
      func: () => {
        const meta =
          document.querySelector('meta[name="description"]') ||
          document.querySelector('meta[property="og:description"]') ||
          document.querySelector('meta[name="twitter:description"]');
        return {
          title: document.title || '',
          description: meta ? (meta.getAttribute('content') || '').trim() : '',
        };
      },
    });
    if (result?.result) {
      title = result.result.title || title;
      description = result.result.description || '';
    }
  } catch {
    // Fallback to tab.title if scripting injection is restricted.
  }

  try {
    const res = await fetch(BRIDGE_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ url: tabUrl, title, description }),
    });
    if (res.ok) {
      await flashBadge(tab.id, 'OK', '#28C840');
    } else {
      await flashBadge(tab.id, 'ERR', '#FF5F57');
    }
  } catch {
    const bytes = new TextEncoder().encode(
      JSON.stringify({ url: tabUrl, title, description }),
    );
    const binary = Array.from(bytes, (byte) => String.fromCharCode(byte)).join(
      '',
    );
    const payload = btoa(binary)
      .replaceAll('+', '-')
      .replaceAll('/', '_')
      .replace(/=+$/, '');
    try {
      const response = await chrome.runtime.sendNativeMessage(
        NATIVE_HOST_NAME,
        { payload },
      );
      await flashBadge(
        tab.id,
        response?.ok ? 'OPEN' : 'ERR',
        response?.ok ? '#28C840' : '#FF5F57',
      );
    } catch {
      await flashBadge(tab.id, 'ERR', '#FF5F57');
    }
  }
});
