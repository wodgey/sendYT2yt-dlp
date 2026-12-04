const HOST_NAME = "com.sendyt2ytdlp";
const LINK_MENU_ID = "send-youtube-link-to-ytdlp";
const PAGE_MENU_ID = "send-youtube-page-to-ytdlp";
const MENU_TITLE = "Send to yt-dlp (choose download type)";

const LINK_PATTERNS = [
  "*://youtube.com/*",
  "*://www.youtube.com/*",
  "*://m.youtube.com/*",
  "*://youtu.be/*"
];

const PAGE_PATTERNS = [
  "*://youtube.com/watch*",
  "*://www.youtube.com/watch*",
  "*://m.youtube.com/watch*",
  "*://youtube.com/shorts/*",
  "*://www.youtube.com/shorts/*",
  "*://m.youtube.com/shorts/*"
];

console.log("[sendYT] Background script loaded");

function createMenu(props) {
  browser.contextMenus.create(props, () => {
    if (browser.runtime.lastError) {
      console.error("[sendYT] Menu creation failed:", props.id, browser.runtime.lastError.message);
    } else {
      console.log("[sendYT] Context menu ready:", props.id);
    }
  });
}

// Runs on every load, so reloading the add-on always rebuilds the menus.
browser.contextMenus.removeAll().then(() => {
  // Right-click on a link (thumbnails, titles, sidebar previews).
  createMenu({
    id: LINK_MENU_ID,
    title: MENU_TITLE,
    contexts: ["link"],
    targetUrlPatterns: LINK_PATTERNS
  });
  // Right-click on the video page or the player (Shift+right-click over the player).
  createMenu({
    id: PAGE_MENU_ID,
    title: MENU_TITLE,
    contexts: ["page", "video"],
    documentUrlPatterns: PAGE_PATTERNS
  });
});

function flash(tab, text, color) {
  if (!tab || tab.id === undefined) return;
  const tabId = tab.id;
  browser.browserAction.setBadgeBackgroundColor({ color, tabId }).catch(() => {});
  browser.browserAction.setBadgeText({ text, tabId }).catch(() => {});
  setTimeout(() => {
    browser.browserAction.setBadgeText({ text: "", tabId }).catch(() => {});
  }, 2500);
}

async function sendToHost(url, tab) {
  if (!url) {
    console.error("[sendYT] No URL to send");
    flash(tab, "!", "#d70022");
    return;
  }
  console.log("[sendYT] Sending to native host:", url);
  try {
    const result = await browser.runtime.sendNativeMessage(HOST_NAME, { url: url });
    console.log("[sendYT] Native host response:", result);
    if (!result || !result.ok) {
      console.error("[sendYT] Launcher error:", result && result.error ? result.error : "Unknown native host error");
      flash(tab, "!", "#d70022");
    } else {
      flash(tab, "OK", "#058b00");
    }
  } catch (error) {
    console.error("[sendYT] Native messaging failed:", error);
    flash(tab, "!", "#d70022");
  }
}

browser.contextMenus.onClicked.addListener((info, tab) => {
  if (info.menuItemId === LINK_MENU_ID && info.linkUrl) {
    sendToHost(info.linkUrl, tab);
  } else if (info.menuItemId === PAGE_MENU_ID) {
    sendToHost(info.pageUrl || (tab && tab.url), tab);
  }
});

// Toolbar button: send the current tab's URL.
browser.browserAction.onClicked.addListener((tab) => {
  sendToHost(tab.url, tab);
});
