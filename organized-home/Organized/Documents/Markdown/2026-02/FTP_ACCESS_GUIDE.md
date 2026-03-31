# FTP-Like Disk Access Guide

Access server disk as if it were a public FTP server. Browse, download, upload, and view files easily.

## Quick Start

```bash
# Browse server filesystem like FTP
./smart_network_tool.py ftp 192.168.1.100:8888
```

## Features

- **FTP-like interface**: Familiar commands (ls, cd, get, put)
- **Browse directories**: Navigate the entire filesystem
- **Download files**: Get any file from the server
- **Upload files**: Put files on the server
- **View files**: Cat files directly
- **File stats**: Get detailed file information

## Usage

### Basic FTP Browser

```bash
./smart_network_tool.py ftp 192.168.1.100:8888
```

**Interactive FTP Session:**
```
ftp://192.168.1.100:8888/> ls
Directory: /home/user

Type   Perms      Size            Modified            Name
--------------------------------------------------------------------------------
d      755        <DIR>           2024-01-01 12:00:00 Documents/
-      644        1024 bytes      2024-01-01 11:00:00 file.txt
-      755        2048 bytes      2024-01-01 10:00:00 script.sh

ftp://192.168.1.100:8888/> cd Documents
Changed to: /home/user/Documents

ftp://192.168.1.100:8888/Documents> get secret.txt
[*] Downloading secret.txt...
[+] Downloaded 512 bytes to secret.txt

ftp://192.168.1.100:8888/Documents> put local_file.txt remote_file.txt
[*] Uploading local_file.txt...
[+] Uploaded 1024 bytes to remote_file.txt

ftp://192.168.1.100:8888/Documents> cat config.conf
[file contents displayed]

ftp://192.168.1.100:8888/Documents> exit
```

## Commands

### Directory Navigation

```bash
# List current directory
ls

# List specific directory
ls /home/user

# Change directory
cd /home/user/Documents

# Print working directory
pwd
```

### File Operations

```bash
# Download file
get /path/to/remote/file.txt

# Upload file
put local_file.txt /path/to/remote/file.txt

# View file contents
cat /path/to/file.txt

# Get file information
stat /path/to/file.txt
```

### Help

```bash
help    # Show all commands
exit    # Exit FTP browser
quit    # Exit FTP browser
```

## Complete Workflow

### Step 1: Connect to Server

```bash
# Start mesh on server
./smart_network_tool.py mesh start --port 8888

# Connect from your machine
./smart_network_tool.py mesh connect 192.168.1.100
```

### Step 2: Browse Like FTP

```bash
./smart_network_tool.py ftp 192.168.1.100:8888
```

### Step 3: Navigate and Access Files

```bash
ftp://192.168.1.100:8888/> ls
ftp://192.168.1.100:8888/> cd /home
ftp://192.168.1.100:8888/home> ls
ftp://192.168.1.100:8888/home> get important.txt
ftp://192.168.1.100:8888/home> put backup.tar.gz /tmp/backup.tar.gz
ftp://192.168.1.100:8888/home> cat /etc/passwd
```

## Example Session

```
ftp://192.168.1.100:8888/> ls
Directory: /

Type   Perms      Size            Modified            Name
--------------------------------------------------------------------------------
d      755        <DIR>           2024-01-01 00:00:00 bin/
d      755        <DIR>           2024-01-01 00:00:00 etc/
d      755        <DIR>           2024-01-01 00:00:00 home/
d      755        <DIR>           2024-01-01 00:00:00 tmp/
d      755        <DIR>           2024-01-01 00:00:00 var/

ftp://192.168.1.100:8888/> cd /home/user
Changed to: /home/user

ftp://192.168.1.100:8888/home/user> ls
Directory: /home/user

Type   Perms      Size            Modified            Name
--------------------------------------------------------------------------------
-      644        2048 bytes      2024-01-01 12:00:00 .bashrc
-      644        4096 bytes      2024-01-01 11:00:00 document.pdf
d      755        <DIR>           2024-01-01 10:00:00 Documents/

ftp://192.168.1.100:8888/home/user> get document.pdf
[*] Downloading document.pdf...
[+] Downloaded 4096 bytes to document.pdf

ftp://192.168.1.100:8888/home/user> cd Documents
Changed to: /home/user/Documents

ftp://192.168.1.100:8888/home/user/Documents> cat secret.txt
This is the secret file content
Line 2 of the file
...

ftp://192.168.1.100:8888/home/user/Documents> stat secret.txt

Path: /home/user/Documents/secret.txt
Type: File
Size: 512 bytes
Permissions: 644
Modified: 2024-01-01 12:00:00

ftp://192.168.1.100:8888/home/user/Documents> put local_script.sh /tmp/script.sh
[*] Uploading local_script.sh...
[+] Uploaded 2048 bytes to /tmp/script.sh

ftp://192.168.1.100:8888/home/user/Documents> exit
[+] FTP browser closed
```

## Use Cases

### Use Case 1: Quick File Access

```bash
# Browse and download files quickly
./smart_network_tool.py ftp 192.168.1.100:8888
ftp://192.168.1.100:8888/> cd /var/log
ftp://192.168.1.100:8888/var/log> get app.log
```

### Use Case 2: File Transfer

```bash
# Upload configuration files
./smart_network_tool.py ftp 192.168.1.100:8888
ftp://192.168.1.100:8888/> put config.conf /etc/app/config.conf
```

### Use Case 3: File Exploration

```bash
# Explore entire filesystem
./smart_network_tool.py ftp 192.168.1.100:8888
ftp://192.168.1.100:8888/> cd /
ftp://192.168.1.100:8888/> ls
ftp://192.168.1.100:8888/> cd /etc
ftp://192.168.1.100:8888/etc> ls
```

### Use Case 4: Quick File Viewing

```bash
# View files without downloading
./smart_network_tool.py ftp 192.168.1.100:8888
ftp://192.168.1.100:8888/> cat /etc/passwd
ftp://192.168.1.100:8888/> cat /var/log/syslog
```

## Command Reference

| Command | Description | Example |
|---------|-------------|---------|
| `ls [path]` | List directory | `ls` or `ls /home` |
| `cd <path>` | Change directory | `cd /tmp` |
| `pwd` | Print working directory | `pwd` |
| `get <file>` | Download file | `get /etc/passwd` |
| `put <local> <remote>` | Upload file | `put file.txt /tmp/file.txt` |
| `cat <file>` | View file contents | `cat /etc/hosts` |
| `stat <path>` | Get file info | `stat /etc/passwd` |
| `help` | Show commands | `help` |
| `exit` | Exit browser | `exit` |

## File Information Display

The `ls` command shows:
- **Type**: `d` for directory, `-` for file
- **Permissions**: Unix file permissions (e.g., 755, 644)
- **Size**: File size in bytes (or `<DIR>` for directories)
- **Modified**: Last modification timestamp
- **Name**: File or directory name

## Tips

1. **Use tab completion**: Some shells support tab completion for paths
2. **Relative paths**: Use `.` for current directory, `..` for parent
3. **Absolute paths**: Always start with `/` for absolute paths
4. **Large files**: Download large files directly, don't use `cat`
5. **Permissions**: Check file permissions with `stat` before operations

## Advanced Usage

### Browse Specific Directory

```bash
# Start in specific directory
./smart_network_tool.py ftp 192.168.1.100:8888 /home/user
```

### Download Multiple Files

```bash
ftp://192.168.1.100:8888/> get file1.txt
ftp://192.168.1.100:8888/> get file2.txt
ftp://192.168.1.100:8888/> get file3.txt
```

### Upload to Multiple Locations

```bash
ftp://192.168.1.100:8888/> put script.sh /tmp/script.sh
ftp://192.168.1.100:8888/> put script.sh /home/user/script.sh
ftp://192.168.1.100:8888/> put script.sh /opt/scripts/script.sh
```

## Comparison with Real FTP

**Similarities:**
- Same command structure (ls, cd, get, put)
- Directory navigation
- File transfer
- Interactive session

**Advantages:**
- No FTP server needed
- Works over mesh network
- Integrated with other tools
- No authentication required (uses mesh connection)

## Security Considerations

**WARNING**: This provides full filesystem access. Only use on:
- Systems you own
- Systems you have explicit permission to access
- Authorized security testing
- Your own test environments

**Recommendations:**
- Use on trusted networks
- Be aware of file permissions
- Don't access sensitive files without authorization
- Follow responsible disclosure practices

## Troubleshooting

### "Permission denied"

- File may be protected
- Check permissions with `stat` command
- May need root access via session leverage

### "File not found"

- Verify path is correct
- Use `pwd` to check current directory
- Use `ls` to see available files

### "Upload failed"

- Check disk space on server
- Verify write permissions
- Check if directory exists

## Integration with Other Features

### Combine with Session Leveraging

```bash
# 1. Leverage root session
./smart_network_tool.py auto-leverage 192.168.1.100:8888

# 2. Then use FTP to browse with root access
./smart_network_tool.py ftp 192.168.1.100:8888
```

### Combine with File Transfer

```bash
# Use FTP for easy file operations
./smart_network_tool.py ftp 192.168.1.100:8888
ftp://192.168.1.100:8888/> get /etc/shadow
ftp://192.168.1.100:8888/> put exploit.sh /tmp/exploit.sh
```

