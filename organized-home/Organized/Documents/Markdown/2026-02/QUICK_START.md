# Quick Start Guide

## Common Issues and Solutions

### Issue: Permission denied when starting mesh

**Error:** `PermissionError: [Errno 1] Operation not permitted`

**Solution:** Use a port above 1024 (ports below 1024 require root)

```bash
# Use port 8888 or higher (default)
./smart_network_tool.py mesh start --port 8888

# Or use any port above 1024
./smart_network_tool.py mesh start --port 9999
```

### Issue: Port already in use

**Error:** `Address already in use`

**Solution:** Use a different port

```bash
./smart_network_tool.py mesh start --port 8889
```

## Basic Usage

### Step 1: Start Mesh Node on Target Server

On the server you want to observe:

```bash
# Use a port above 1024
./smart_network_tool.py mesh start --port 8888
```

You should see:
```
[*] Mesh node started on port 8888 (ID: abc12345)
[*] Mesh node running. Press Ctrl+C to stop
```

### Step 2: Connect from Your Machine

From your machine:

```bash
# Connect to the server
./smart_network_tool.py mesh connect 192.168.1.100 --port 8888
```

You should see:
```
[+] Connected to peer 192.168.1.100:8888 (ID: xyz67890)
```

### Step 3: Observe the Server

```bash
# See all connections
./smart_network_tool.py observe 192.168.1.100:8888

# See who's connected to web server (port 80)
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 80

# Monitor dynamically
./smart_network_tool.py monitor 192.168.1.100:8888 --interval 5
```

## Troubleshooting

### "Failed to connect to peer"

**Possible causes:**
1. Mesh node not running on target
2. Firewall blocking connection
3. Wrong IP address or port

**Solutions:**
```bash
# Check if mesh is running on target
# On target machine, verify:
./smart_network_tool.py mesh start --port 8888

# Check firewall
# On target machine:
# macOS: Check System Preferences > Security & Privacy > Firewall
# Linux: Check iptables or ufw

# Verify IP and port
ping 192.168.1.100
telnet 192.168.1.100 8888
```

### "Invalid peer format"

**Error:** `[-] Invalid peer format. Use host:port`

**Solution:** Always use `host:port` format

```bash
# Correct:
./smart_network_tool.py observe 192.168.1.100:8888

# Wrong:
./smart_network_tool.py observe 192.168.1.100
./smart_network_tool.py observe 192.168.1.100 8888
```

### "No connections found"

**Possible causes:**
1. Server has no active connections
2. Insufficient permissions on target
3. psutil not installed (uses fallback)

**Solutions:**
```bash
# Install psutil for better results
pip3 install psutil

# Check manually on target server
# On target:
netstat -tn  # Linux
netstat -an | grep ESTABLISHED  # macOS
```

## Command Reference

### Mesh Commands

```bash
# Start mesh node
./smart_network_tool.py mesh start --port 8888

# Connect to peer
./smart_network_tool.py mesh connect 192.168.1.100 --port 8888

# Discover peers
./smart_network_tool.py mesh discover 192.168.1.0/24 --port 8888
```

### Observation Commands

```bash
# Observe all connections
./smart_network_tool.py observe 192.168.1.100:8888

# Observe specific type
./smart_network_tool.py observe 192.168.1.100:8888 --type listeners
./smart_network_tool.py observe 192.168.1.100:8888 --type established

# See connected clients
./smart_network_tool.py who-connected 192.168.1.100:8888

# Monitor specific port
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 80

# Dynamic monitoring
./smart_network_tool.py monitor 192.168.1.100:8888 --interval 5 --duration 60
```

## Testing Without Network

If you want to test the tool without a network:

1. **Start mesh on localhost:**
```bash
./smart_network_tool.py mesh start --port 8888
```

2. **In another terminal, connect:**
```bash
./smart_network_tool.py mesh connect 127.0.0.1 --port 8888
```

3. **Observe localhost:**
```bash
./smart_network_tool.py observe 127.0.0.1:8888
```

## Getting Help

```bash
# Show all commands
./smart_network_tool.py --help

# Show command-specific help
./smart_network_tool.py observe --help
./smart_network_tool.py mesh --help
```

## Example Workflow

```bash
# Terminal 1: On server (192.168.1.100)
./smart_network_tool.py mesh start --port 8888

# Terminal 2: From your machine
# Connect
./smart_network_tool.py mesh connect 192.168.1.100 --port 8888

# Observe
./smart_network_tool.py observe 192.168.1.100:8888

# See who's connected to web server
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 80

# Monitor in real-time
./smart_network_tool.py monitor 192.168.1.100:8888 --interval 3
```

