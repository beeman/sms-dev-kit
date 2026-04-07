#!/usr/bin/env bash
set -euo pipefail

# Configuration
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}"
AVDMANAGER="$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/avdmanager"
SDKMANAGER="$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/sdkmanager"
EMULATOR="$ANDROID_SDK_ROOT/emulator/emulator"

# Default fallback
DEFAULT_DEVICE_ID="pixel_9_pro_xl"
SYSTEM_IMAGE_TYPE="google_apis_playstore"
ABI="arm64-v8a"

echo "Scanning for highest available system image..."

# Detect highest Android system image (Google Play Store, arm64-v8a)
# We filter out 'ps16k' (16KB page size) and 'CANARY' versions.
# We ensure the version starts with a digit to avoid 'Baklava', 'CANARY', etc.
SYSTEM_IMAGE=$("$SDKMANAGER" --list | \
    grep "system-images;android-" | \
    grep "$SYSTEM_IMAGE_TYPE" | \
    grep "$ABI" | \
    grep -v "ps16k" | \
    grep -v "CANARY" | \
    grep "system-images;android-[0-9]" | \
    awk '{print $1}' | \
    sort -rV | \
    head -n 1)

if [ -z "$SYSTEM_IMAGE" ]; then
    echo "Error: Could not find any suitable system images. Please check your sdkmanager."
    exit 1
fi

# Extract version string for the AVD name
# This handles cases like '36', '36.1', '36.0-Baklava', etc.
VERSION_NAME=$(echo "$SYSTEM_IMAGE" | sed -E 's/system-images;android-([^;]+);.*/\1/')

# Define AVD Details
DEVICE_ID="$DEFAULT_DEVICE_ID"
AVD_NAME="sms-${DEVICE_ID}-${VERSION_NAME}"

# Resource settings
DATA_SIZE="32G"
RAM_MB="8192"
SDCARD_SIZE="512M"
VM_HEAP_MB="576"

echo "=== AVD Creation Prep ==="
echo "AVD Name:      $AVD_NAME"
echo "Device ID:     $DEVICE_ID"
echo "System Image:  $SYSTEM_IMAGE"
echo "Version:       $VERSION_NAME"
echo ""

# Check if AVD already exists
if "$AVDMANAGER" list avd | grep -q "Name: $AVD_NAME"; then
    echo "Error: AVD '$AVD_NAME' already exists. Aborting."
    exit 0
fi

# Confirm with user
read -p "Do you want to create this AVD? (y/N): " confirm
if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Creation cancelled."
    exit 0
fi

# Ensure system image is installed
# Extract the relative path from the SDK manager format to check existence
REL_PATH=$(echo "$SYSTEM_IMAGE" | tr ';' '/')
if [ ! -d "$ANDROID_SDK_ROOT/$REL_PATH" ]; then
    echo "Installing $SYSTEM_IMAGE..."
    "$SDKMANAGER" --install "$SYSTEM_IMAGE"
fi

# Create the AVD
echo "Creating AVD..."
echo "no" | "$AVDMANAGER" create avd \
    --abi "$ABI" \
    --device "$DEVICE_ID" \
    --force \
    --name "$AVD_NAME" \
    --package "$SYSTEM_IMAGE" \
    --sdcard "$SDCARD_SIZE"

# Update config.ini
AVD_DIR="$HOME/.android/avd/$AVD_NAME.avd"
CONFIG_INI="$AVD_DIR/config.ini"

if [ -f "$CONFIG_INI" ]; then
    echo "Optimizing AVD configuration..."
    python3 - <<'PY' "$CONFIG_INI" "$AVD_NAME" "$DATA_SIZE" "$RAM_MB" "$SDCARD_SIZE" "$VM_HEAP_MB"
import sys
from pathlib import Path

config_path = Path(sys.argv[1])
avd_name = sys.argv[2]
data_size = sys.argv[3]
ram_mb = sys.argv[4]
sdcard_size = sys.argv[5]
vm_heap_mb = sys.argv[6]

existing = {}
if config_path.exists():
    for raw in config_path.read_text().splitlines():
        if "=" in raw:
            k, v = raw.split("=", 1)
            existing[k] = v

existing.update({
    "PlayStore.enabled": "true",
    "abi.type": "arm64-v8a",
    "avd.ini.displayname": avd_name.replace("-", " "),
    "disk.dataPartition.size": data_size,
    "hw.audioInput": "yes",
    "hw.camera.back": "virtualscene",
    "hw.camera.front": "emulated",
    "hw.cpu.arch": "arm64",
    "hw.cpu.ncore": "4",
    "hw.gpu.enabled": "yes",
    "hw.gpu.mode": "auto",
    "hw.keyboard": "yes",
    "hw.ramSize": ram_mb,
    "hw.sdCard": "yes",
    "runtime.network.latency": "none",
    "runtime.network.speed": "full",
    "sdcard.size": sdcard_size,
    "showDeviceFrame": "yes",
    "skin.dynamic": "yes",
    "tag.display": "Google Play",
    "tag.displaynames": "Google Play",
    "tag.id": "google_apis_playstore",
    "tag.ids": "google_apis_playstore",
    "vm.heapSize": vm_heap_mb,
})

config_path.write_text(
    "\n".join(f"{k}={existing[k]}" for k in sorted(existing)) + "\n"
)
PY
fi

echo ""
echo "Successfully created AVD: $AVD_NAME"
echo "You can launch it with: emulator @$AVD_NAME"
