#!/bin/bash

#######################################################################
# Sui Full Node Removal and Cleanup Script
# 
# This script will:
# 1. Stop and disable the sui-node systemd service
# 2. Remove sui-node and sui-tool binaries
# 3. Remove sui user
# 4. Remove configuration files (/opt/sui)
# 5. Optionally remove blockchain data (/data)
# 6. Clean up systemd files
#
# Run with: sudo ./remove-sui-fullnode.sh
#######################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Configuration (must match install script)
DATA_DIR="/data"
SUI_USER="sui"
SUI_HOME="/opt/sui"
CONFIG_DIR="${SUI_HOME}/config"
DB_DIR="${DATA_DIR}/sui-db"

echo -e "${RED}========================================${NC}"
echo -e "${RED}  Sui Full Node Removal Script         ${NC}"
echo -e "${RED}========================================${NC}"
echo ""

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root${NC}"
   exit 1
fi

# Confirmation prompt
echo -e "${YELLOW}WARNING: This script will remove the Sui Full Node installation.${NC}"
echo -e "${YELLOW}The following will be removed:${NC}"
echo -e "  - sui-node systemd service"
echo -e "  - sui-node and sui-tool binaries"
echo -e "  - Sui user (${SUI_USER})"
echo -e "  - Configuration directory (${SUI_HOME})"
echo ""
read -p "Are you sure you want to continue? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo -e "${GREEN}Removal cancelled.${NC}"
    exit 0
fi

echo ""
echo -e "${YELLOW}Step 1: Stopping sui-node service...${NC}"

# Stop the systemd service
if systemctl is-active --quiet sui-node 2>/dev/null; then
    systemctl stop sui-node
    echo -e "${GREEN}sui-node service stopped${NC}"
else
    echo -e "${CYAN}sui-node service is not running${NC}"
fi

# Disable the service
if systemctl is-enabled --quiet sui-node 2>/dev/null; then
    systemctl disable sui-node
    echo -e "${GREEN}sui-node service disabled${NC}"
else
    echo -e "${CYAN}sui-node service is not enabled${NC}"
fi

# Kill any remaining sui processes
pkill -f sui-node 2>/dev/null || true
pkill -f sui-tool 2>/dev/null || true
sleep 2

# Free up ports
fuser -k 9184/tcp 2>/dev/null || true
fuser -k 9000/tcp 2>/dev/null || true
fuser -k 8084/tcp 2>/dev/null || true
fuser -k 8084/udp 2>/dev/null || true

echo -e "${GREEN}All sui processes stopped${NC}"

echo -e "${YELLOW}Step 2: Removing systemd service file...${NC}"

if [ -f /etc/systemd/system/sui-node.service ]; then
    rm -f /etc/systemd/system/sui-node.service
    systemctl daemon-reload
    systemctl reset-failed 2>/dev/null || true
    echo -e "${GREEN}Systemd service file removed${NC}"
else
    echo -e "${CYAN}Systemd service file does not exist${NC}"
fi

echo -e "${YELLOW}Step 3: Removing sui binaries...${NC}"

# Remove binaries
if [ -f /usr/local/bin/sui-node ]; then
    rm -f /usr/local/bin/sui-node
    echo -e "${GREEN}sui-node binary removed${NC}"
else
    echo -e "${CYAN}sui-node binary does not exist${NC}"
fi

if [ -f /usr/local/bin/sui-tool ]; then
    rm -f /usr/local/bin/sui-tool
    echo -e "${GREEN}sui-tool binary removed${NC}"
else
    echo -e "${CYAN}sui-tool binary does not exist${NC}"
fi

# Remove any other sui binaries that may have been installed
rm -f /usr/local/bin/sui 2>/dev/null || true
rm -f /usr/local/bin/sui-* 2>/dev/null || true

echo -e "${YELLOW}Step 4: Removing configuration directory...${NC}"

if [ -d "${SUI_HOME}" ]; then
    rm -rf "${SUI_HOME}"
    echo -e "${GREEN}Configuration directory ${SUI_HOME} removed${NC}"
else
    echo -e "${CYAN}Configuration directory ${SUI_HOME} does not exist${NC}"
fi

echo -e "${YELLOW}Step 5: Removing sui user...${NC}"

if id -u ${SUI_USER} > /dev/null 2>&1; then
    userdel ${SUI_USER} 2>/dev/null || true
    echo -e "${GREEN}User ${SUI_USER} removed${NC}"
else
    echo -e "${CYAN}User ${SUI_USER} does not exist${NC}"
fi

echo -e "${YELLOW}Step 6: Handling blockchain data...${NC}"

# Ask about data directory
if [ -d "${DB_DIR}" ]; then
    echo ""
    echo -e "${RED}WARNING: The blockchain database directory exists at ${DB_DIR}${NC}"
    echo -e "${RED}This directory may contain hundreds of GB of data.${NC}"
    echo ""
    read -p "Do you want to remove the blockchain data? This cannot be undone! (y/N): " -n 1 -r
    echo
    if [[ $REPLY =~ ^[Yy]$ ]]; then
        echo -e "${YELLOW}Removing blockchain data (this may take a while)...${NC}"
        rm -rf "${DB_DIR}"
        echo -e "${GREEN}Blockchain data removed${NC}"
        
        # Check if /data directory is empty and ask to remove
        if [ -d "${DATA_DIR}" ] && [ -z "$(ls -A ${DATA_DIR})" ]; then
            read -p "The ${DATA_DIR} directory is now empty. Remove it? (y/N): " -n 1 -r
            echo
            if [[ $REPLY =~ ^[Yy]$ ]]; then
                rmdir "${DATA_DIR}"
                echo -e "${GREEN}${DATA_DIR} directory removed${NC}"
            fi
        fi
    else
        echo -e "${CYAN}Blockchain data preserved at ${DB_DIR}${NC}"
    fi
else
    echo -e "${CYAN}Blockchain database directory ${DB_DIR} does not exist${NC}"
fi

echo -e "${YELLOW}Step 7: Cleaning up temporary files...${NC}"

# Clean up any temporary files from installation
rm -f /tmp/sui-release.tgz 2>/dev/null || true
rm -f /tmp/sui-node 2>/dev/null || true
rm -f /tmp/sui-tool 2>/dev/null || true
rm -f /tmp/sui 2>/dev/null || true
rm -rf /tmp/sui-* 2>/dev/null || true

echo -e "${GREEN}Temporary files cleaned up${NC}"

echo ""
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Removal Complete!                    ${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "The following has been removed:"
echo -e "  ✓ sui-node systemd service"
echo -e "  ✓ sui-node and sui-tool binaries"
echo -e "  ✓ Sui user (${SUI_USER})"
echo -e "  ✓ Configuration directory (${SUI_HOME})"
if [ ! -d "${DB_DIR}" ]; then
    echo -e "  ✓ Blockchain data (${DB_DIR})"
else
    echo -e "  ✗ Blockchain data preserved (${DB_DIR})"
fi
echo ""
echo -e "${YELLOW}Note: System dependencies (packages) installed during setup${NC}"
echo -e "${YELLOW}have NOT been removed as they may be used by other applications.${NC}"
echo ""
echo -e "${CYAN}If you want to remove installed packages, you can run:${NC}"
echo -e "  sudo apt-get remove --purge libprotobuf-dev protobuf-compiler"
echo ""
