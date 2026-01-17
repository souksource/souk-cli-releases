#!/bin/bash
#
# Souk CLI Installer
# Usage: curl -sSL https://raw.githubusercontent.com/souksource/souk-cli/main/scripts/install.sh | bash
#

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
GITHUB_ORG="souksource"
REPO_NAME="souk-cli-releases"
BINARY_NAME="souk-cli"
INSTALL_DIR="/usr/local/bin"
INSTALL_DIR_USER="$HOME/.local/bin"

# Detect OS and Architecture
detect_platform() {
    OS=$(uname -s | tr '[:upper:]' '[:lower:]')
    ARCH=$(uname -m)

    case "$OS" in
        linux)
            OS="linux"
            ;;
        darwin)
            OS="darwin"
            ;;
        mingw*|msys*|cygwin*)
            OS="windows"
            ;;
        *)
            echo -e "${RED}Error: Unsupported operating system: $OS${NC}"
            exit 1
            ;;
    esac

    case "$ARCH" in
        x86_64|amd64)
            ARCH="amd64"
            ;;
        aarch64|arm64)
            ARCH="arm64"
            ;;
        *)
            echo -e "${RED}Error: Unsupported architecture: $ARCH${NC}"
            exit 1
            ;;
    esac

    PLATFORM="${OS}-${ARCH}"
    echo -e "${BLUE}Detected platform: ${PLATFORM}${NC}"
}

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check prerequisites
check_prerequisites() {
    echo -e "${BLUE}Checking prerequisites...${NC}"

    # Check for curl or wget
    if ! command_exists curl && ! command_exists wget; then
        echo -e "${RED}Error: curl or wget is required${NC}"
        exit 1
    fi

    # Check for Docker
    if ! command_exists docker; then
        echo -e "${YELLOW}Warning: Docker is not installed${NC}"
        echo -e "${YELLOW}Souk CLI requires Docker to run. Please install Docker first.${NC}"
        echo ""
        echo "Install Docker:"
        echo "  - Linux: https://docs.docker.com/engine/install/"
        echo "  - macOS: https://docs.docker.com/desktop/mac/install/"
        echo ""
        read -p "Continue anyway? (y/N) " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            exit 1
        fi
    else
        echo -e "${GREEN}✓ Docker is installed${NC}"
        
        # Check if Docker is running
        if ! docker info >/dev/null 2>&1; then
            echo -e "${YELLOW}Warning: Docker is not running${NC}"
            echo "Please start Docker before using souk-cli"
        else
            echo -e "${GREEN}✓ Docker is running${NC}"
        fi
    fi
}

# Get latest release version
get_latest_version() {
    if command_exists curl; then
        VERSION=$(curl -sSL "https://api.github.com/repos/${GITHUB_ORG}/${REPO_NAME}/releases/latest" | grep '"tag_name"' | sed -E 's/.*"([^"]+)".*/\1/')
    else
        VERSION=$(wget -qO- "https://api.github.com/repos/${GITHUB_ORG}/${REPO_NAME}/releases/latest" | grep '"tag_name"' | sed -E 's/.*"([^"]+)".*/\1/')
    fi

    if [ -z "$VERSION" ]; then
        VERSION="v1.0.0"  # Default version if API fails
        echo -e "${YELLOW}Could not fetch latest version, using ${VERSION}${NC}"
    else
        echo -e "${BLUE}Latest version: ${VERSION}${NC}"
    fi
}

# Download binary
download_binary() {
    local url="https://github.com/${GITHUB_ORG}/${REPO_NAME}/releases/download/${VERSION}/${BINARY_NAME}-${PLATFORM}"
    
    if [ "$OS" = "windows" ]; then
        url="${url}.exe"
    fi

    echo -e "${BLUE}Downloading ${BINARY_NAME} from ${url}...${NC}"

    TEMP_DIR=$(mktemp -d)
    TEMP_FILE="${TEMP_DIR}/${BINARY_NAME}"

    if command_exists curl; then
        curl -sSL "$url" -o "$TEMP_FILE"
    else
        wget -q "$url" -O "$TEMP_FILE"
    fi

    if [ ! -f "$TEMP_FILE" ]; then
        echo -e "${RED}Error: Download failed${NC}"
        exit 1
    fi

    chmod +x "$TEMP_FILE"
    echo -e "${GREEN}✓ Download complete${NC}"
}

# Install binary
install_binary() {
    echo -e "${BLUE}Installing ${BINARY_NAME}...${NC}"

    # Try system-wide installation first
    if [ -w "$INSTALL_DIR" ]; then
        mv "$TEMP_FILE" "${INSTALL_DIR}/${BINARY_NAME}"
        echo -e "${GREEN}✓ Installed to ${INSTALL_DIR}/${BINARY_NAME}${NC}"
    elif command_exists sudo; then
        echo "Requesting sudo access to install to ${INSTALL_DIR}..."
        sudo mv "$TEMP_FILE" "${INSTALL_DIR}/${BINARY_NAME}"
        echo -e "${GREEN}✓ Installed to ${INSTALL_DIR}/${BINARY_NAME}${NC}"
    else
        # Fallback to user directory
        mkdir -p "$INSTALL_DIR_USER"
        mv "$TEMP_FILE" "${INSTALL_DIR_USER}/${BINARY_NAME}"
        echo -e "${GREEN}✓ Installed to ${INSTALL_DIR_USER}/${BINARY_NAME}${NC}"
        
        # Check if user bin is in PATH
        if [[ ":$PATH:" != *":$INSTALL_DIR_USER:"* ]]; then
            echo ""
            echo -e "${YELLOW}Add this to your ~/.bashrc or ~/.zshrc:${NC}"
            echo -e "  export PATH=\"\$PATH:$INSTALL_DIR_USER\""
        fi
    fi

    # Cleanup
    rm -rf "$TEMP_DIR"
}

# Verify installation
verify_installation() {
    echo ""
    if command_exists "$BINARY_NAME"; then
        echo -e "${GREEN}✓ Installation successful!${NC}"
        echo ""
        $BINARY_NAME --help
    else
        echo -e "${YELLOW}Installation complete. You may need to restart your terminal or add the install directory to your PATH.${NC}"
    fi
}

# Print next steps
print_next_steps() {
    echo ""
    echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
    echo -e "${GREEN}  Souk CLI installed successfully!${NC}"
    echo -e "${GREEN}════════════════════════════════════════════════════════════${NC}"
    echo ""
    echo -e "${BLUE}Next steps:${NC}"
    echo ""
    echo "  1. Configure the CLI with your GitHub token:"
    echo -e "     ${YELLOW}souk-cli config init${NC}"
    echo ""
    echo "  2. Run the full setup to deploy souk-reference:"
    echo -e "     ${YELLOW}souk-cli setup${NC}"
    echo ""
    echo "  3. Check the status of your services:"
    echo -e "     ${YELLOW}souk-cli status${NC}"
    echo ""
    echo -e "${BLUE}Need a GitHub token?${NC}"
    echo "  → https://github.com/settings/tokens"
    echo "  → Select scope: read:packages"
    echo ""
}

# Main
main() {
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║       Souk CLI Installer              ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════╝${NC}"
    echo ""

    detect_platform
    check_prerequisites
    get_latest_version
    download_binary
    install_binary
    verify_installation
    print_next_steps
}

main "$@"
