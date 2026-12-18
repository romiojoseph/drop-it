# DropIt Bookmark Manager
DropIt is a Windows desktop link manager built with Flutter. It stores bookmarks locally in SQLite, supports collections, tags, categories, starring/reading queue, trash, per-domain tracker rules, and a local browser bridge for the Chrome/Edge extension in `browser_extension/`.

## Build (Windows)

```powershell
flutter pub get
flutter build windows --release
```

`build.ps1` is a Windows-only interactive build helper (it builds/presents the release executable).

---

The database lives in the application support directory
(`%APPDATA%\Instances\DropIt\dropit.db` on Windows).

## Browser extension

Load `browser_extension/` unpacked via `chrome://extensions` (Developer mode), then use **Save to Drop** or `Alt+Shift+D` on any page. The app listens on `127.0.0.1:47832` while running. On Windows, starting the app registers the browser's per-user Native Messaging host; if the app is closed, the extension can launch it directly and open the same prefilled link form. **Start the app once** after building, then reload the extension so Chrome/Edge picks up its `nativeMessaging` permission.

To delete run `Win + R` and type `regedit` and then paste this in the top search bar

```
Computer\HKEY_CURRENT_USER\Software\Google\Chrome\NativeMessagingHosts
```

and you can delete `com.dropit.native_host`. Open the app again to register again.