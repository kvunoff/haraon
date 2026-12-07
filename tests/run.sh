#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v fasm >/dev/null 2>&1; then
    echo "error: fasm not found in PATH" >&2
    exit 1
fi

make >/dev/null

tmp="$(mktemp -d)"

cleanup() {
    rm -rf "$tmp"
    for arch in 32 64; do
        rm -f "Src/Container/$arch/decryption_payload.asm" \
              "Src/Container/$arch/image_base.inc" \
              "Src/Container/$arch/image_size.inc" \
              "Src/Container/$arch/infile_array.inc" \
              "Src/Container/$arch/infile_size.inc" \
              "Src/Container/$arch/key_size.inc" \
              "Src/Container/$arch/logfile_select.asm" \
              "Src/Container/$arch/main_prolog.inc"
    done
}
trap cleanup EXIT INT TERM

has_wine=0
if command -v wine >/dev/null 2>&1; then
    has_wine=1
fi

pack_and_run() {
    local arch="$1"
    local input="$2"
    local packed="$3"
    local expected="$4"

    ./haraon -k 1 -s 2 "$input" "$packed" >/dev/null
    test -s "$packed"

    if [ "$has_wine" -eq 1 ]; then
        local output
        output="$(wine "$packed" 2>/dev/null | tr -d '\r')"
        if [ "$output" != "$expected" ]; then
            echo "FAIL: $arch output: expected '$expected', got '$output'" >&2
            exit 1
        fi
        echo "PASS: $arch executable packs and runs"
    else
        echo "PASS: $arch executable packs (runtime test skipped: wine not found)"
    fi
}

echo "==> Building test executables"
fasm tests/hello64.asm "$tmp/hello64.exe" >/dev/null
fasm tests/hello32.asm "$tmp/hello32.exe" >/dev/null

echo "==> Testing 64-bit PE"
pack_and_run "PE32+" "$tmp/hello64.exe" "$tmp/hello64.packed.exe" \
             "HARAON_PACKED_OK_64"

echo "==> Testing 32-bit PE"
pack_and_run "PE32" "$tmp/hello32.exe" "$tmp/hello32.packed.exe" \
             "HARAON_PACKED_OK_32"

echo "==> Testing log file generation"
./haraon -k 1 -s 2 -l "$tmp/hello64.exe" "$tmp/hello64.log.exe" >/dev/null
if [ "$has_wine" -eq 1 ]; then
    (cd "$tmp" && wine hello64.log.exe >/dev/null 2>&1)
    if ! grep -q "Haraon Logfile" "$tmp/log.txt"; then
        echo "FAIL: packed executable did not create a valid log.txt" >&2
        exit 1
    fi
    echo "PASS: log file generation"
else
    echo "PASS: log-enabled executable packs (runtime test skipped: wine not found)"
fi

echo "==> Testing invalid input rejection"
if ./haraon README.md "$tmp/invalid.exe" >/dev/null 2>&1; then
    echo "FAIL: invalid input was accepted" >&2
    exit 1
fi
echo "PASS: invalid input rejected"

echo "All tests passed."
