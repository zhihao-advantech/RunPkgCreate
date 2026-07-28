#!/bin/bash
# ==============================================
# .run package build script
# ==============================================

# Load config
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
if [ ! -f "${SCRIPT_DIR}/config/packager.conf" ]; then
    echo "Error: config file config/packager.conf not found"
    exit 1
fi
source "${SCRIPT_DIR}/config/packager.conf"

# Validate required config
: "${APP_NAME:?Error: APP_NAME not set in config}"
: "${VERSION:?Error: VERSION not set in config}"

# Auto-detect ARCH
if [ -z "${ARCH:-}" ] || [ "$ARCH" = "auto" ]; then
    case "$(uname -m)" in
        x86_64|amd64)   ARCH="amd64" ;;
        aarch64|arm64)  ARCH="aarch64" ;;
        armv7l|armhf)   ARCH="armhf" ;;
        *)              ARCH="$(uname -m)" ;;
    esac
fi

# Rebuild filename with resolved ARCH
BUILD_FILE_NAME="$(echo "$BUILD_FILE_NAME" | sed "s/auto/$ARCH/")"

# Set paths
OVERLAY_DIR="${SCRIPT_DIR}/overlay"
SCRIPTS_DIR="${SCRIPT_DIR}/scripts"
TEMPLATE_FILE="${SCRIPT_DIR}/templates/install.sh.template"
OUTPUT_PATH="${SCRIPT_DIR}/${OUTPUT_DIR}"
FINAL_OUTPUT="${OUTPUT_PATH}/${BUILD_FILE_NAME}"
LOG_DIR="${SCRIPT_DIR}/log"
BUILD_LOG="${LOG_DIR}/build.log"

# Color output
GREEN='\033[0;32m'
NC='\033[0m'

# Prepare log directory
mkdir -p "$LOG_DIR"
echo "===== Build Start at $(date) =====" > "$BUILD_LOG"

echo -e "${GREEN}======================================${NC}" | tee -a "$BUILD_LOG"
echo -e "  ${APP_NAME} v${VERSION} [${ARCH}]" | tee -a "$BUILD_LOG"
echo -e "  Target: ${BUILD_FILE_NAME}" | tee -a "$BUILD_LOG"
echo -e "${GREEN}======================================${NC}" | tee -a "$BUILD_LOG"

# 1. Environment check
[ ! -d "$OVERLAY_DIR" ] && { echo "Error: overlay directory not found"; exit 1; }
[ ! -f "$TEMPLATE_FILE" ] && { echo "Error: template file not found"; exit 1; }

# 2. Clean and prepare output directory
rm -rf "$OUTPUT_PATH"
mkdir -p "$OUTPUT_PATH"

# 3. Prepare temp build area
BUILD_TEMP=$(mktemp -d)
echo "Using temp build directory: $BUILD_TEMP" | tee -a "$BUILD_LOG"

# 4. Package resource files
PAYLOAD_DIR="${BUILD_TEMP}/payload"
mkdir -p "$PAYLOAD_DIR"

if [ -d "$OVERLAY_DIR" ]; then
    cp -r "$OVERLAY_DIR" "$PAYLOAD_DIR/"
fi

if [ -d "$SCRIPTS_DIR" ]; then
    cp -r "$SCRIPTS_DIR" "$PAYLOAD_DIR/"
else
    mkdir -p "$PAYLOAD_DIR/scripts"
fi

echo -n "Compressing resource package..." | tee -a "$BUILD_LOG"
tar czf "${BUILD_TEMP}/payload.tar.gz" -C "$PAYLOAD_DIR" .
echo -e " ${GREEN}[OK]${NC}" | tee -a "$BUILD_LOG"

# 5. Compute payload checksum
PAYLOAD_CHECKSUM=$(sha256sum "${BUILD_TEMP}/payload.tar.gz" | cut -d' ' -f1)
echo "Payload checksum: $PAYLOAD_CHECKSUM" | tee -a "$BUILD_LOG"

# 6. Process template and substitute variables
sed -e "s|{{APP_NAME}}|${APP_NAME}|g" \
    -e "s|{{VERSION}}|${VERSION}|g" \
    -e "s|{{PAYLOAD_CHECKSUM}}|${PAYLOAD_CHECKSUM}|g" \
    "$TEMPLATE_FILE" > "${BUILD_TEMP}/install_header.sh"

# 7. Merge header and payload
echo -n "Generating final installer package..." | tee -a "$BUILD_LOG"
cat "${BUILD_TEMP}/install_header.sh" "${BUILD_TEMP}/payload.tar.gz" > "$FINAL_OUTPUT"
chmod +x "$FINAL_OUTPUT"
echo -e " ${GREEN}[OK]${NC}" | tee -a "$BUILD_LOG"

# 8. Cleanup temp files
rm -rf "$BUILD_TEMP"

# 9. Print results
echo "" | tee -a "$BUILD_LOG"
echo -e "${GREEN}Build complete!${NC}" | tee -a "$BUILD_LOG"
echo -e "Output: ${FINAL_OUTPUT}" | tee -a "$BUILD_LOG"
echo -e "Size: $(du -h "$FINAL_OUTPUT" | cut -f1)" | tee -a "$BUILD_LOG"
echo "" | tee -a "$BUILD_LOG"
echo "Run the following command to test:" | tee -a "$BUILD_LOG"
echo "  sudo ${FINAL_OUTPUT}" | tee -a "$BUILD_LOG"
