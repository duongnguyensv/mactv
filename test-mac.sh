#!/bin/bash
set -eu
mkdir -p build
sed -n '/^- (void)resetWord {/,/^\/\* ---/{ /^\/\* ---/!p; }' macos/GoTVInputController.m >build/logic.inc
clang -O2 -Wl,-dead_strip -Iengine $(pkg-config --cflags gio-2.0) $(ls engine/*.c | grep -Ev '/(learn|update).c') tests/offline.m -framework Carbon -framework Cocoa -framework InputMethodKit /opt/homebrew/opt/glib/lib/libglib-2.0.a /opt/homebrew/opt/pcre2/lib/libpcre2-8.a /opt/homebrew/opt/gettext/lib/libintl.a -liconv -o build/unit
build/unit
