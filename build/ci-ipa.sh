#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Run in the runner's dedicated checkout, inside the prepared Linux environment.
set -euo pipefail
cd "$(dirname "$0")/.."
export LLVM_MINGW=${LLVM_MINGW:-/opt/llvm-mingw-20260922-ucrt-ubuntu-22.04-x86_64}
export DARWIN_SDK=${DARWIN_SDK:-$HOME/.config/swiftpm/swift-sdks/darwin.artifactbundle}
test -x "$LLVM_MINGW/bin/aarch64-w64-mingw32-clang" || { echo "Missing LLVM_MINGW toolchain" >&2; exit 1; }
test -d "$DARWIN_SDK/Developer" || { echo "Missing DARWIN_SDK bundle" >&2; exit 1; }
mkdir -p .work
export PLAYPORT_OUT
PLAYPORT_OUT=$(mktemp -d "$PWD/.work/ipa-output.XXXXXXXX")
./pp build --variant release --unsigned
shopt -s nullglob
files=("$PLAYPORT_OUT"/*-release-unsigned-*/Playport-*-release-unsigned-*.ipa)
[[ ${#files[@]} == 1 && -s ${files[0]} && ! -L ${files[0]} ]] || { echo "Expected exactly one new IPA" >&2; exit 1; }
(cd "$(dirname "${files[0]}")" && sha256sum --check SHA256SUMS)
mkdir .work/ipa-download
cp "${files[0]}" .work/ipa-download/
(cd .work/ipa-download && sha256sum *.ipa > SHA256SUMS)
