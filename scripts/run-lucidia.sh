#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"

# Build the C++ plugin (including the Liquid Glass SDF shader) if needed
if [[ ! -d "$BUILD_DIR/qml/Caelestia" ]] || [[ "${1:-}" == "--build" ]]; then
    cmake -B "$BUILD_DIR" -G Ninja -DENABLE_MODULES="plugin" "$ROOT_DIR"
    cmake --build "$BUILD_DIR" -j"$(nproc)"
    if [[ "${1:-}" == "--build" ]]; then
        shift
    fi
fi

# Prefer Lucidia's freshly compiled QML modules over the system-installed Caelestia ones
export QML2_IMPORT_PATH="$BUILD_DIR/qml:${QML2_IMPORT_PATH:-}"
export QML_IMPORT_PATH="$BUILD_DIR/qml:${QML_IMPORT_PATH:-}"

# Stop any running Caelestia/Quickshell instance if --replace is passed
if [[ "${1:-}" == "--replace" ]]; then
    shift
    caelestia shell -k 2>/dev/null || true
    qs kill -a 2>/dev/null || true
    sleep 0.4
fi

exec qs -p "$ROOT_DIR" "$@"
