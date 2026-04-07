#!/bin/bash

# Directory containing APK files
APKS_DIR="./apks"

# Check if any devices or emulators are online
DEVICE_COUNT=$(adb devices | grep -v "List of devices" | grep "device" | wc -l)

if [ "$DEVICE_COUNT" -eq 0 ]; then
    echo "Error: No devices or emulators found. Please start an emulator or connect a device."
    exit 1
fi

echo "Found $DEVICE_COUNT device(s) online."

# Find all APK files in the apks directory and install them
if [ -d "$APKS_DIR" ]; then
    echo "Scanning $APKS_DIR for APK files..."
    shopt -s nullglob
    APKS=("$APKS_DIR"/*.apk)
    if [ ${#APKS[@]} -eq 0 ]; then
        echo "Error: No APK files found in $APKS_DIR. Please run ./build.sh first."
        exit 1
    fi

    for apk in "${APKS[@]}"; do
        echo "Installing $(basename "$apk")..."
        adb install -r "$apk"
    done
else
    echo "Error: Directory $APKS_DIR not found. Please run ./build.sh first."
    exit 1
fi

echo "Done!"
