# Brute - Credential Discovery Tool

A discovery-only credential hunter for Debian/Ubuntu VMs you own or control. 

`cred-finder.sh` is designed to search a wide range of priority files and system paths for hardcoded passwords, configuration keys, GRUB credentials, and other potential secrets.

> [!WARNING]
> This tool is strictly for discovery and security auditing on systems you have explicit permission to access. It does NOT attempt to authenticate, escalate privileges, or use any discovered credentials.

## Features

- **Priority Path Sweep**: Targets specific configuration directories and history files (e.g., `/boot/grub/grub.cfg`, `/etc/default/grub`, cron schedules, shell history files like `.bash_history` and `.bashrc`).
- **Broad File Sweep**: Scans shell scripts, configuration files, environment files, backups, and text files.
- **Smart Pruning**: Ignores virtual filesystems (`/proc`, `/sys`, `/dev`, `/run`), external mounts (`/mnt`, `/media`), and container volumes (`/var/lib/docker`) to avoid hangs.
- **Permission Logging**: Identifies restricted files skipped during the scan so they can be re-run with appropriate privileges (e.g., `sudo`).

## Usage

Clone this repository to your target Debian-based machine:

```bash
chmod +x cred-finder.sh
./cred-finder.sh
```

To run a full filesystem scan including priority areas requiring root permissions:

```bash
sudo ./cred-finder.sh
```

## Disclaimer

This project is for educational and authorized security auditing purposes only. The author is not responsible for any misuse or damage caused by this utility.
