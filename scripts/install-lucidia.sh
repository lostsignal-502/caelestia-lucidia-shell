#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build"
BIN_DIR="${HOME}/.local/bin"

echo "==> Building Lucidia C++ plugins & Liquid Glass SDF shaders..."
cmake -B "$BUILD_DIR" -G Ninja -DENABLE_MODULES="plugin" "$ROOT_DIR"
cmake --build "$BUILD_DIR" -j"$(nproc)"

if [[ "${1:-}" == "--system" ]]; then
    echo "==> Installing Lucidia system-wide (requires sudo)..."
    sudo cmake --install "$BUILD_DIR"
else
    mkdir -p "$BIN_DIR"
    cat > "$BIN_DIR/lucidia" <<EOF
#!/usr/bin/env bash
exec "$ROOT_DIR/scripts/run-lucidia.sh" "\$@"
EOF
    chmod +x "$BIN_DIR/lucidia"
    echo "==> Installed user launcher at: $BIN_DIR/lucidia"
    echo "    Run: lucidia --replace"
fi
