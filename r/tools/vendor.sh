#!/bin/sh
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
manifest="$PWD/../src/rust/Cargo.toml"
(mkdir "$tmp/cargo" && cd "$tmp" && cargo vendor --locked --manifest-path "$manifest" vendor >cargo/config.toml)
COPYFILE_DISABLE=1 tar -cJf vendor.tar.xz -C "$tmp" cargo vendor
