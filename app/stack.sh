#!/bin/bash
# Builds and places the tool and both apps. See docs/README.md.
set -euo pipefail
cd "$(dirname "$0")"
identity="Barry Local Code Signing"
# Runs from macOS 26, and is noted as made for macOS 27. Without this line the package manager notes the lowest
# version for both, and macOS 27 can then treat the app as an older one (ADR-003).
versions=(-Xlinker -platform_version -Xlinker macos -Xlinker 26.0 -Xlinker 27.0)

plist() { # name, bundle id
    cat <<XML
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key><string>$1</string>
    <key>CFBundleDisplayName</key><string>$1</string>
    <key>CFBundleExecutable</key><string>$1</string>
    <key>CFBundleIdentifier</key><string>$2</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.7</string>
    <key>CFBundleVersion</key><string>7</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>LSMinimumSystemVersion</key><string>26.0</string>
    <key>LSApplicationCategoryType</key><string>public.app-category.utilities</string>
    <key>NSHighResolutionCapable</key><true/>
    <key>NSQuitAlwaysKeepsWindows</key><false/>
    <key>NSDesktopFolderUsageDescription</key><string>Werf shows and changes the files on your desktop when you open it.</string>
    <key>NSDocumentsFolderUsageDescription</key><string>Werf shows and changes the files in Documents when you open it.</string>
    <key>NSDownloadsFolderUsageDescription</key><string>Werf shows and changes the files in Downloads when you open it.</string>
    <key>NSRemovableVolumesUsageDescription</key><string>Werf shows and changes the files on an external disk when you open it.</string>
    <key>NSNetworkVolumesUsageDescription</key><string>Werf shows and changes the files on a network disk when you open it.</string>
    <key>NSFileProviderDomainUsageDescription</key><string>Werf shows and changes the files in a cloud drive when you open it.</string>
</dict>
</plist>
XML
}

# Signs one thing. macOS can ask a person whether codesign may use the key; that question can
# stand on the screen for ever, so after a minute this says so and stops.
sign() { # path, further words for codesign
    local path=$1
    shift
    codesign --force --options runtime --timestamp=none --sign "$identity" "$@" "$path" &
    local job=$! seconds=0
    while kill -0 $job 2>/dev/null; do
        if [ $((seconds += 1)) -gt 300 ]; then
            kill $job
            echo "macOS waits for a person: allow codesign to use the key \"$identity\" (Always Allow), then run this again." >&2
            exit 1
        fi
        sleep 0.2
    done
    wait $job
    codesign --verify --strict "$path"
}

# Whether what is placed was made from the same files, and its signature is still right.
is_placed() { # path, sum
    [ -e "$1" ] && [ "$(cat "build/.${1##*/}.sum" 2>/dev/null)" = "$2" ] && codesign --verify --strict "$1" 2>/dev/null
}

# Puts an app together beside the old one, signs it, and then takes the place of the old one.
bundle() { # name, bundle id, helper
    local new="build/$1.app.new" sum plugin
    rm -rf "$new"
    mkdir -p "$new/Contents/MacOS" "$new/Contents/Helpers"
    cp "$binaries/$1" "$new/Contents/MacOS/$1"
    # With the hidden files, such as the start file of zsh.
    cp -R Sources/Werf/Resources "$new/Contents/Resources"
    # The colours of code: the package looks for its own parts here.
    cp -R "$binaries/HighlightSwift_HighlightSwift.bundle" "$new/Contents/Resources/"
    find "$new" -name .DS_Store -delete
    # The helper stands in the plugin as well, for Claude Code copies the folder of a plugin (6.13).
    plugin="$new/Contents/Resources/claude/werf/bin"
    mkdir -p "$plugin"
    cp "$binaries/$3" "$new/Contents/Helpers/WerfLink"
    plist "$1" "$2" > "$new/Contents/Info.plist"
    sum=$(cd "$new" && find . -type f -print0 | sort -z | xargs -0 shasum | shasum)
    if is_placed "build/$1.app" "$sum"; then
        rm -rf "$new"
        echo "build/$1.app is up to date."
        return
    fi
    # From the inside out: a signature holds for what is there at that moment.
    sign "$new/Contents/Helpers/WerfLink" --identifier be.nauta.werf.link
    cp "$new/Contents/Helpers/WerfLink" "$plugin/WerfLink"
    sign "$new"
    rm -rf "build/$1.app"
    mv "$new" "build/$1.app"
    echo "$sum" > "build/.$1.app.sum"
    echo "Placed build/$1.app, signed as $2."
}

tool() {
    local new=build/werfcore-test.new sum
    # A new file under the old name: a copy that still runs is not disturbed.
    cp "$binaries/werfcore-test" "$new"
    sum=$(shasum < "$new")
    if is_placed build/werfcore-test "$sum"; then
        rm "$new"
        echo "build/werfcore-test is up to date."
        return
    fi
    sign "$new"
    mv -f "$new" build/werfcore-test
    echo "$sum" > build/.werfcore-test.sum
    echo "Placed build/werfcore-test."
}

case "${1:-}" in
up)
    for product in werfcore-test WerfLink WerfLinkTest Werf WerfTest; do swift build -c release "${versions[@]}" --product "$product"; done
    binaries=$(swift build -c release --show-bin-path)
    mkdir -p build
    tool
    bundle Werf be.nauta.werf WerfLink
    bundle WerfTest be.nauta.werf.test WerfLinkTest
    # Nothing of the test build may be in the app that is used every day (ARCHITECTURE 5.9).
    ./check-release.sh
    # The plugins are no part of the apps. They are built here so that their install steps also work on a Mac without Swift.
    for id in rename-pattern pdf-merge-split note-facts qmd-search; do "plugins/$id/build.sh"; done
    ;;
down)
    # Only the apps of this folder, never one that is installed somewhere else.
    for name in Werf WerfTest; do
        if pkill -TERM -f "^$PWD/build/$name.app/Contents/MacOS/$name"; then echo "Stopped $name."; fi
    done
    ;;
images)
    # No container images are used.
    ;;
*)
    echo "usage: ./stack.sh up | down | images" >&2
    exit 2
    ;;
esac
