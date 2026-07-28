#!/bin/bash
# ==============================================
# install.sh - copy overlay to root filesystem
# Args: $1 = extract dir
# ==============================================

TEMP_EXTRACT_DIR="$1"

if [ -z "$TEMP_EXTRACT_DIR" ]; then
    echo "[ERROR] install.sh missing argument"
    exit 1
fi

OVERLAY_SRC="$TEMP_EXTRACT_DIR/overlay"
if [ ! -d "$OVERLAY_SRC" ]; then
    echo "[ERROR] overlay directory not found: $OVERLAY_SRC"
    exit 1
fi

CP_OPTS="-r"
[ "$VERBOSE" = "true" ] && CP_OPTS="$CP_OPTS -v"

echo "[install] Copying overlay to / ..."
cp $CP_OPTS "$OVERLAY_SRC/"* /
echo "[install] Overlay installed to /"
