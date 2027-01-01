# Changelog

## v2.3.0 (January 1, 2027)

- Added a **Windows Setup installer** (`-setup.exe`) alongside the portable `.exe` and `.zip` builds on GitHub Releases: per-user install (no admin prompt), clean upgrades with graceful auto-close (leaving separate Microsoft Store copies untouched), and an uninstall prompt with an unchecked-by-default option to delete saved data.
- Added an option to **hide the system tray icon** under **Customize -> Unit -> Advanced** and the right-click menu (automatically kept on whenever the taskbar widget is hidden).
- Fixed the taskbar meter disappearing after turning a monitor off and back on (dual monitors), display/DPI/work-area changes, session unlocks, or DWM resets, with popup fallback if child attachment fails.
- Improved **StartAllBack** taskbar compatibility and DeskBand avoidance on Windows 10 and Windows 11.
- Fixed speed test upload accounting to roll back bytes from failed upload chunks while preserving healthy parallel-stream traffic.
- Resolved stability, concurrency, proxy, history, autostart (`StartupApproved`), High Contrast menu, and RTL taskbar bugs, and reduced idle memory allocations.

## v2.2.1 (December 28, 2026)

- Fixed a rare image decoding crash (`0xc0000005`) that could close the app during icon or logo redraws.
- Fixed system tray icon recovery after waking from sleep so the tooltip keeps updating reliably.
- Added a delayed wake recovery check so the taskbar widget and tray stay synced after display drivers or Explorer settle.
- Added Windows Restart Manager support (`--tray`) so updates, patches, or unexpected crashes can relaunch WhatsMySpeed quietly in the tray.
- Added a local, size-capped `crash.log` (created only if a panic occurs) to make rare crashes easier to diagnose.

## v2.2.0 (December 24, 2026)

- Added **Network Adapter** selection under **Customize -> Unit -> Advanced** so you can monitor all active connections (Auto) or pick a specific adapter.
- Added a **Refresh** rate option (`1s`, `2s`, `3s`, `5s`) under **Advanced** for calmer live readings.
- Added an **Animation** dropdown under **Advanced** with 10 optional speed-change animations (`Off` by default) and matching live preview animations.
- Updated the **Live Preview** card to match the real taskbar widget layout and spacing more closely.
- Improved dropdown menus with steadier placement and smoother scrolling.
- Reorganized the right-click menu into logical groups, flattened **Unit Lock** and **Decimals** directly into **Speed Unit**, and added **Refresh Rate** and **Network Adapter** submenus.

## v2.1.0 (December 20, 2026)

- Added an **Advanced** section under **Customize -> Unit** and **Speed Unit -> Advanced** in the right-click menu.
- You can now lock the speed unit (`KB/s`, `MB/s`, `GB/s` or `Kbps`, `Mbps`, `Gbps`) instead of always auto-scaling.
- You can now pick how many decimal digits to show (`Auto`, `0`, `0.1`, or `0.12`) to keep tiny background traffic calm and readable.
- Added smooth animations for the **Advanced** menu and hover tooltips.
- Fixed nested submenus in the right-click menu so **Speed Unit -> Advanced** opens cleanly.

## v2.0.0 (December 19, 2026)

- Now works on both Windows 10 and Windows 11.
- Added a **History** section on Home to see hourly data usage, daily totals, and past speed tests, with a toggle to pause recording.
- Added a **Customize** tab to change font, size, opacity, spacing, colors, and pill style with a live preview.
- Added a **Position** tab to move, drag, nudge, or lock the speed meter on the taskbar.
- Added an **About** tab with support links, app rating, update check, and changelog access.
- Added confirmation prompts before clearing history or resetting settings.
- Added hover tooltips for tabs, buttons, and options.
- Added smooth animations for tab switching, toggles, and buttons.
- Updated the right-click menu with arrow styles, **Record History**, **About**, and matching **Reset Position** behavior.
- Updated the app logo for both light and dark themes.
- Improved speed test support for faster internet connections.
- Improved taskbar spacing, arrow alignment, and speed accuracy.
- Lower memory usage after closing the app window or finishing a speed test.
- Speed tests now work with Windows proxy settings.

## v1.0.0 (November 27, 2026)

- First release of WhatsMySpeed.
- Live upload and download speeds on the taskbar.
- Built-in speed test for ping, download, and upload.
- Options for labels, layouts, and Bytes/s or Bits/s.
- Light, Dark, and High Contrast theme support.
- Works on bottom, top, left, and right taskbars, and hides in fullscreen apps.
- Right-click menu, hover tooltip, and Start with Windows option.
