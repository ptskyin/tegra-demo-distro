#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MACHINE="jetson-orin-nano-devkit"
IMAGE="demo-image-base"
FLASH_DIR="${SCRIPT_DIR}/flash"
ARCHIVE=""
WAIT_FOR_DEVICE=1
EXTRA_ARGS=()

usage() {
    cat <<EOF
Usage: $(basename "$0") [options] [-- <initrd-flash args>]

Clean flash/, unpack the tegraflash .zst archive, wait for a Jetson in
Force Recovery Mode, and run sudo ./initrd-flash.

Options:
  -a, --archive <path>   Path to .tegraflash-tar.zst archive
  -m, --machine <name>   Machine name (default: ${MACHINE})
  -i, --image <name>     Image name (default: ${IMAGE})
      --no-wait          Exit with error if Jetson is not already connected
  -h, --help             Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -a|--archive)
            ARCHIVE="$2"
            shift 2
            ;;
        -m|--machine)
            MACHINE="$2"
            shift 2
            ;;
        -i|--image)
            IMAGE="$2"
            shift 2
            ;;
        --no-wait)
            WAIT_FOR_DEVICE=0
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        --)
            shift
            EXTRA_ARGS=("$@")
            break
            ;;
        *)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

if [[ -z "$ARCHIVE" ]]; then
    ARCHIVE="${SCRIPT_DIR}/build/tmp/deploy/images/${MACHINE}/${IMAGE}-${MACHINE}.rootfs.tegraflash-tar.zst"
fi

if [[ ! -f "$ARCHIVE" ]]; then
    echo "Error: archive not found: $ARCHIVE" >&2
    exit 1
fi

for cmd in lsusb tar; do
    if ! command -v "$cmd" >/dev/null 2>&1; then
        echo "Error: required command not found: $cmd" >&2
        exit 1
    fi
done

find_jetson_recovery() {
    lsusb -d 0955: 2>/dev/null | grep -E "APX|0955:7[0-6]23|0955:7019" || true
}

echo "Archive: $ARCHIVE"
echo "Target:  $FLASH_DIR"

# Prompt for sudo once up front (needed to clean root-owned files and run initrd-flash)
sudo -v

echo "Cleaning $FLASH_DIR..."
sudo rm -rf "$FLASH_DIR"
mkdir -p "$FLASH_DIR"

echo "Unpacking archive..."
tar --zstd -xf "$ARCHIVE" -C "$FLASH_DIR"

DEV_LINE="$(find_jetson_recovery)"
if [[ -z "$DEV_LINE" ]]; then
    if [[ "$WAIT_FOR_DEVICE" -eq 0 ]]; then
        echo "Error: no Jetson detected in Force Recovery Mode (USB VID 0955)." >&2
        exit 1
    fi
    echo "Waiting for Jetson in Force Recovery Mode (put board in recovery and connect USB)..."
    while [[ -z "$DEV_LINE" ]]; do
        sleep 2
        DEV_LINE="$(find_jetson_recovery)"
    done
fi

echo "Detected Jetson: $DEV_LINE"
echo "Starting initrd-flash..."
(
    cd "$FLASH_DIR"
    sudo ./initrd-flash "${EXTRA_ARGS[@]}"
)
