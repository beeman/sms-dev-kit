# sms-dev-kit (Solana Mobile Stack Dev Kit)

A personal toolkit for speeding up the development and testing of Solana Mobile Stack (SMS) applications and tools.

This repository provides scripts to clone, build, and install the essential SMS development apps (Seed Vault Simulator and Fake Wallets) onto a clean Android emulator.

## Prerequisites
- Android SDK and `adb` installed.
- Java 11 or higher.
- Python 3 (for AVD config optimization).
- Git.

## Getting Started

1. **Clone this repository**:
   ```bash
   git clone https://github.com/beeman/sms-dev-kit.git
   cd sms-dev-kit
   ```

2. **Setup**: Run the setup script to clone the required sibling repositories (`mobile-wallet-adapter` and `seed-vault-sdk`):
   ```bash
   ./setup.sh
   ```

3. **Create Emulator**: Create a pre-configured SMS-ready Pixel 9 Pro XL AVD:
   ```bash
   ./avd-create.sh
   ```

4. **Build**: Build all projects and collect the APKs into the `apks/` directory:
   ```bash
   ./build.sh
   ```

5. **Install**: With an emulator or device connected via `adb`, install all collected APKs:
   ```bash
   ./install.sh
   ```

6. **Install an App by Package ID**: With an emulator or device connected via `adb`, download and install an app without using Google Play on the device:
   ```bash
   ./install-app.sh com.solflare.mobile
   ```

   You can also pass a Google Play URL:
   ```bash
   ./install-app.sh "https://play.google.com/store/apps/details?id=com.solflare.mobile&hl=en-US"
   ```

   You can also install a local APK, XAPK, APKM, APKS, ZIP bundle, or URL:
   ```bash
   ./install-app.sh com.solflare.mobile apks/solflare/com.solflare.mobile.xapk
   ```

   The script uses `apkeep` with APKPure by default, requests split APKs automatically for Google Play downloads, prints SHA-256 hashes, and verifies the package ID with `aapt` when available. Use a trusted APK source.

## Common Wallets

`apkeep` with `APP_SOURCE=apk-pure` does not mirror every Google Play package. When the automatic download misses, use one of these package IDs with a manually downloaded APK bundle:

| Wallet | Package ID | Google Play | APK page |
| --- | --- | --- | --- |
| Backpack | `app.backpack.mobile` | [Google Play](https://play.google.com/store/apps/details?id=app.backpack.mobile&hl=en-US) | [APKMirror](https://www.apkmirror.com/apk/backpack-app/backpack-wallet-and-exchange/) |
| Jupiter | `ag.jup.jupiter.android` | [Google Play](https://play.google.com/store/apps/details?id=ag.jup.jupiter.android&hl=en-US) | [Aptoide](https://jupiter-raccoon-labs.en.aptoide.com/app) |
| Phantom | `app.phantom` | [Google Play](https://play.google.com/store/apps/details?id=app.phantom&hl=en-US) | [APKMirror](https://www.apkmirror.com/apk/phantom-technologies-inc/phantom-crypto-wallet/) |
| Solflare | `com.solflare.mobile` | [Google Play](https://play.google.com/store/apps/details?id=com.solflare.mobile&hl=en-US) | [APKFab](https://apkfab.com/solflare/com.solflare.mobile) |

## Included Apps
- **MWA-FakeWallet**: A wallet implementation for testing the Mobile Wallet Adapter (MWA) protocol.
- **SeedVault-FakeWallet**: A wallet implementation that uses the Seed Vault SDK.
- **SeedVaultSimulator**: A simulator for the Solana Seed Vault to test secure seed handling.

## Repository Structure
- `avd-create.sh`: Creates an SMS-preconfigured Pixel 9 Pro XL AVD with the highest available Android version.
- `avd-delete.sh`: Stops and deletes a specified AVD.
- `build.sh`: Consolidates and runs builds for all sub-projects and collects APKs into `apks/`.
- `install-app.sh`: Downloads or installs an Android app by package ID from a local APK, APK bundle, URL, or configured `apkeep` source.
- `install.sh`: Checks for active devices and installs all APKs from `apks/`.
- `setup.sh`: Clones necessary dependencies as sibling directories.

## Clean Up
To remove an AVD and its processes:
```bash
./avd-delete.sh <avd_name>
```
