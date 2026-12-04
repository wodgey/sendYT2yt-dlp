# sendYT2yt-dlp

A Firefox extension that adds a right-click menu item to YouTube links and hands the link to your own yt-dlp batch file on Windows.

It does not download anything itself and never modifies your batch file, so you keep whatever format menu, folders and post-processing you already have.

## How it works

1. Right-click a YouTube link in Firefox and choose **Send to yt-dlp (choose download type)**.
2. The extension sends the URL to a small native-messaging host, `SendYtNativeHost.exe`.
3. The host validates the URL and starts your batch file in its own console window, passing the URL as the first argument (`%~1`).

## Requirements

- Windows 10 or 11, x64
- Firefox 140 or newer
- yt-dlp (plus ffmpeg if your script merges or converts)
- A batch file that takes the URL as its first argument
- To build from source: the .NET 9 SDK (the published host is self-contained and needs no .NET install)

A minimal batch file looks like this:

    @echo off
    yt-dlp --no-playlist -P "%USERPROFILE%\Videos" "%~1"
    pause

## Install

1. Build the host (skip this if you downloaded a release):

        dotnet publish native-host\SendYtNativeHost.csproj -c Release -r win-x64 --self-contained true -o native-host\publish

2. Run the installer from the project folder. A file picker opens so you can choose your batch file:

        powershell -NoProfile -ExecutionPolicy Bypass -File install-host.ps1

   To skip the picker, pass `-BatPath "C:\path\to\your.bat"`.

3. Install the extension in Firefox. From a release, download the `.xpi`, open `about:addons`, click the gear icon, choose **Install Add-on From File** and select it. It is signed by Mozilla, so it stays installed across restarts.

   Building from source instead? Open `about:debugging#/runtime/this-firefox`, click **Load Temporary Add-on** and select `extension\manifest.json`. Temporary add-ons are removed when Firefox restarts.

The installer works per user (no administrator rights). It copies the host to `%LOCALAPPDATA%\sendYT2yt_dlp_native`, writes `config.json` there with your batch file path, and registers the host under `HKCU\Software\Mozilla\NativeMessagingHosts\com.sendyt2ytdlp`.

## Usage

There are three ways to send a video. Each opens your batch file in its own window.

- **Right-click a link** to a YouTube video (thumbnail, title or sidebar preview) and choose **Send to yt-dlp (choose download type)**.
- **On a video page**, right-click the page background, or Shift+right-click the player (YouTube shows its own menu over the player, and Shift brings up Firefox's), and choose the same item.
- **Click the toolbar button** on a YouTube video page. A green `OK` badge means the host accepted the link and a red `!` means it was rejected. If you can't see the button, pin it from the Extensions (puzzle) menu.

Only `youtube.com`, `www.youtube.com`, `m.youtube.com` and `youtu.be` links are accepted.

## Changing the batch file

Run the installer again and pick the new file. Your previous batch file is never touched.

## Security

- Only `http` and `https` links on the four YouTube hosts above are accepted.
- The URL is normalised and checked against a strict character allowlist before it is passed to `cmd.exe`, so a crafted link cannot inject commands.
- The extension asks for `activeTab`, so it can read the current tab's URL only when you click the toolbar button or the menu item.
- The host reads only the URL from Firefox's message. The batch file path comes from your local `config.json`.
- Nothing is sent over the network by this project, and it needs no administrator rights.
- The host executable is unsigned, so Windows SmartScreen may warn the first time it runs.

## Troubleshooting

- **No menu item:** it appears on links to YouTube videos and on YouTube watch and Shorts pages. Check that the extension is loaded in `about:debugging`, and that you are not in a private window (temporary add-ons don't run there by default).
- **The button flashes a red `!`:** the page is not a YouTube video page, or the host rejected the link. Check the console as described below.
- **See what happened:** in `about:debugging`, click **Inspect** on the extension and open its Console. Lines starting with `[sendYT]` show the URL sent and the host's reply.
- **`Native host configuration not found`:** run the installer again.
- **`Configured batch file not found`:** the batch file was moved or renamed; run the installer again and pick it.
- **`Unsupported YouTube URL`:** the link was not on an accepted YouTube host.
- **The console window opens and closes at once:** run your batch file by hand with a URL to see its error.

## Uninstall

    powershell -NoProfile -ExecutionPolicy Bypass -File uninstall-host.ps1

This removes the registry entry and the installed host folder. It never deletes your batch file, and it refuses to run if your batch file lives inside the install folder. Then remove the extension in `about:addons`.

## Examples

`examples/adb_push_Download.bat` is an optional companion script that is not needed by the extension. It copies a finished download to an Android phone over adb, picks the phone folder from the file type (Movies, Music, Audiobooks or Download) and cleans the file name first. Your own batch file can call it after a download, for example with yt-dlp's `--exec "after_move:C:\path\to\adb_push_Download.bat {}"`. It needs adb on your PATH and USB debugging enabled on the phone.

## License

MIT. See `LICENSE`.
