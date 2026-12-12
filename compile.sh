#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "$0")" && pwd)
OUT_DIR=$ROOT_DIR/build

mkdir -p "$OUT_DIR"
solc --version
solc --bin --abi --optimize --overwrite -o "$OUT_DIR" "$ROOT_DIR/VersionedRegistry.sol"
echo "artifacts written to $OUT_DIR"
