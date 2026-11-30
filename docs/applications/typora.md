# Typora (optional)

Typora is a native Markdown editor for individual files and folders. It requires a paid licence and is installed manually only on machines where needed. It is not part of the standard build or sync manifest.

Official download and Linux installation instructions: [Typora for Linux](https://typora.io/#linux).

## Install via APT

```bash
# Add Typora's key
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://downloads.typora.io/typora.gpg | sudo tee /etc/apt/keyrings/typora.gpg > /dev/null

# Add Typora's repository securely
echo "deb [signed-by=/etc/apt/keyrings/typora.gpg] https://downloads.typora.io/linux ./" | sudo tee /etc/apt/sources.list.d/typora.list

sudo apt update
sudo apt install typora
```

Activate using your existing licence if applicable. Subsequent updates are handled through normal APT updates.

Manual installation reported successful on 30 November 2026.
