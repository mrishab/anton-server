# Anton Server

Anton Server is an infrastructure-as-code repository for provisioning and managing a Linux-based server using **Ansible** and **Vagrant**. It sets up a secure, monitored, and Docker-ready environment with support for RAID storage, user management, and Nvidia drivers.

## Features

- **Automated Provisioning:** fully declarative setup using Ansible playbooks.
- **Local Development Environment:** pre-configured Vagrant setup using QEMU (`arm64`) to test playbooks locally before production deployment.
- **Security Hardened:**
  - **SSH:** Disables root login and password authentication; enforces public key authentication.
  - **Firewall (UFW):** Default deny incoming; explicitly allows SSH (22) and Node Exporter (9100).
  - **Intrusion Prevention:** Fail2Ban configured to protect SSH.
- **Monitoring:** Node Exporter installed and configured as a systemd service.
- **Container Ready:** Automatically installs Docker and Docker Compose plugin.
- **Storage Management:** Support for RAID 5 arrays (`mdadm`) and custom fstab mounts for external HDDs.
- **Wake-on-LAN:** opt-in per target — set `wake_on_lan` in `vars/targets/<host>.yml`; deploys a systemd oneshot that keeps magic-packet wake (`ethtool wol g`) enabled across reboots.
- **System Configuration:** Sets up required users (e.g., `<your-username>`) with appropriate groups (`sudo`, `docker`), SSH keys, and system-level sysctl limits.

## Prerequisites

- [Ansible](https://docs.ansible.com/ansible/latest/installation_guide/intro_installation.html)
- [Make](https://www.gnu.org/software/make/)
- [Vagrant](https://developer.hashicorp.com/vagrant) (for local testing)
- Vagrant QEMU Plugin (`vagrant plugin install vagrant-qemu`)

## Usage

The project utilizes `Make` to simplify Ansible and Vagrant commands.

### Production Deployment

To deploy to all servers defined in the inventory:

```bash
# Run a dry-run to see what changes will be applied
make dry-run

# Execute the deployment (prompts for sudo password)
make deploy
```

You can target specific hosts using the `LIMIT` variable:

```bash
make deploy LIMIT=anton
```

### Local Development (anton-dev)

A Vagrant environment is provided to test the Ansible playbooks safely.

```bash
# Start the local Vagrant VM
make dev-up

# SSH into the Vagrant VM
make dev-ssh

# Check the status of the VM
make dev-status

# Run the Ansible playbook against the local dev VM
make dev-deploy

# Run a dry-run against the local dev VM
make dev-dry-run

# Destroy the local VM
make dev-destroy
```

### Additional Commands

- `make ping`: Pings all servers in the inventory.
- `make dev-ping`: Pings the local dev server.
- `make check-nvidia`: Runs `nvidia-smi` across the inventory.

## Configuration

Personal values (username, SSH key, admin email, sudo passwords) are **not stored in tracked files**. Tracked `*.example.yml` templates hold the defaults with `<your-...>` placeholders, and `make config` substitutes real values by copying each template to its local, git-ignored location:

```bash
make config
```

Existing local files are never overwritten, so re-running after an update only creates what is missing. The playbook runs assert pre-tasks that fail fast if a required value is missing or still a placeholder, instead of failing late on a `user`/`authorized_key` task or silently misconfiguring `unattended-upgrades`.

### Configuration Setup Checklist

Before the first `make dev-deploy` / `make deploy`, fill in the local files created by `make config`:

- [ ] `ansible/vars/users_config.yml` — set `primary_user` (your username), paste your SSH public key into `primary_user_public_key`, and add any extra accounts to `users`. The first `users` entry is created from `primary_user`, so the two always match.
- [ ] `ansible/vars/security_config.yml` — set `security_admin_email` (recipient for `unattended-upgrades` and rkhunter alerts); adjust SSH, UFW, and Fail2ban defaults if needed.
- [ ] `ansible/host_vars/anton-dev.yml` — per-host secrets such as `ansible_become_pass` (defaults to the Vagrant password, `vagrant`). Production hosts get their own `host_vars/<hostname>.yml`, or use `make deploy`, which prompts with `--ask-become-pass`.
- [ ] `ansible/inventories/<target>.ini` — hosts and connection settings only (no passwords are kept in tracked inventories).

Other tracked defaults (no personal data) live in `ansible/vars/`:
- `packages.yml`: add or remove system-level apt packages.
- `system_config.yml`: sysctl parameters and Docker log limits.
- `storage_config.yml`: RAID arrays and fstab mounts.
- `monitoring_config.yml`: Node Exporter settings.
- `targets/<target>.yml`: per-target architecture overrides.

### Placeholder Convention

All placeholders use the `<your-...>` style (e.g. `<your-username>`, `<your-ssh-public-key>`, `<your-admin-email>`) so unfilled values are easy to find:

```bash
grep -rn "<your-" ansible/
```

### Scrubbing Previously Committed PII

This refactor removes personal data from the current code, but anything committed earlier remains in git history. If the repository is public or shared and you want the history scrubbed as well, rewrite it with [`git filter-repo`](https://github.com/newren/git-filter-repo) or [BFG Repo-Cleaner](https://rtyley.github.io/bfg-repo-cleaner/) and force-push. Note that this rewrites commit SHAs and requires coordination with all collaborators.
