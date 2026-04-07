#!/bin/bash
set -e

# Destination for built APKs
APKS_DIR="./apks"
mkdir -p "$APKS_DIR"

# Helper function to build and copy an APK
# Usage: build_and_copy <project_root_dir> <gradle_task> <apk_path_in_project> <final_name>
build_and_copy() {
    local project_dir="$1"
    local gradle_task="$2"
    local src_apk="$3"
    local final_name="$4"

    echo "Building $final_name..."

    # Create a temporary file for build logs
    local build_log=$(mktemp)

    # Run gradle build and capture output
    pushd "$project_dir" > /dev/null
    if ! ./gradlew "$gradle_task" > "$build_log" 2>&1; then
        echo "Error: Build failed for $final_name!"
        cat "$build_log"
        rm "$build_log"
        exit 1
    fi
    popd > /dev/null

    # Clean up build log
    rm "$build_log"

    # Copy and rename APK
    if [ -f "$project_dir/$src_apk" ]; then
        cp "$project_dir/$src_apk" "$APKS_DIR/$final_name"
        echo "✓ $final_name built and copied to $APKS_DIR/"
    else
        echo "Error: Could not find built APK at $project_dir/$src_apk"
        exit 1
    fi
}

# 1. Mobile Wallet Adapter - FakeWallet (V1)
build_and_copy \
    "../mobile-wallet-adapter/android" \
    ":fakewallet:assembleV1Debug" \
    "fakewallet/build/outputs/apk/v1/debug/fakewallet-v1-debug.apk" \
    "MWA-FakeWallet.apk"

# 2. Seed Vault SDK - FakeWallet
build_and_copy \
    "../seed-vault-sdk" \
    ":fakewallet:assembleGenericDebug" \
    "fakewallet/build/outputs/apk/Generic/debug/fakewallet-Generic-debug.apk" \
    "SeedVault-FakeWallet.apk"

# 3. Seed Vault SDK - SeedVaultSimulator
build_and_copy \
    "../seed-vault-sdk" \
    ":SeedVaultSimulator:assembleDebug" \
    "SeedVaultSimulator/build/outputs/apk/debug/SeedVaultSimulator-debug.apk" \
    "SeedVaultSimulator.apk"

echo ""
echo "All builds complete! APKs are in $APKS_DIR"
