# Setting Up a Brazilian Proxy Server on Google Cloud Platform

## Step 1: Create a GCP Account and Project

1. Go to https://cloud.google.com/
2. Sign up for free trial (get $300 credit)
3. Create a new project (or use existing)

## Step 2: Create a VM Instance in São Paulo

### Using Google Cloud Console:

1. Go to **Compute Engine** > **VM instances**
2. Click **Create Instance**
3. Configure:
   - **Name**: `brazil-proxy` (or any name)
   - **Region**: `southamerica-east1` (São Paulo)
   - **Zone**: `southamerica-east1-a` (or any zone)
   - **Machine type**: `e2-micro` (free tier eligible, sufficient for proxy)
   - **Boot disk**: Ubuntu 22.04 LTS (or latest)
   - **Firewall**: Check "Allow HTTP traffic" and "Allow HTTPS traffic"
4. Click **Create**

### Using gcloud CLI:

```bash
# Install gcloud CLI first: https://cloud.google.com/sdk/docs/install

# Set your project
gcloud config set project YOUR_PROJECT_ID

# Create VM in São Paulo
gcloud compute instances create brazil-proxy \
    --zone=southamerica-east1-a \
    --machine-type=e2-micro \
    --image-family=ubuntu-2204-lts \
    --image-project=ubuntu-os-cloud \
    --tags=proxy-server \
    --metadata=startup-script='#!/bin/bash
apt-get update
apt-get install -y dante-server
'
```

## Step 3: Set Up Firewall Rules

Allow proxy port (1080 for SOCKS5, 3128 for HTTP):

```bash
# Allow SOCKS5 port
gcloud compute firewall-rules create allow-socks5 \
    --allow tcp:1080 \
    --source-ranges 0.0.0.0/0 \
    --target-tags proxy-server \
    --description "Allow SOCKS5 proxy"

# Or for HTTP proxy
gcloud compute firewall-rules create allow-http-proxy \
    --allow tcp:3128 \
    --source-ranges 0.0.0.0/0 \
    --target-tags proxy-server \
    --description "Allow HTTP proxy"
```

## Step 4: SSH into the VM

```bash
# Get external IP
gcloud compute instances describe brazil-proxy \
    --zone=southamerica-east1-a \
    --format='get(networkInterfaces[0].accessConfigs[0].natIP)'

# SSH into it
gcloud compute ssh brazil-proxy --zone=southamerica-east1-a
```

## Step 5: Install and Configure SOCKS5 Proxy (Dante)

```bash
# Update system
sudo apt-get update

# Install Dante SOCKS5 server
sudo apt-get install -y dante-server

# Create configuration
sudo nano /etc/danted.conf
```

**Configuration file content** (`/etc/danted.conf`):
```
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
```

```bash
# Start and enable Dante
sudo systemctl enable danted
sudo systemctl start danted
sudo systemctl status danted

# Check if it's running
sudo netstat -tlnp | grep 1080
```

## Step 6: Alternative - HTTP Proxy (Squid)

If you prefer HTTP proxy instead:

```bash
# Install Squid
sudo apt-get install -y squid

# Edit configuration
sudo nano /etc/squid/squid.conf
```

Add these lines to `/etc/squid/squid.conf`:
```
http_port 3128
http_access allow all
forwarded_for off
via off
```

```bash
# Start Squid
sudo systemctl enable squid
sudo systemctl start squid
sudo systemctl status squid
```

## Step 7: Get Your Server's External IP

```bash
# Get external IP
curl ifconfig.me
# Or
gcloud compute instances describe brazil-proxy \
    --zone=southamerica-east1-a \
    --format='get(networkInterfaces[0].accessConfigs[0].natIP)'
```

## Step 8: Configure Firefox

Run the configuration script:
```bash
./configure-firefox-proxy.sh
```

Enter:
- Proxy type: `socks5` (or `http` if using Squid)
- Proxy host: `YOUR_GCP_EXTERNAL_IP`
- Proxy port: `1080` (for SOCKS5) or `3128` (for HTTP)

## Cost Estimate

- **e2-micro**: Free tier eligible (750 hours/month free)
- **After free tier**: ~$6-8/month
- **Data transfer**: First 1GB/month free, then ~$0.12/GB

## Security Note

The configuration above allows connections from anywhere. For better security:
1. Restrict firewall to your IP only
2. Add authentication to the proxy
3. Use SSH tunnel instead (more secure)

## SSH Tunnel Alternative (More Secure)

Instead of exposing the proxy port, use SSH tunnel:

```bash
# On your Mac, create SSH tunnel
gcloud compute ssh brazil-proxy --zone=southamerica-east1-a \
    --ssh-flag="-D 1080" --ssh-flag="-N"

# Then configure Firefox to use 127.0.0.1:1080
```

This is more secure as the proxy port isn't exposed publicly.
