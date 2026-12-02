const HOST_NAME = "com.sendyt2ytdlp";
const MENU_ID = "send-youtube-to-ytdlp";

console.log("[sendYT] Background script loaded");

// Runs on every load, so reloading the add-on always rebuilds the menu.
browser.contextMenus.removeAll().then(() => {
  browser.contextMenus.create({
    id: MENU_ID,
    title: "Send to yt-dlp (choose download type)",
    contexts: ["link"],
    targetUrlPatterns: [
      "*://youtube.com/*",
      "*://www.youtube.com/*",
      "*://m.youtube.com/*",
      "*://youtu.be/*"
    ]
  }, () => {
    if (browser.runtime.lastError) {
      console.error("[sendYT] Menu creation failed:", browser.runtime.lastError.message);
    } else {
      console.log("[sendYT] Context menu ready");
    }
  });
});

browser.contextMenus.onClicked.addListener(async (info) => {
  if (info.menuItemId !== MENU_ID || !info.linkUrl) return;

  console.log("[sendYT] Sending to native host:", info.linkUrl);
  try {
    const result = await browser.runtime.sendNativeMessage(HOST_NAME, { url: info.linkUrl });
    console.log("[sendYT] Native host response:", result);
    if (!result || !result.ok) {
      console.error("[sendYT] Launcher error:", result?.error || "Unknown native host error");
    }
  } catch (error) {
    console.error("[sendYT] Native messaging failed:", error);
  }
});
