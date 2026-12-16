#!/usr/bin/env bash
# Builds the Linux release inside WSL or on Linux (#250). tools/check.ps1 -Release runs it.
#
#   bash -l tools/build_linux.sh <source.tar> <output.tar.gz> [direct|offline] [commit] [update channel]
#
# <source.tar> is `git archive` of client/. The build runs in ~/azerpg-linux, on the Linux
# file system, so its .dart_tool and generated linux/ folder never mix with the Windows
# checkout's. Needs Flutter on the PATH and the packages the Linux build uses:
#   sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev
set -euo pipefail

src=$(realpath "$1")
out=$(realpath -m "$2")
mode="${3:-direct}"
# The commit, shown on the Credits and licenses screen (#371). Empty marks a development build.
build="${4:-}"
# The release channel the update check looks under (#774). Empty turns the check off.
channel="${5:-}"
work="$HOME/azerpg-linux"

flutter_path=$(command -v flutter || true)
case "$flutter_path" in
"") echo "flutter is not on the PATH in this Linux shell; install Flutter for Linux (see README, Local checks)" >&2; exit 1 ;;
/mnt/*) echo "the flutter on the PATH is the Windows one ($flutter_path); install Flutter for Linux in this distro and put it first on the PATH (see README, Local checks)" >&2; exit 1 ;;
esac
missing=""
for tool in clang cmake ninja pkg-config; do command -v "$tool" >/dev/null || missing="$missing $tool"; done
if [ -n "$missing" ]; then
    echo "missing Linux build tools:$missing. Run: sudo apt-get install -y clang cmake ninja-build pkg-config libgtk-3-dev libsecret-1-dev" >&2
    exit 1
fi

mkdir -p "$work/client"
# Replace the sources but keep the generated linux/ folder and the build caches.
find "$work/client" -mindepth 1 -maxdepth 1 ! -name linux ! -name build ! -name .dart_tool -exec rm -rf {} +
tar -xf "$src" -C "$work"

cd "$work/client"
[ -d linux ] || flutter create --org io.github.mthous72 --platforms=linux .
# The application ID names the data folder, ~/.local/share/<id> (#369). Set it also in a linux/
# folder generated before it; the app moves data from the earlier folder when it starts.
sed -i 's/^set(APPLICATION_ID "[^"]*")/set(APPLICATION_ID "io.github.mthous72.azerpg")/' linux/CMakeLists.txt
grep -q '^set(APPLICATION_ID "io.github.mthous72.azerpg")' linux/CMakeLists.txt || {
    echo "linux/CMakeLists.txt has no APPLICATION_ID line; Flutter's Linux template may have changed" >&2
    exit 1
}
flutter pub get
flutter build linux --release "--dart-define=AZERPG_PROVIDER_MODE=$mode" "--dart-define=AZERPG_BUILD=$build" "--dart-define=AZERPG_UPDATE_CHANNEL=$channel"
tar -czf "$out" -C build/linux/x64/release bundle
echo "Linux release: $out"
