#!/usr/bin/env bash
#
# bump-llvm-version.sh
#
# Bumps this llvm-project fork to the latest upstream LLVM release tag.
# Resets the current branch to point at the upstream release tag.
#

set -euo pipefail

UPSTREAM_URL="https://github.com/llvm/llvm-project.git"
UPSTREAM_REMOTE="upstream"

# Determine current version from cmake version file
VERSION_FILE="cmake/Modules/LLVMVersion.cmake"
if [ ! -f "$VERSION_FILE" ]; then
    VERSION_FILE="llvm/CMakeLists.txt"
fi

CURRENT_MAJOR=$(grep 'LLVM_VERSION_MAJOR' "$VERSION_FILE" | grep -oP '\d+' | head -1)
CURRENT_MINOR=$(grep 'LLVM_VERSION_MINOR' "$VERSION_FILE" | grep -oP '\d+' | head -1)
CURRENT_PATCH=$(grep 'LLVM_VERSION_PATCH' "$VERSION_FILE" | grep -oP '\d+' | head -1)
CURRENT_VERSION="${CURRENT_MAJOR}.${CURRENT_MINOR}.${CURRENT_PATCH}"
echo "==> Current version: $CURRENT_VERSION"

# Discover the latest release tag from upstream using ls-remote (fast, no download)
echo "==> Querying upstream for latest release tag..."
LATEST_TAG=$(git ls-remote --tags "$UPSTREAM_URL" 'refs/tags/llvmorg-*' \
    | grep -v '\^{}' \
    | awk '{print $2}' \
    | sed 's|refs/tags/||' \
    | grep -E '^llvmorg-[0-9]+\.[0-9]+\.[0-9]+$' \
    | sort -t. -k1,1V -k2,2n -k3,3n \
    | tail -1)

if [ -z "$LATEST_TAG" ]; then
    echo "ERROR: Could not determine the latest LLVM release tag."
    exit 1
fi

VERSION="${LATEST_TAG#llvmorg-}"
echo "    Latest upstream release: $VERSION (tag: $LATEST_TAG)"

if [ "$CURRENT_VERSION" = "$VERSION" ]; then
    echo "==> Already at the latest version ($VERSION). Nothing to do."
    exit 0
fi

# Add upstream remote if needed
echo "==> Setting up upstream remote..."
if ! git remote get-url "$UPSTREAM_REMOTE" &>/dev/null; then
    git remote add "$UPSTREAM_REMOTE" "$UPSTREAM_URL"
fi

# Fetch tags from upstream
echo "==> Fetching tag $LATEST_TAG from upstream..."
git fetch "$UPSTREAM_REMOTE" "refs/tags/${LATEST_TAG}:refs/tags/${LATEST_TAG}"

# Reset current branch to the upstream release tag
echo "==> Resetting current branch to $LATEST_TAG..."
git reset --hard "$LATEST_TAG"

echo ""
echo "=== Done! ==="
echo "  Previous version: $CURRENT_VERSION"
echo "  New version:      $VERSION"
echo "  Tag:              $LATEST_TAG"
echo ""
echo "To push the changes and tag:"
echo "  git push -u origin <branch-name> --force"
echo "  git push origin $LATEST_TAG"
