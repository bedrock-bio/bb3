#!/bin/sh
set -eu

case "$(uname -s)-$(uname -m)" in
  Linux-x86_64) archive=bb3-linux-amd64.tar.gz ;;
  Darwin-arm64) archive=bb3-macos-arm64.tar.gz ;;
  *) echo "bb3 supports Linux x64 and macOS ARM64." >&2; exit 1 ;;
esac

repo=${BB3_REPOSITORY:-https://pkgs.bedrock.bio}
version=${BB3_VERSION:-}
valid_version() {
  case "$1" in *[!0-9.devrc-]*) return 1 ;; esac
  printf '%s\n' "$1" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+(-(dev|rc)\.[0-9]+)?$'
}
if [ -n "$version" ] && ! valid_version "$version"; then
  echo "Invalid bb3 version: $version" >&2
  exit 1
fi

root="$HOME/.bb3"
mkdir -p "$root"
tmp=$(mktemp -d "$root/install.XXXXXX")
trap 'rm -rf "$tmp"' 0
url="$repo/latest/cli/$archive"
if [ -n "$version" ]; then url="$repo/archive/cli/$version/$archive"; fi
curl -fsSL "$url" -o "$tmp/$archive"
expected=$(curl -fsSL "$url.sha256")
if command -v sha256sum >/dev/null; then
  actual=$(sha256sum "$tmp/$archive")
else
  actual=$(shasum -a 256 "$tmp/$archive")
fi
[ "${actual%% *}" = "$expected" ] || { echo "bb3 checksum mismatch" >&2; exit 1; }

mkdir "$tmp/bin"
tar -xzf "$tmp/$archive" -C "$tmp/bin"
installed=$("$tmp/bin/bb3" --version)
case "$installed" in "bb3 "*) ;; *) exit 1 ;; esac
installed=${installed#bb3 }
valid_version "$installed" || exit 1
if [ -n "$version" ] && [ "$version" != "$installed" ]; then exit 1; fi
version=$installed
if [ -d "$root/$version" ]; then
  mv "$root/$version" "$tmp/previous"
fi
if ! mv "$tmp/bin" "$root/$version"; then
  if [ -d "$tmp/previous" ]; then mv "$tmp/previous" "$root/$version"; fi
  exit 1
fi
ln -sfn "$version" "$root/bin"
echo "Installed bb3 $version in $root/bin"

case ":${PATH}:" in *":$root/bin:"*) exit 0 ;; esac
case "${SHELL:-}" in
  */zsh) profile="${ZDOTDIR:-$HOME}/.zshrc" ;;
  */bash) profile="$HOME/.bashrc"
    if [ -f "$HOME/.bash_profile" ]; then profile="$HOME/.bash_profile"; fi ;;
  *) echo "Add $root/bin to PATH."; exit 0 ;;
esac
line="export PATH=\"\$HOME/.bb3/bin:\$PATH\""
grep -Fqx "$line" "$profile" 2>/dev/null || printf '\n%s\n' "$line" >> "$profile"
echo "Open a new shell or run $line"
