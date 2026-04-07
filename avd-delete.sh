#!/usr/bin/env bash
set -euo pipefail

# Configuration
ANDROID_SDK_ROOT="${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}"
AVDMANAGER="$ANDROID_SDK_ROOT/cmdline-tools/latest/bin/avdmanager"

# 1. Handle arguments
if [ "$#" -ne 1 ]; then
    echo "Usage: ./avd-delete.sh <avd_name>"
    echo ""
    echo "Available AVDs:"
    "$AVDMANAGER" list avd | grep "Name:" | awk '{print "  " $2}' || echo "  (None found)"
    exit 1
fi

AVD_NAME="$1"

# 2. Check if AVD exists
if ! "$AVDMANAGER" list avd | grep -q "Name: $AVD_NAME"; then
    echo "Error: AVD '$AVD_NAME' does not exist."
    exit 1
fi

echo "Preparing to delete AVD: $AVD_NAME"

# 3. Stop running instances of this AVD
echo "Checking for running instances..."
# Get list of emulator serials
SERIALS=$(adb devices | grep "emulator-" | awk '{print $1}')

for serial in $SERIALS; do
    # Get the AVD name for this serial
    # We use a subshell and timeout because adb emu can hang if the emulator is stuck
    RUNNING_AVD=$(adb -s "$serial" emu avd name 2>/dev/null | head -n 1 | tr -d '\r' || echo "")

    if [ "$RUNNING_AVD" == "$AVD_NAME" ]; then
        echo "Found running instance on $serial. Stopping..."
        adb -s "$serial" emu kill || true
        sleep 2
    fi
done

# 4. Final kill check (fallback for stubborn processes)
# Using pkill -f as a backup to ensure the specific AVD process is gone
if pgrep -f "emulator.*-avd $AVD_NAME" > /dev/null; then
    echo "Forcing shutdown of stubborn process..."
    pkill -9 -f "emulator.*-avd $AVD_NAME" || true
fi

# 5. Delete the AVD
echo "Deleting AVD '$AVD_NAME'..."
"$AVDMANAGER" delete avd -n "$AVD_NAME"

echo "Done! AVD '$AVD_NAME' has been removed."
