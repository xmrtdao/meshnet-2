#!/bin/bash

# Placeholder for Termux Monero miner path
XMRIG_PATH="/data/data/com.termux/files/usr/bin/xmrig"

# Ensure MESHNET directory exists on sdcard
mkdir -p /sdcard/MESHNET

# Rig ID file
RIG_ID_FILE="$HOME/.xmrt_rigid"

# Scoreboard file on sdcard
SCOREBOARD_FILE="/sdcard/MESHNET/scoreboard.json"

# Function to log hash count (simplified for demonstration)
log_hash_count() {
    local timestamp=$(date +%s)
    local rig_id=$(cat "$RIG_ID_FILE" 2>/dev/null || echo "unknown_rig")
    local current_hashes=$(( RANDOM % 10000 + 1000 )) # Simulate hash count

    echo "{\"timestamp\": $timestamp, \"rig_id\": \"$rig_id\", \"hash_count\": $current_hashes}" >> "$SCOREBOARD_FILE"
    echo "Logged $current_hashes hashes for rig $rig_id"
}

# Main mining loop (simplified)
start_mining() {
    echo "Starting MESHNET miner..."
    
    # Simulate XMRig call with rig ID
    if [ -f "$XMRIG_PATH" ]; then
        echo "Running XMRig: $XMRIG_PATH --rig-id=$(cat $RIG_ID_FILE)"
        # $XMRIG_PATH --rig-id=$(cat $RIG_ID_FILE) &
    else
        echo "XMRig not found at $XMRIG_PATH. Simulating mining."
    fi

    while true;
    do
        log_hash_count
        sleep 60 # Log every minute
    done
}

# Function to sync with local MeshNode
sync_data() {
    # Check if Scoreboard file has data
    if [ -s "$SCOREBOARD_FILE" ]; then
        # Read the last line (most recent data entry)
        LATEST_ENTRY=$(tail -n 1 "$SCOREBOARD_FILE" | tr -d '\n')
        
        # Post to local MeshNode API
        response=$(curl -s -X POST -H "Content-Type: application/json" -d "$LATEST_ENTRY" http://localhost:8000/submit_stats)
        
        echo "Synced with MeshNode: $response"
    else
        echo "No data to sync."
    fi
}

# Check for rig ID
if [ ! -f "$RIG_ID_FILE" ]; then
    echo "Enter your rig ID:"
    read USER_RIG_ID
    echo "$USER_RIG_ID" > "$RIG_ID_FILE"
    echo "Rig ID saved to $RIG_ID_FILE"
fi

# Start mining in background and sync periodically
start_mining &
MINER_PID=$!

# Simple loop to periodically sync (can be improved with network status checks)
while true;
do
    sleep 300 # Sync every 5 minutes
    sync_data
done

wait $MINER_PID


