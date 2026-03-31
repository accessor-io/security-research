# Auto-Shell Feature Guide

When a remote client connects to the same server you're observing, a shell automatically opens to that client.

## Quick Start

### Basic Auto-Shell Mode

```bash
# Monitor server and auto-shell new clients
./smart_network_tool.py auto-shell 192.168.1.100:8888
```

This will:
- Monitor the server for new client connections
- Automatically open an interactive shell when a new client connects
- Continue monitoring for more clients

### Monitor with Auto-Shell Option

```bash
# Monitor with auto-shell enabled
./smart_network_tool.py monitor 192.168.1.100:8888 --auto-shell --interval 2
```

## How It Works

1. **Monitor Server**: Continuously checks for new client connections
2. **Detect New Client**: When a new IP connects to the server
3. **Auto-Connect**: Attempts to connect to the client's mesh node (port 8888)
4. **Open Shell**: If connection succeeds, opens interactive shell automatically

## Usage Examples

### Example 1: Basic Auto-Shell

```bash
# Terminal 1: Start mesh on server
./smart_network_tool.py mesh start --port 8888

# Terminal 2: Monitor and auto-shell
./smart_network_tool.py auto-shell 192.168.1.100:8888
```

When a new client connects to the server, you'll see:
```
[!] NEW CLIENT DETECTED: 192.168.1.50
[*] Attempting to open shell...
[+] Connected to 192.168.1.50:8888
[*] Opening interactive shell...

192.168.1.50:8888:/$ 
```

### Example 2: Monitor Specific Port

```bash
# Only auto-shell clients connecting to port 80
./smart_network_tool.py auto-shell 192.168.1.100:8888 --port 80
```

### Example 3: Fast Monitoring

```bash
# Check every second for faster detection
./smart_network_tool.py auto-shell 192.168.1.100:8888 --interval 1
```

## Requirements

For auto-shell to work:

1. **Server must have mesh node running**
   ```bash
   ./smart_network_tool.py mesh start --port 8888
   ```

2. **Client must have mesh node running** (for automatic connection)
   - If client doesn't have mesh, connection will fail
   - You can manually connect later

3. **Both must be on same network** or reachable

## Interactive Shell

Once shell opens, you can:

```bash
# Execute commands
192.168.1.50:8888:/$ ls -la
192.168.1.50:8888:/$ whoami
192.168.1.50:8888:/$ pwd

# Change directory
192.168.1.50:8888:/$ cd /tmp
192.168.1.50:8888:/tmp$ 

# Exit shell
192.168.1.50:8888:/tmp$ exit
```

After exiting, monitoring continues and will open new shells for new clients.

## Complete Workflow

```bash
# Step 1: Start mesh on target server
./smart_network_tool.py mesh start --port 8888

# Step 2: Start auto-shell monitoring
./smart_network_tool.py auto-shell 192.168.1.100:8888

# Step 3: Wait for clients to connect
# When client connects, shell automatically opens

# Step 4: Use the shell
# Execute commands, explore, etc.

# Step 5: Exit shell (monitoring continues)
# Type 'exit' to close shell but keep monitoring
```

## Advanced Usage

### Monitor Multiple Servers

```bash
# Terminal 1
./smart_network_tool.py auto-shell 192.168.1.100:8888

# Terminal 2  
./smart_network_tool.py auto-shell 192.168.1.101:8888

# Terminal 3
./smart_network_tool.py auto-shell 192.168.1.102:8888
```

### Combine with Manual Shell

```bash
# Auto-shell for new clients
./smart_network_tool.py auto-shell 192.168.1.100:8888

# In another terminal, manually shell existing client
./smart_network_tool.py shell 192.168.1.50:8888
```

## Troubleshooting

### "Mesh connection failed"

**Cause**: Client doesn't have mesh node running

**Solution**: 
- Client needs to run: `./smart_network_tool.py mesh start --port 8888`
- Or manually connect later: `./smart_network_tool.py shell 192.168.1.50:8888`

### "Failed to connect to peer"

**Cause**: Network connectivity issue

**Solution**:
- Check firewall rules
- Verify network connectivity: `ping 192.168.1.50`
- Check if mesh is running on client

### Shell opens but commands don't work

**Cause**: Client's mesh node doesn't have shell service registered

**Solution**: Make sure client started mesh with: `./smart_network_tool.py mesh start`

## Security Note

This feature automatically connects to new clients. Only use on:
- Systems you own
- Authorized networks
- Test environments
- With proper security measures

## Tips

1. **Use fast intervals** (--interval 1-2) for quicker detection
2. **Monitor specific ports** (--port 80) to focus on specific services
3. **Keep monitoring running** - it continues after each shell session
4. **Multiple terminals** - run auto-shell in separate terminals for multiple servers

