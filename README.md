# Setup

## Prep System
Install Podman
```bash
sudo dnf install -y podman
```

Verify Host Subscription
```bash
sudo subscription-manager identity
sudo subscription-manager repos --list
```

Check Mount conf: should contain `/usr/share/rhel/secrets:/run/secrets`
```bash
cat /usr/share/containers/mounts.conf
```

Sync using the version specified in reposync.conf or specify the version at cli
```bash
sudo ./run.sh
sudo ./run.sh 10
```