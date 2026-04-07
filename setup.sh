#!/bin/bash
set -e

# Base directory for repositories
BASE_DIR=".."

# List of repositories to clone (ordered alphabetically by directory name)
# Format: "directory_name|repository_url"
REPOS=(
    "mobile-wallet-adapter|https://github.com/solana-mobile/mobile-wallet-adapter.git"
    "seed-vault-sdk|https://github.com/solana-mobile/seed-vault-sdk.git"
)

echo "Setting up Solana Mobile Stack Development Kit..."

for repo_info in "${REPOS[@]}"; do
    IFS="|" read -r dir_name repo_url <<< "$repo_info"

    TARGET_PATH="$BASE_DIR/$dir_name"

    if [ ! -d "$TARGET_PATH" ]; then
        echo "Cloning $dir_name from $repo_url..."
        git clone "$repo_url" "$TARGET_PATH"
    else
        echo "$dir_name already exists at $TARGET_PATH, skipping."
    fi
done

echo "Setup complete! Ready to build."
