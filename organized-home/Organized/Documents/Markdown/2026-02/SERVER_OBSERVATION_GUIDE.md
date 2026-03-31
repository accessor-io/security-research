# Dynamic Server Observation Guide

Observe any server you're connecting to and probe to discover who else is connected to the same server.

## Key Features

- **Dynamic Server Observation**: Real-time monitoring of server connections
- **Client Discovery**: See who else is connected to the same server
- **Connection Probing**: Probe machines to identify connected clients
- **Real-time Monitoring**: Watch connections as they happen

## Quick Start

### 1. Start Mesh Node on Target Server

On the server you want to observe:

```bash
./smart_network_tool.py mesh start --port 8888
```

### 2. Connect and Observe

From your machine:

```bash
# Connect to the server
./smart_network_tool.py mesh connect 192.168.1.100 --port 8888

# Observe all connections on that server
./smart_network_tool.py observe 192.168.1.100:8888

# See who's connected to the same server
./smart_network_tool.py who-connected 192.168.1.100:8888
```

## Use Cases

### Use Case 1: See Who's Connected to a Web Server

```bash
# Observe a web server and see all connected clients
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 80

# Output shows:
# - All client IPs connected to port 80
# - Which ports they're using
# - Number of connections per client
```

### Use Case 2: Dynamic Monitoring

Watch connections in real-time:

```bash
# Monitor a server dynamically
./smart_network_tool.py monitor 192.168.1.100:8888 --interval 5 --duration 300

# Shows:
# - New connections as they happen
# - Disconnections in real-time
# - Current connection count
```

### Use Case 3: Probe Target from Observed Server

Use an observed server to probe another target:

```bash
# Probe SSH server from the observed machine
./smart_network_tool.py probe 192.168.1.100:8888 --target 10.0.0.50 --target-port 22

# This uses the observed server's network position to probe the target
```

## Commands

### Observe Server Connections

```bash
# Observe all connections
./smart_network_tool.py observe 192.168.1.100:8888

# Observe only listening ports
./smart_network_tool.py observe 192.168.1.100:8888 --type listeners

# Observe only established connections
./smart_network_tool.py observe 192.168.1.100:8888 --type established
```

**Output shows:**
- All network connections
- Local and remote addresses
- Connection status
- Process IDs (if available)

### Who's Connected to the Server

```bash
# See all clients connected to any service
./smart_network_tool.py who-connected 192.168.1.100:8888

# See clients connected to specific port
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 80
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 22
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 443
```

**Output shows:**
- Client IP addresses
- Ports they're using
- Number of connections per client
- Total connection count

### Dynamic Monitoring

```bash
# Monitor with default settings (5s interval, 60s duration)
./smart_network_tool.py monitor 192.168.1.100:8888

# Custom interval and duration
./smart_network_tool.py monitor 192.168.1.100:8888 --interval 2 --duration 120

# Monitor specific port
./smart_network_tool.py monitor 192.168.1.100:8888 --port 80 --interval 3
```

**Real-time output:**
```
[12:34:56] NEW CONNECTIONS:
  [+] 192.168.1.50 (ports: 54321, 54322)
  [+] 10.0.0.25 (ports: 49152)

[12:34:56] Current: 2 clients, 3 connections
  192.168.1.50: 2 connection(s)
  10.0.0.25: 1 connection(s)

[12:35:01] DISCONNECTED:
  [-] 10.0.0.25

[12:35:01] Current: 1 clients, 2 connections
  192.168.1.50: 2 connection(s)
```

### Probe Target from Observed Server

```bash
# Probe a target server from the observed machine's perspective
./smart_network_tool.py probe 192.168.1.100:8888 --target 10.0.0.50 --target-port 22
./smart_network_tool.py probe 192.168.1.100:8888 --target example.com --target-port 80
```

This uses the observed server's network position to probe the target, which can reveal:
- Connections visible from that network perspective
- Network topology from that vantage point
- Clients that might not be visible from your location

## Complete Workflow

### Step 1: Setup

```bash
# On target server (192.168.1.100)
./smart_network_tool.py mesh start --port 8888
```

### Step 2: Connect and Observe

```bash
# From your machine
./smart_network_tool.py mesh connect 192.168.1.100

# Observe the server
./smart_network_tool.py observe 192.168.1.100:8888
```

### Step 3: See Connected Clients

```bash
# See who's connected to web server
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 80

# See who's connected to SSH
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 22

# See all connections
./smart_network_tool.py who-connected 192.168.1.100:8888
```

### Step 4: Dynamic Monitoring

```bash
# Watch connections in real-time
./smart_network_tool.py monitor 192.168.1.100:8888 --interval 3 --duration 300
```

## Advanced Usage

### Monitor Multiple Servers

```bash
# Monitor multiple servers simultaneously
for server in 192.168.1.100 192.168.1.101 192.168.1.102; do
    ./smart_network_tool.py who-connected $server:8888 &
done
wait
```

### Track Specific Service

```bash
# Monitor web server connections
./smart_network_tool.py monitor 192.168.1.100:8888 --port 80 --interval 2

# Monitor database connections
./smart_network_tool.py monitor 192.168.1.100:8888 --port 3306 --interval 5
```

### Probe from Multiple Vantage Points

```bash
# Probe same target from different observed servers
./smart_network_tool.py probe 192.168.1.100:8888 --target 10.0.0.50 --target-port 22
./smart_network_tool.py probe 192.168.1.101:8888 --target 10.0.0.50 --target-port 22
./smart_network_tool.py probe 192.168.1.102:8888 --target 10.0.0.50 --target-port 22
```

## Understanding Output

### Observe Output

```
SERVER OBSERVATION: 192.168.1.100:8888
================================================================================

Total Connections: 15

Local Address           Remote Address         Status         
-----------------------------------------------------------------
192.168.1.100:80       192.168.1.50:54321     ESTABLISHED    
192.168.1.100:80       10.0.0.25:49152        ESTABLISHED    
192.168.1.100:22       192.168.1.75:12345     ESTABLISHED    
...

Listening Ports: 8

Address                    PID       
-----------------------------------
0.0.0.0:80                 1234      
0.0.0.0:22                 5678      
...
```

### Who-Connected Output

```
CONNECTED CLIENTS TO SERVER: 192.168.1.100:8888
Monitoring port: 80
================================================================================

Server: 192.168.1.100:8888
Total Clients: 3
Total Connections: 5

Client IP            Ports                 Connections    
-------------------------------------------------------
192.168.1.50         54321, 54322          2              
10.0.0.25            49152                 1              
192.168.1.75         12345, 12346, 12347   3              
```

## Use Cases

### 1. Security Monitoring

Monitor who's accessing your servers:

```bash
# Watch for suspicious connections
./smart_network_tool.py monitor 192.168.1.100:8888 --port 22 --interval 1
```

### 2. Load Analysis

See how many clients are connected:

```bash
# Check web server load
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 80
```

### 3. Network Forensics

Investigate connections during an incident:

```bash
# Observe all connections
./smart_network_tool.py observe 192.168.1.100:8888

# See who's connected to specific services
./smart_network_tool.py who-connected 192.168.1.100:8888 --port 3306
```

### 4. Multi-Server Monitoring

Monitor multiple servers:

```bash
for server in server1 server2 server3; do
    echo "=== $server ==="
    ./smart_network_tool.py who-connected $server:8888
done
```

## Technical Details

### How It Works

1. **Connection to Server**: Establishes mesh connection to target server
2. **Query Network State**: Queries the server's network connection table
3. **Parse Connections**: Extracts established connections and listening ports
4. **Filter by Port**: Optionally filters to specific service ports
5. **Extract Clients**: Identifies unique client IPs and their connections
6. **Real-time Updates**: Continuously monitors for changes

### Data Sources

- **psutil** (if available): Direct access to network connections
- **netstat**: Fallback for systems without psutil
- **Process information**: PID tracking when available

### Limitations

- Requires mesh connection to target server
- Depends on server's network visibility
- May not see all connections (depends on permissions)
- Some connections may be hidden by firewall rules

## Security Considerations

**WARNING**: This tool allows observation of network connections. Only use on:
- Systems you own
- Systems you have explicit permission to monitor
- Your own test/lab environments
- Authorized security assessments

**Recommendations:**
- Use on trusted networks only
- Implement proper authentication
- Monitor access logs
- Follow responsible disclosure practices

## Troubleshooting

### "Peer not found"
- Ensure mesh node is running: `./smart_network_tool.py mesh start`
- Check connection: `./smart_network_tool.py mesh connect <host>`

### "No connections found"
- Server may not have active connections
- Check if port is correct
- Verify server is accessible

### "Permission denied"
- May need elevated permissions on target server
- Check if psutil/netstat are accessible

## Tips

1. **Start with observe** to see all connections
2. **Use who-connected** to focus on specific services
3. **Monitor dynamically** for real-time visibility
4. **Probe from multiple servers** for different perspectives
5. **Combine with other tools** for complete picture

