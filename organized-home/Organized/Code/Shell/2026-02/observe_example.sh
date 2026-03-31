#!/bin/bash
# Example: Dynamic Server Observation

echo "=== Dynamic Server Observation Example ==="
echo ""

echo "1. Start mesh node on target server:"
echo "   ./smart_network_tool.py mesh start --port 8888"
echo ""

echo "2. Connect to server and observe connections:"
echo "   ./smart_network_tool.py mesh connect 192.168.1.100"
echo "   ./smart_network_tool.py observe 192.168.1.100:8888"
echo ""

echo "3. See who's connected to the same server:"
echo "   ./smart_network_tool.py who-connected 192.168.1.100:8888"
echo ""

echo "4. Monitor specific port (e.g., web server):"
echo "   ./smart_network_tool.py who-connected 192.168.1.100:8888 --port 80"
echo ""

echo "5. Dynamic real-time monitoring:"
echo "   ./smart_network_tool.py monitor 192.168.1.100:8888 --interval 5 --duration 60"
echo ""

echo "6. Probe a target from the observed server:"
echo "   ./smart_network_tool.py probe 192.168.1.100:8888 --target 10.0.0.50 --target-port 22"
echo ""

echo "=== Complete Workflow ==="
echo ""
echo "# Terminal 1: On target server"
echo "./smart_network_tool.py mesh start --port 8888"
echo ""
echo "# Terminal 2: From your machine"
echo "./smart_network_tool.py mesh connect 192.168.1.100"
echo ""
echo "# See all connections"
echo "./smart_network_tool.py observe 192.168.1.100:8888"
echo ""
echo "# See who's connected to web server"
echo "./smart_network_tool.py who-connected 192.168.1.100:8888 --port 80"
echo ""
echo "# Watch connections in real-time"
echo "./smart_network_tool.py monitor 192.168.1.100:8888 --interval 3"
echo ""

