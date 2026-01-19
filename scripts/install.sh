#!/bin/bash

#######################################################################
# Sui Full Node Installation Script for Mainnet
# 
# This script will:
# 1. Install required dependencies
# 2. Download and install sui-node binary
# 3. Download mainnet genesis.blob
# 4. Create fullnode.yaml configuration with mainnet peers
# 5. Download formal snapshot from Cloudflare R2 (free, no credentials needed)
# 6. Set up systemd service for sui-node
#
# Data directory: /data
#######################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Configuration
DATA_DIR="/data"
SUI_USER="root"
SUI_HOME="/data"
CONFIG_DIR="${SUI_HOME}/config"
DB_DIR="${DATA_DIR}/sui-db"
GENESIS_URL="https://github.com/MystenLabs/sui-genesis/raw/main/mainnet/genesis.blob"
NETWORK="mainnet"
SKIP_SNAPSHOT="false"

# Get the latest sui release version
get_latest_version() {
    curl -s https://api.github.com/repos/MystenLabs/sui/releases/latest | grep '"tag_name":' | sed -E 's/.*"([^"]+)".*/\1/'
}

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Sui Full Node Installation Script    ${NC}"
echo -e "${GREEN}  Network: Mainnet                     ${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}This script must be run as root${NC}"
   exit 1
fi

echo -e "${YELLOW}Step 1: Installing system dependencies...${NC}"
apt-get update
apt-get install -y --no-install-recommends \
    tzdata \
    libprotobuf-dev \
    ca-certificates \
    build-essential \
    libssl-dev \
    libclang-dev \
    libpq-dev \
    pkg-config \
    openssl \
    protobuf-compiler \
    git \
    clang \
    cmake \
    curl \
    wget \
    jq

echo -e "${GREEN}Dependencies installed successfully!${NC}"

echo -e "${YELLOW}Step 2: Creating directories...${NC}"
# Running as root user - no need to create separate user
echo -e "${YELLOW}Running as root user${NC}"

# Create directories
mkdir -p ${SUI_HOME}
mkdir -p ${CONFIG_DIR}
mkdir -p ${DATA_DIR}
mkdir -p ${DB_DIR}

echo -e "${GREEN}Directories created successfully!${NC}"

echo -e "${YELLOW}Step 3: Downloading sui-node binary...${NC}"
SUI_VERSION="mainnet-v1.62.1"
echo -e "Latest Sui version: ${SUI_VERSION}"

# Download sui binaries
cd /tmp
DOWNLOAD_URL="https://github.com/MystenLabs/sui/releases/download/${SUI_VERSION}/sui-${SUI_VERSION}-ubuntu-x86_64.tgz"

echo -e "Downloading from: ${DOWNLOAD_URL}"
wget -q --show-progress "${DOWNLOAD_URL}" -O sui-release.tgz || {
    echo -e "${YELLOW}Trying alternative download URL...${NC}"
    # Try mainnet-specific release
    DOWNLOAD_URL="https://github.com/MystenLabs/sui/releases/download/mainnet-${SUI_VERSION#mainnet-}/sui-mainnet-${SUI_VERSION#mainnet-}-ubuntu-x86_64.tgz"
    wget -q --show-progress "${DOWNLOAD_URL}" -O sui-release.tgz
}

tar -xzf sui-release.tgz
cp -f sui-node /usr/local/bin/
cp -f sui-tool /usr/local/bin/ 2>/dev/null || true
chmod +x /usr/local/bin/sui-node
chmod +x /usr/local/bin/sui-tool 2>/dev/null || true
rm -rf sui-release.tgz

echo -e "${GREEN}sui-node binary installed successfully!${NC}"
sui-node --version || echo "sui-node installed"

echo -e "${YELLOW}Step 4: Downloading mainnet genesis.blob...${NC}"
curl -fLJ "${GENESIS_URL}" -o ${CONFIG_DIR}/genesis.blob
echo -e "${GREEN}Genesis blob downloaded successfully!${NC}"

echo -e "${YELLOW}Step 5: Creating fullnode.yaml configuration...${NC}"

cat > ${CONFIG_DIR}/fullnode.yaml << 'EOF'
# Sui Full Node Configuration for Mainnet
# Data stored in /data directory

# Database path - blockchain data stored here
db-path: "/data/sui-db"

# Network configuration
network-address: "/dns/localhost/tcp/8080/http"
metrics-address: "0.0.0.0:9184"
json-rpc-address: "0.0.0.0:9000"

# Enable event processing for RPC
enable-event-processing: true

# P2P Configuration with Mainnet seed peers
p2p-config:
  listen-address: "0.0.0.0:8084"
  seed-peers:
    - address: /dns/mel-00.mainnet.sui.io/udp/8084
      peer-id: d32b55bdf1737ec415df8c88b3bf91e194b59ee3127e3f38ea46fd88ba2e7849
    - address: /dns/ewr-00.mainnet.sui.io/udp/8084
      peer-id: c7bf6cb93ca8fdda655c47ebb85ace28e6931464564332bf63e27e90199c50ee
    - address: /dns/ewr-01.mainnet.sui.io/udp/8084
      peer-id: 3227f8a05f0faa1a197c075d31135a366a1c6f3d4872cb8af66c14dea3e0eb66
    - address: /dns/lhr-00.mainnet.sui.io/udp/8084
      peer-id: c619a5e0f8f36eac45118c1f8bda28f0f508e2839042781f1d4a9818043f732c
    - address: /dns/sui-mainnet-ssfn-1.nodeinfra.com/udp/8084
      peer-id: 0c52ca8d2b9f51be4a50eb44ace863c05aadc940a7bd15d4d3f498deb81d7fc6
    - address: /dns/sui-mainnet-ssfn-2.nodeinfra.com/udp/8084
      peer-id: 1dbc28c105aa7eb9d1d3ac07ae663ea638d91f2b99c076a52bbded296bd3ed5c
    - address: /dns/sui-mainnet-ssfn-ashburn-na.overclock.run/udp/8084
      peer-id: 5ff8461ab527a8f241767b268c7aaf24d0312c7b923913dd3c11ee67ef181e45
    - address: /dns/sui-mainnet-ssfn-dallas-na.overclock.run/udp/8084
      peer-id: e1a4f40d66f1c89559a195352ba9ff84aec28abab1d3aa1c491901a252acefa6
    - address: /dns/ssn01.mainnet.sui.rpcpool.com/udp/8084
      peer-id: fadb7ccb0b7fc99223419176e707f5122fef4ea686eb8e80d1778588bf5a0bcd
    - address: /dns/ssn02.mainnet.sui.rpcpool.com/udp/8084
      peer-id: 13783584a90025b87d4604f1991252221e5fd88cab40001642f4b00111ae9b7e

# Genesis configuration
genesis:
  genesis-file-location: "/opt/sui/config/genesis.blob"

# Enable gRPC indexing (recommended)
rpc:
  enable-indexing: true

# Pruning configuration
authority-store-pruning-config:
  num-latest-epoch-dbs-to-retain: 3
  epoch-db-pruning-period-secs: 3600
  num-epochs-to-retain: 1
  num-epochs-to-retain-for-checkpoints: 2
  max-checkpoints-in-batch: 10
  max-transactions-in-batch: 1000
  pruning-run-delay-seconds: 60

# Archival fallback for checkpoint sync
state-archive-read-config:
  - ingestion-url: "https://checkpoints.mainnet.sui.io"
    concurrency: 5
EOF

echo -e "${GREEN}Configuration file created successfully!${NC}"

echo -e "${YELLOW}Step 6: Formal snapshot download...${NC}"
if [ "${SKIP_SNAPSHOT}" = "true" ]; then
    echo -e "${YELLOW}Skipping snapshot download (SKIP_SNAPSHOT=true)${NC}"
    echo -e "${YELLOW}To download snapshot later, run:${NC}"
    echo -e "sui-tool download-formal-snapshot --latest --genesis ${CONFIG_DIR}/genesis.blob --network mainnet --path ${DB_DIR} --num-parallel-downloads 50 --no-sign-request"
else
    echo -e "${YELLOW}Using Cloudflare R2 (free, no credentials required)${NC}"

    # Stop any existing sui-node or sui-tool processes to free up ports
    echo -e "${YELLOW}Stopping any existing sui processes...${NC}"
    systemctl stop sui-node 2>/dev/null || true
    pkill -f sui-node 2>/dev/null || true
    pkill -f sui-tool 2>/dev/null || true
    sleep 2

    # Kill any process using the metrics port 9184
    fuser -k 9184/tcp 2>/dev/null || true
    sleep 1

    # Download formal snapshot using sui-tool
    # Using --no-sign-request for free Cloudflare R2 bucket
    if command -v sui-tool &> /dev/null; then
        sui-tool download-formal-snapshot \
            --latest \
            --genesis "${CONFIG_DIR}/genesis.blob" \
            --network mainnet \
            --path "${DB_DIR}" \
            --num-parallel-downloads 50 \
            --no-sign-request || {
                echo -e "${RED}Snapshot download failed. Retrying with fewer parallel downloads...${NC}"
                sleep 5
                sui-tool download-formal-snapshot \
                    --latest \
                    --genesis "${CONFIG_DIR}/genesis.blob" \
                    --network mainnet \
                    --path "${DB_DIR}" \
                    --num-parallel-downloads 10 \
                    --no-sign-request
            }
        echo -e "${GREEN}Formal snapshot downloaded successfully!${NC}"
    else
        echo -e "${RED}Warning: sui-tool not found. Skipping snapshot download.${NC}"
        echo -e "${YELLOW}After installation, run manually:${NC}"
        echo -e "sui-tool download-formal-snapshot --latest --genesis ${CONFIG_DIR}/genesis.blob --network mainnet --path ${DB_DIR} --num-parallel-downloads 50 --no-sign-request"
    fi
fi

echo -e "${YELLOW}Step 7: Setting up permissions...${NC}"
chmod 755 ${DATA_DIR}
chmod 755 ${DB_DIR}
echo -e "${GREEN}Permissions configured successfully!${NC}"

echo -e "${YELLOW}Step 8: Creating systemd service...${NC}"

cat > /etc/systemd/system/sui-node.service << EOF
[Unit]
Description=Sui Full Node
After=network-online.target
Wants=network-online.target

[Service]
User=${SUI_USER}
Group=${SUI_USER}
Type=simple
ExecStart=/usr/local/bin/sui-node --config-path ${CONFIG_DIR}/fullnode.yaml
Restart=always
RestartSec=10
LimitNOFILE=65535
LimitNPROC=65535

# Hardening
ProtectSystem=full
NoNewPrivileges=true
PrivateTmp=true

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable sui-node

echo -e "${GREEN}Systemd service created and enabled!${NC}"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Installation Complete!               ${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
echo -e "Configuration file: ${CONFIG_DIR}/fullnode.yaml"
echo -e "Database directory: ${DB_DIR}"
echo -e "Genesis file: ${CONFIG_DIR}/genesis.blob"
echo ""
echo -e "${YELLOW}To start the node:${NC}"
echo -e "  sudo systemctl start sui-node"
echo ""
echo -e "${YELLOW}To check status:${NC}"
echo -e "  sudo systemctl status sui-node"
echo ""
echo -e "${YELLOW}To view logs:${NC}"
echo -e "  sudo journalctl -u sui-node -f"
echo ""
echo -e "${YELLOW}RPC Endpoints:${NC}"
echo -e "  JSON-RPC: http://localhost:9000"
echo -e "  Metrics:  http://localhost:9184/metrics"
echo ""
echo -e "${YELLOW}Hardware Requirements (Recommended):${NC}"
echo -e "  - CPUs: 8 physical cores / 16 vCPUs"
echo -e "  - RAM: 128 GB"
echo -e "  - Storage: 4 TB NVMe SSD"
echo ""
echo -e "${RED}Important: Make sure you have downloaded the formal snapshot before starting!${NC}"
echo -e "${RED}Starting from genesis will take a very long time and consume excessive resources.${NC}"
