# Sui Full Node Installation Scripts

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Sui Network](https://img.shields.io/badge/Network-Mainnet-blue)](https://sui.io/)
[![Platform](https://img.shields.io/badge/Platform-Ubuntu-orange)](https://ubuntu.com/)

A streamlined set of scripts to deploy and manage a **Sui Full Node** on Ubuntu Linux. These scripts automate the entire setup process including binary installation, configuration, snapshot download, and systemd service configuration.

## Features

- **One-command installation** - Deploy a fully configured Sui Full Node
- **Automatic snapshot download** - Uses free Cloudflare R2 for fast synchronization
- **Systemd integration** - Automatic startup and service management
- **Pre-configured mainnet peers** - Optimized P2P configuration
- **Clean removal script** - Completely uninstall with optional data preservation

## Requirements

### Hardware Requirements

| Resource | Minimum | Recommended |
|----------|---------|-------------|
| CPU | 4 cores | 8 physical cores / 16 vCPUs |
| RAM | 32 GB | 128 GB |
| Storage | 2 TB SSD | 4 TB NVMe SSD |
| Network | 100 Mbps | 1 Gbps |

### Software Requirements

- **Operating System**: Ubuntu 20.04 LTS or later
- **Privileges**: Root access required
- **Ports**: 8084 (P2P), 9000 (JSON-RPC), 9184 (Metrics)

## Quick Start

### Installation

```bash
# Clone the repository
git clone https://github.com/jaspreetsingh17/sui-fullnode.git
cd sui-fullnode/scripts

# Make the script executable
chmod +x install.sh

# Run the installation script
sudo ./install.sh
```

The installation script will:
1. Install system dependencies
2. Download and install `sui-node` binary
3. Download mainnet genesis blob
4. Create optimized `fullnode.yaml` configuration
5. Download the latest formal snapshot from Cloudflare R2
6. Set up systemd service

### Start the Node

```bash
# Start the node
sudo systemctl start sui-node

# Check status
sudo systemctl status sui-node

# View logs
sudo journalctl -u sui-node -f
```

## Directory Structure

After installation, the following directories are created:

```
/data/
├── sui-db/          # Blockchain database
└── config/
    ├── fullnode.yaml    # Node configuration
    └── genesis.blob     # Mainnet genesis file
```

## Endpoints

Once the node is running, the following endpoints are available:

| Endpoint | URL | Description |
|----------|-----|-------------|
| JSON-RPC | `http://localhost:9000` | Main RPC endpoint |
| Metrics | `http://localhost:9184/metrics` | Prometheus metrics |
| P2P | `0.0.0.0:8084` | Peer-to-peer connections |

### Test RPC Connection

```bash
curl --location --request POST 'http://localhost:9000/' \
--header 'Content-Type: application/json' \
--data-raw '{
  "jsonrpc": "2.0",
  "id": 1,
  "method": "sui_getLatestCheckpointSequenceNumber",
  "params": []
}'
```

## Management Commands

### Service Control

```bash
# Start node
sudo systemctl start sui-node

# Stop node
sudo systemctl stop sui-node

# Restart node
sudo systemctl restart sui-node

# Enable auto-start on boot
sudo systemctl enable sui-node

# Disable auto-start
sudo systemctl disable sui-node
```

### Logs & Monitoring

```bash
# View live logs
sudo journalctl -u sui-node -f

# View last 100 lines
sudo journalctl -u sui-node -n 100

# Check sync status
curl -s http://localhost:9000 -X POST -H "Content-Type: application/json" \
  -d '{"jsonrpc":"2.0","id":1,"method":"sui_getLatestCheckpointSequenceNumber","params":[]}' | jq
```

## Removal

To completely remove the Sui Full Node:

```bash
chmod +x remove.sh
sudo ./remove.sh
```

The removal script will:
- Stop and disable the systemd service
- Remove `sui-node` and `sui-tool` binaries
- Remove configuration files
- Optionally remove blockchain data (with confirmation)

## Important Notes

1. **Snapshot Required**: Starting from genesis takes an extremely long time. The installation script automatically downloads the latest formal snapshot.

2. **Skip Snapshot**: If you want to skip the snapshot download during installation:
   ```bash
   SKIP_SNAPSHOT=true sudo ./install.sh
   ```

3. **Manual Snapshot Download**: If needed later, you can download the snapshot manually:
   ```bash
   sui-tool download-formal-snapshot \
     --latest \
     --genesis /data/config/genesis.blob \
     --network mainnet \
     --path /data/sui-db \
     --num-parallel-downloads 50 \
     --no-sign-request
   ```

4. **Firewall**: Make sure to open the required ports:
   ```bash
   sudo ufw allow 8084/tcp
   sudo ufw allow 8084/udp
   sudo ufw allow 9000/tcp
   sudo ufw allow 9184/tcp
   ```

## Monitoring with Prometheus

The node exposes metrics at `http://localhost:9184/metrics` compatible with Prometheus.

Example Prometheus scrape configuration:

```yaml
scrape_configs:
  - job_name: 'sui-node'
    static_configs:
      - targets: ['localhost:9184']
```

## Resources

- [Sui Official Website](https://sui.io/)
- [Sui Documentation](https://docs.sui.io/)
- [Sui GitHub Repository](https://github.com/MystenLabs/sui)
- [Sui Discord](https://discord.gg/sui)

---

If this project helped you, please consider giving it a star!
