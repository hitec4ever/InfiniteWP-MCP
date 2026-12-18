#!/usr/bin/env bash
# Build the client and server release zips.
#
# Usage: scripts/build-release.sh <version>   (e.g. v0.1.0 or 0.1.0)
# Output: dist/infinitewp-mcp-client-<version>.zip
#         dist/infinitewp-mcp-server-<version>.zip
set -euo pipefail

VERSION="${1:-}"
if [[ -z "$VERSION" ]]; then
  echo "Usage: $0 <version>" >&2
  exit 1
fi
VERSION="v${VERSION#v}"
PLAIN="${VERSION#v}"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

# The tag must match the version in the client code.
PKG_VERSION="$(node -p "require('./client/package.json').version")"
if [[ "$PKG_VERSION" != "$PLAIN" ]]; then
  echo "Version mismatch: tag is $VERSION but client/package.json is $PKG_VERSION" >&2
  exit 1
fi
if ! grep -q "version: \"$PLAIN\"" client/server.mjs; then
  echo "Version mismatch: client/server.mjs does not declare version \"$PLAIN\"" >&2
  exit 1
fi

DIST="$ROOT/dist"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT
rm -rf "$DIST"
mkdir -p "$DIST"

# Client: unzips to infinitewp-mcp-client/, then run `npm install` inside it.
CLIENT_DIR="$STAGE/infinitewp-mcp-client"
mkdir -p "$CLIENT_DIR"
cp client/package.json client/server.mjs "$CLIENT_DIR/"
[[ -f client/package-lock.json ]] && cp client/package-lock.json "$CLIENT_DIR/"
cp README.md LICENSE "$CLIENT_DIR/"
(cd "$STAGE" && zip -rq "$DIST/infinitewp-mcp-client-$VERSION.zip" infinitewp-mcp-client)

# Server: unzips to mcp/, ready to drop next to IWP's config.php.
SERVER_DIR="$STAGE/mcp"
mkdir -p "$SERVER_DIR"
cp -R server/. "$SERVER_DIR/"
cp LICENSE "$SERVER_DIR/"
(cd "$STAGE" && zip -rq "$DIST/infinitewp-mcp-server-$VERSION.zip" mcp)

(cd "$DIST" && sha256sum ./*.zip > SHA256SUMS.txt)
ls -l "$DIST"
