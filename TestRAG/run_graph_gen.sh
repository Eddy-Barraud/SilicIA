#!/bin/sh
set -e
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC_PATH="$SCRIPT_DIR/test_graph_gen.swift"
BIN_PATH="$SCRIPT_DIR/test_graph_gen"

if [ ! -f "$BIN_PATH" ] || [ "$SRC_PATH" -nt "$BIN_PATH" ]; then
    echo "🔨 Compiling TestRAG/test_graph_gen.swift..."
    swiftc "$SRC_PATH" \
        -parse-as-library \
        -O \
        -o "$BIN_PATH"
fi

exec "$BIN_PATH" "$@"
