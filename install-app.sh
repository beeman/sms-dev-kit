#!/usr/bin/env bash
set -euo pipefail

APKS_DIR="${APKS_DIR:-./apks}"

usage() {
    cat <<EOF
Usage:
  ./install-app.sh <app-id>
  ./install-app.sh <play-store-url>
  ./install-app.sh <app-id> <apk-file-or-url>
  ./install-app.sh <play-store-url> <apk-file-or-url>
  ./install-app.sh <app-id> <apk-bundle-file-or-url>

Downloads and installs an Android app onto the connected adb device.

Inputs:
  <app-id>                 Android package ID, for example com.solflare.mobile.
  <play-store-url>         Google Play URL containing id=<app-id>.
  <apk-file-or-url>        Local .apk file or https:// URL to an APK.
  <apk-bundle-file-or-url> Local .apks, .apkm, .xapk, or .zip bundle, or URL to one.

Optional environment variables:
  ADB_SERIAL               Device serial to use when multiple adb devices are online.
  APKS_DIR                 APK storage directory. Default: ./apks.
  APP_APK_NAME             File name for URL downloads. Default: <app-id>.<extension>.
  APP_APKEEP_INI           apkeep config path for Google Play auth.
  APP_DOWNLOAD_DIR         Download directory. Default: ./apks/<app-id>.
  APP_OPTIONS              Extra comma-separated apkeep source options.
  APP_SOURCE               apkeep source when no APK input is provided. Default: apk-pure.

If no APK input is provided, this script tries apkeep:
  apkeep -a <app-id> -d apk-pure <download-dir>

Use APP_SOURCE=google-play if you want apkeep to use Google Play auth.
For Google Play, the default apkeep options are split_apk=true.
EOF
}

die() {
    echo "Error: $*" >&2
    exit 1
}

infer_extension() {
    local url="$1"

    case "$url" in
        *.apkm|*.apkm\?*)
            echo "apkm"
            ;;
        *.apks|*.apks\?*)
            echo "apks"
            ;;
        *.xapk|*.xapk\?*)
            echo "xapk"
            ;;
        *.zip|*.zip\?*)
            echo "zip"
            ;;
        *)
            echo "apk"
            ;;
    esac
}

parse_app_id() {
    local input="$1"
    local param
    local params=()
    local query

    case "$input" in
        http://*|https://*)
            query="${input#*\?}"
            query="${query%%#*}"

            IFS="&" read -r -a params <<< "$query"
            for param in "${params[@]}"; do
                case "$param" in
                    id=*)
                        echo "${param#id=}"
                        return 0
                        ;;
                esac
            done

            die "Could not find id=<package> in URL: $input"
            ;;
        *)
            echo "$input"
            ;;
    esac
}

find_aapt() {
    if command -v aapt >/dev/null 2>&1; then
        command -v aapt
        return 0
    fi

    local sdk_root="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-$HOME/Library/Android/sdk}}"
    if [ -n "$sdk_root" ] && [ -d "$sdk_root/build-tools" ]; then
        find "$sdk_root/build-tools" -name aapt -type f | sort | tail -n 1
        return 0
    fi

    return 0
}

resolve_adb() {
    command -v adb >/dev/null 2>&1 || die "adb is not installed or not on PATH."

    local devices=()
    local serial

    while IFS= read -r serial; do
        devices+=("$serial")
    done < <(adb devices | awk 'NR > 1 && $2 == "device" { print $1 }' | sort)

    if [ "${#devices[@]}" -eq 0 ]; then
        die "No adb devices or emulators are online."
    fi

    if [ -n "${ADB_SERIAL:-}" ]; then
        for serial in "${devices[@]}"; do
            if [ "$serial" = "$ADB_SERIAL" ]; then
                ADB=(adb -s "$ADB_SERIAL")
                return 0
            fi
        done

        die "ADB_SERIAL '$ADB_SERIAL' is not online."
    fi

    if [ "${#devices[@]}" -gt 1 ]; then
        echo "Multiple adb devices are online. Set ADB_SERIAL to one of:"
        printf "  %s\n" "${devices[@]}"
        exit 1
    fi

    ADB=(adb -s "${devices[0]}")
}

download_with_apkeep() {
    command -v apkeep >/dev/null 2>&1 || die "No APK input was provided, and apkeep is not installed."

    local package_dir="$DOWNLOAD_DIR/$APP_ID"
    local source="${APP_SOURCE:-apk-pure}"
    mkdir -p "$DOWNLOAD_DIR"

    local apkeep_args=(-a "$APP_ID" -d "$source")

    if [ -n "${APP_OPTIONS:-}" ]; then
        apkeep_args+=(-o "$APP_OPTIONS")
    elif [ "$source" = "google-play" ]; then
        apkeep_args+=(-o "split_apk=true")
    fi

    if [ -n "${APP_APKEEP_INI:-}" ]; then
        apkeep_args+=(-i "$APP_APKEEP_INI")
    fi

    echo "Downloading $APP_ID with apkeep from $source..."
    apkeep "${apkeep_args[@]}" "$DOWNLOAD_DIR"

    INPUT_PATH="$(find "$DOWNLOAD_DIR" -maxdepth 1 -type f \( -name "$APP_ID.apk" -o -name "$APP_ID.apkm" -o -name "$APP_ID.apks" -o -name "$APP_ID.xapk" -o -name "$APP_ID.zip" \) | sort | tail -n 1)"

    if [ -d "$package_dir" ] && [ -n "$(find "$package_dir" -type f -name "*.apk" -print -quit)" ]; then
        INPUT_PATH="$package_dir"
    elif [ -z "$INPUT_PATH" ] && [ -n "$(find "$DOWNLOAD_DIR" -type f \( -name "*.apk" -o -name "*.apkm" -o -name "*.apks" -o -name "*.xapk" -o -name "*.zip" \) -print -quit)" ]; then
        INPUT_PATH="$DOWNLOAD_DIR"
    elif [ -z "$INPUT_PATH" ]; then
        die "No APK was downloaded for $APP_ID from $source. Try APP_SOURCE=google-play with apkeep auth, or pass a local APK/XAPK/APKM/APKS/ZIP or direct download URL."
    fi
}

download_url() {
    local file_name="${APP_APK_NAME:-}"
    local url="$1"

    command -v curl >/dev/null 2>&1 || die "curl is not installed or not on PATH."
    mkdir -p "$DOWNLOAD_DIR"

    if [ -z "$file_name" ]; then
        file_name="$APP_ID.$(infer_extension "$url")"
    fi

    local target="$DOWNLOAD_DIR/$file_name"

    echo "Downloading $url..."
    curl --fail --location --output "$target" --retry 3 "$url"

    INPUT_PATH="$target"
}

collect_apks_from_dir() {
    local dir="$1"
    local apk
    local bundle

    while IFS= read -r apk; do
        APKS+=("$apk")
    done < <(find "$dir" -type f -name "*.apk" | sort)

    while IFS= read -r bundle; do
        collect_apks_from_input "$bundle"
    done < <(find "$dir" -type f \( -name "*.apkm" -o -name "*.apks" -o -name "*.xapk" -o -name "*.zip" \) | sort)
}

collect_apks_from_input() {
    local input="$1"

    if [ -d "$input" ]; then
        collect_apks_from_dir "$input"
        return 0
    fi

    if [ ! -f "$input" ]; then
        die "Input path does not exist: $input"
    fi

    case "$input" in
        *.apk)
            APKS+=("$input")
            ;;
        *.apkm|*.apks|*.xapk|*.zip)
            command -v unzip >/dev/null 2>&1 || die "unzip is required for APK bundles."
            local unpack_dir
            unpack_dir="$(mktemp -d "${TMPDIR:-/tmp}/install-app.XXXXXX")"
            unzip -q "$input" -d "$unpack_dir"
            collect_apks_from_dir "$unpack_dir"
            ;;
        *)
            die "Unsupported file type: $input"
            ;;
    esac
}

verify_package_id() {
    local aapt_bin="$1"
    local found_package="false"
    local package_name
    local package_names=()
    local apk

    if [ -z "$aapt_bin" ]; then
        echo "Warning: aapt not found; skipping APK package-name verification."
        return 0
    fi

    for apk in "${APKS[@]}"; do
        package_name="$("$aapt_bin" dump badging "$apk" 2>/dev/null | awk -F"'" '/^package: name=/{ print $2; exit }' || true)"

        if [ -z "$package_name" ]; then
            continue
        fi

        package_names+=("$package_name")

        if [ "$package_name" = "$APP_ID" ]; then
            found_package="true"
        fi
    done

    if [ "${#package_names[@]}" -gt 0 ] && [ "$found_package" != "true" ]; then
        printf "Found APK package names:\n"
        printf "  %s\n" "${package_names[@]}"
        die "Downloaded file does not contain package $APP_ID."
    fi
}

print_hashes() {
    local apk

    echo "APK SHA-256:"
    for apk in "${APKS[@]}"; do
        shasum -a 256 "$apk"
    done
}

install_apks() {
    if [ "${#APKS[@]}" -eq 0 ]; then
        die "No APK files found to install."
    fi

    print_hashes

    if [ "${#APKS[@]}" -eq 1 ]; then
        echo "Installing $(basename "${APKS[0]}")..."
        "${ADB[@]}" install -r "${APKS[0]}"
    else
        echo "Installing ${#APKS[@]} APK split files..."
        "${ADB[@]}" install-multiple -r "${APKS[@]}"
    fi

    echo "Installed $APP_ID."
}

if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    usage
    exit 0
fi

if [ "$#" -lt 1 ] || [ "$#" -gt 2 ]; then
    usage
    exit 1
fi

APP_ID="$(parse_app_id "$1")"
INPUT_PATH="${2:-}"
DOWNLOAD_DIR="${APP_DOWNLOAD_DIR:-$APKS_DIR/$APP_ID}"
APKS=()
ADB=()

if [ -z "$INPUT_PATH" ]; then
    download_with_apkeep
else
    case "$INPUT_PATH" in
        http://*|https://*)
            download_url "$INPUT_PATH"
            ;;
    esac
fi

collect_apks_from_input "$INPUT_PATH"
verify_package_id "$(find_aapt)"
resolve_adb
install_apks
