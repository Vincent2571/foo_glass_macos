# Mac Glass for foobar2000

Experimental full-window native glass effect for foobar2000 2.x on macOS.

## Install

1. Open foobar2000 → Preferences → Components.
2. Click `+` and select `foo_glass_macos.component`.
3. Restart foobar2000.

The effect is enabled by default. Toggle it from View → Full Window Glass.

## Notes

This component modifies foobar2000's private AppKit view hierarchy because the public SDK does not expose host-theme APIs. It makes standard scroll, table, text, box, layer, titlebar, and window backgrounds transparent and places an `NSVisualEffectView` behind the full content area. A future foobar2000 update may require compatibility changes.

## Build

Run `./script/build_and_run.sh --verify`. The Apple Silicon component is staged in `dist/`.
