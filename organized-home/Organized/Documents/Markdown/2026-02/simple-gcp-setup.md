# Simple GCP Proxy Setup (No CLI Required)

Since there are Python version issues with gcloud CLI, here's the easiest way:

## Option 1: Web Console Setup (Easiest)

### Step 1: Create VM via Web Console

1. Go to: https://console.cloud.google.com/compute/instances
2. Click **"Create Instance"**
3. Fill in:
   - **Name**: `brazil-proxy`
   - **Region**: `southamerica-east1` (São Paulo)
   - **Zone**: `southamerica-east1-a`
   - **Machine type**: `e2-micro`
   - **Boot disk**: Ubuntu 22.04 LTS
   - **Firewall**: Check both "Allow HTTP traffic" and "Allow HTTPS traffic"
4. Click **"Create"**

### Step 2: SSH into VM (via Web Console)

1. Wait for VM to start (green checkmark)
2. Click **"SSH"** button next to your VM
3. This opens a browser-based SSH terminal

### Step 3: Install Proxy (Copy/Paste These Commands)

In the SSH terminal, run:

```bash
# Install SOCKS5 proxy
sudo apt-get update
sudo apt-get install -y dante-server

# Create config file
sudo tee /etc/danted.conf > /dev/null <<EOF
logoutput: /var/log/danted.log
internal: 0.0.0.0 port = 1080
external: eth0
method: username none
user.privileged: root
user.notprivileged: nobody
client pass {
    from: 0.0.0.0/0 to: 0.0.0.0/0
    log: error connect disconnect
}
pass {
    from: 0.0.0.0/0 to: 0.0.0.0/0
    protocol: tcp udp
    log: error connect disconnect
}
EOF

# Start proxy
sudo systemctl enable danted
sudo systemctl start danted
sudo systemctl status danted
```

### Step 4: Open Firewall Port

1. Go to: https://console.cloud.google.com/networking/firewalls
2. Click **"Create Firewall Rule"**
3. Fill in:
   - **Name**: `allow-socks5`
   - **Direction**: Ingress
   - **Targets**: All instances in the network
   - **Source IP ranges**: `0.0.0.0/0`
   - **Protocols and ports**: Check TCP, enter `1080`
4. Click **"Create"**

### Step 5: Get External IP

1. Go back to: https://console.cloud.google.com/compute/instances
2. Find your `brazil-proxy` VM
3. Copy the **External IP** address

### Step 6: Configure Firefox

Run this on your Mac:

```bash
./configure-firefox-proxy.sh
```

When prompted:
- Proxy type: `socks5`
- Proxy host: `YOUR_EXTERNAL_IP` (from step 5)
- Proxy port: `1080`

Then restart Firefox!

## Option 2: Use SSH Tunnel (More Secure)

Instead of opening port 1080 publicly, use SSH tunnel:

### On Your Mac:

```bash
# Install gcloud CLI (if you want to use this method)
# Or use regular SSH if you set up SSH keys

# Create SSH tunnel
ssh -i ~/.ssh/gcp_key -D 1080 -N user@YOUR_EXTERNAL_IP

# Then configure Firefox to use 127.0.0.1:1080
```

## Cost

- **e2-micro**: Free tier (750 hours/month) or ~$6-8/month
- **Data**: First 1GB free, then ~$0.12/GB
- **Total**: Usually free or under $10/month
