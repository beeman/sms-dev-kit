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

## Included Apps
- **MWA-FakeWallet**: A wallet implementation for testing the Mobile Wallet Adapter (MWA) protocol.
- **SeedVault-FakeWallet**: A wallet implementation that uses the Seed Vault SDK.
- **SeedVaultSimulator**: A simulator for the Solana Seed Vault to test secure seed handling.

## Repository Structure
- `avd-create.sh`: Creates an SMS-preconfigured Pixel 9 Pro XL AVD with the highest available Android version.
- `avd-delete.sh`: Stops and deletes a specified AVD.
- `build.sh`: Consolidates and runs builds for all sub-projects and collects APKs into `apks/`.
- `install.sh`: Checks for active devices and installs all APKs from `apks/`.
- `setup.sh`: Clones necessary dependencies as sibling directories.

## Clean Up
To remove an AVD and its processes:
```bash
./avd-delete.sh <avd_name>
```
