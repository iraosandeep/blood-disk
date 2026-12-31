#!/bin/sh
# Installs blood-disk on macOS or Linux.
#   INSTALL_DIR  where to put it (default: ~/.local/bin)
#   VERSION      a release such as v0.1.0 (default: the latest)
set -eu
repo="iraosandeep/blood-disk"
dir="${INSTALL_DIR:-$HOME/.local/bin}"
version="${VERSION:-latest}"
die() { echo "install: $*" >&2; exit 1; }

os=$(uname -s) arch=$(uname -m)
# A shell running under Rosetta reports an Intel processor on an Apple Silicon Mac.
if [ "$os" = Darwin ] && [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ]; then arch=arm64; fi
case "$os $arch" in
  "Darwin arm64") target=macos-arm64 ;;
  "Darwin x86_64") target=macos-x64 ;;
  "Linux x86_64") target=linux-x64 ;;
  "Linux aarch64" | "Linux arm64") target=linux-arm64 ;;
  *) die "no build for $os $arch. On Windows, use install.ps1" ;;
esac

if [ "$version" = latest ]; then base="https://github.com/$repo/releases/latest/download"
else base="https://github.com/$repo/releases/download/$version"; fi
file="blood-disk-$target.tar.gz"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# Gives up on a connection that does not open or that stalls, instead of waiting for minutes.
fetch() {
  for try in 1 2 3; do
    if curl -fsSL --proto '=https' --connect-timeout 15 --speed-limit 1000 --speed-time 20 "$@"; then return 0; else code=$?; fi
    # 22 means the server answered with an error, so trying again would not help.
    [ "$code" != 22 ] && [ "$try" != 3 ] || return 1
    echo "The connection failed. Trying again..." >&2
    sleep 2
  done
}

echo "Downloading $file..."
fetch "$base/$file" -o "$tmp/$file" || die "could not download $base/$file"
fetch "$base/SHA256SUMS.txt" -o "$tmp/sums" || die "could not download the checksums"
want=$(awk -v f="$file" '$2 == f { print $1 }' "$tmp/sums")
if command -v sha256sum >/dev/null 2>&1; then got=$(sha256sum "$tmp/$file"); else got=$(shasum -a 256 "$tmp/$file"); fi
[ -n "$want" ] && [ "${got%% *}" = "$want" ] || die "the download does not match its checksum"

tar -xzf "$tmp/$file" -C "$tmp"
mkdir -p "$dir"
# Replace by renaming, so a copy that is running keeps working.
cp "$tmp/blood-disk" "$dir/.blood-disk.new"
chmod 755 "$dir/.blood-disk.new"
mv -f "$dir/.blood-disk.new" "$dir/blood-disk"
echo "Installed blood-disk in $dir"
case ":$PATH:" in
  *":$dir:"*) ;;
  *) printf 'Add this line to your shell profile, then open a new terminal:\n  export PATH="%s:$PATH"\n' "$dir" ;;
esac
