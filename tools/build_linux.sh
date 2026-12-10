#!/usr/bin/env bash
# Builds the Linux release inside WSL or on Linux (#250). tools/check.ps1 -Release runs it.
#
#   bash -l tools/build_linux.sh <source.tar> <output.tar.gz>
#
# <source.tar> is `git archive` of client/. The build runs in ~/azerpg-linux, on the Linux
# file system, so its .dart_tool and generated linux/ folder never mix with the Windows
# checkout's. Needs Flutter on the PATH and the packages the Linux build uses:
#   sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev
set -euo pipefail

src=$(realpath "$1")
out=$(realpath -m "$2")
work="$HOME/azerpg-linux"

command -v flutter >/dev/null || { echo "flutter is not on the PATH in this Linux shell" >&2; exit 1; }

mkdir -p "$work/client"
# Replace the sources but keep the generated linux/ folder and the build caches.
find "$work/client" -mindepth 1 -maxdepth 1 ! -name linux ! -name build ! -name .dart_tool -exec rm -rf {} +
tar -xf "$src" -C "$work"

cd "$work/client"
[ -d linux ] || flutter create --platforms=linux .
flutter pub get
flutter build linux --release
tar -czf "$out" -C build/linux/x64/release bundle
echo "Linux release: $out"
