#!/bin/bash
# move_wireshark_files.sh
# Moves web3_env_tls_detector.lua to Wireshark plugins directory and sets up log file
# Run on macOS

# Define paths
LUA_SCRIPT="web3_env_tls_detector.lua"
LOG_FILE="$HOME/Library/Application Support/Plugins/wireshark_web3_exposures.log"
PERSONAL_PLUGIN_DIR="$HOME/.local/lib/wireshark/plugins"
ALT_PLUGIN_DIR="$HOME/.wireshark/plugins"

# Check if Lua script exists
if [ ! -f "$LUA_SCRIPT" ]; then
    echo "Error: $LUA_SCRIPT not found in current directory"
    exit 1
fi

# Create personal plugins directory if it doesn't exist
if [ ! -d "$PERSONAL_PLUGIN_DIR" ]; then
    mkdir -p "$PERSONAL_PLUGIN_DIR"
    echo "Created $PERSONAL_PLUGIN_DIR"
fi

# Move Lua script to personal plugins directory
if mv "$LUA_SCRIPT" "$PERSONAL_PLUGIN_DIR/"; then
    echo "Moved $LUA_SCRIPT to $PERSONAL_PLUGIN_DIR/"
else
    # Try alternative directory
    if [ ! -d "$ALT_PLUGIN_DIR" ]; then
        mkdir -p "$ALT_PLUGIN_DIR"
        echo "Created $ALT_PLUGIN_DIR"
    fi
    if mv "$LUA_SCRIPT" "$ALT_PLUGIN_DIR/"; then
        echo "Moved $LUA_SCRIPT to $ALT_PLUGIN_DIR/"
    else
        echo "Error: Failed to move $LUA_SCRIPT"
        exit 1
    fi
fi

# Ensure log file directory exists and is writable
LOG_DIR=$(dirname "$LOG_FILE")
if [ ! -d "$LOG_DIR" ]; then
    mkdir -p "$LOG_DIR"
    echo "Created $LOG_DIR"
fi
touch "$LOG_FILE"
chmod 666 "$LOG_FILE" 2>/dev/null || echo "Warning: Could not set permissions on $LOG_FILE"
echo "Log file ready at $LOG_FILE"

echo "Setup complete. Restart Wireshark or reload plugins (Analyze > Reload Lua Plugins)."
echo "Check plugin: Help > About Wireshark > Plugins"
