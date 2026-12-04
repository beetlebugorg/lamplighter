#!/bin/sh
# Downloads the released ztcl and ztk of one target into a folder, and
# checks each file against the SHA256SUMS of its release. The CI, the
# docs build, and the release use it.
#
#     tools/get-tools.sh TARGET DEST [TOOL ...]
#
# TARGET is a target of the release, such as x86_64-linux-musl or
# aarch64-macos. TOOL is ztcl or ztk (default: both). The programs go in
# DEST/bin. ZTK_VERSION gives the version (default: the pinned one).
#
# Copyright (C) 2026 Jeremy Collins
# SPDX-License-Identifier: AGPL-3.0-or-later
set -eu
ver=${ZTK_VERSION:-1.0.0-beta.8}
target=${1:?usage: tools/get-tools.sh TARGET DEST [TOOL ...]}
dest=${2:?usage: tools/get-tools.sh TARGET DEST [TOOL ...]}
shift 2
tools=${*:-ztcl ztk}
mkdir -p "$dest/bin"
cd "$dest"
for tool in $tools; do
    base="https://github.com/beetlebugorg/$tool/releases/download/v$ver"
    file="$tool-$ver-$target.tar.gz"
    curl -fsSL --proto '=https' --tlsv1.2 -o "$file" "$base/$file"
    curl -fsSL --proto '=https' --tlsv1.2 -o "$tool.SHA256SUMS" "$base/SHA256SUMS"
    grep " $file\$" "$tool.SHA256SUMS" > "$tool.sum"
    if command -v sha256sum > /dev/null; then sha256sum -c "$tool.sum"; else shasum -a 256 -c "$tool.sum"; fi
    tar -xzf "$file"
    cp "$tool-$ver-$target/$tool" "bin/$tool"
    "bin/$tool" --version
done
