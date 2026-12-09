#!/bin/sh
# Adds the entitlements AzeRPG needs to the macOS runner that
# `flutter create --platforms=macos .` generates. Run it from client/ after
# generating the project; running it again changes nothing.
#
# - network.client: direct and backend modes make outgoing HTTPS requests.
# - files.user-selected.read-only: the character card file picker.
# - keychain-access-groups: flutter_secure_storage keeps the OpenRouter key in
#   the keychain.
set -eu

plist=/usr/libexec/PlistBuddy

for file in macos/Runner/DebugProfile.entitlements macos/Runner/Release.entitlements; do
  if [ ! -f "$file" ]; then
    echo "missing $file: run 'flutter create --platforms=macos .' first" >&2
    exit 1
  fi
  for key in com.apple.security.network.client \
    com.apple.security.files.user-selected.read-only; do
    "$plist" -c "Set :$key true" "$file" 2>/dev/null ||
      "$plist" -c "Add :$key bool true" "$file"
  done
  "$plist" -c "Print :keychain-access-groups" "$file" >/dev/null 2>&1 ||
    "$plist" -c "Add :keychain-access-groups array" "$file"
  echo "configured $file"
done
