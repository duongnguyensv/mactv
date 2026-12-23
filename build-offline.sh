#!/bin/bash
set -euo pipefail

app="${BUILD_DIR:-build}/GoTV Offline.app"
glib=$(brew --prefix glib)
pcre2=$(brew --prefix pcre2)
gettext=$(brew --prefix gettext)
export PKG_CONFIG_PATH="$glib/lib/pkgconfig:$pcre2/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
read -r -a include_flags <<< "$(pkg-config --cflags gio-2.0)"

sources=()
for source in engine/*.c; do
    case "$source" in
        engine/learn.c|engine/update.c) continue ;;
    esac
    sources+=("$source")
done

mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources/data"
cp macos/Info.plist "$app/Contents/"
cp data/{dict-*.txt,config,macros.txt,emojis.txt} "$app/Contents/Resources/data/"
cp LICENSE "$app/Contents/Resources/"

clang -O2 -Wl,-dead_strip -Iengine "${include_flags[@]}" \
    "${sources[@]}" macos/*.m -framework Carbon -framework Cocoa -framework InputMethodKit \
    "$glib/lib/libglib-2.0.a" "$pcre2/lib/libpcre2-8.a" "$gettext/lib/libintl.a" \
    -liconv -o "$app/Contents/MacOS/GoTV"

minimum=$(xcrun vtool -show-build "$app/Contents/MacOS/GoTV" | awk '$1 == "minos" { print $2 }')
if [[ -n "$minimum" ]]; then
    plutil -replace LSMinimumSystemVersion -string "$minimum" "$app/Contents/Info.plist"
fi
codesign --force --sign - "$app"
codesign --verify --strict "$app"
