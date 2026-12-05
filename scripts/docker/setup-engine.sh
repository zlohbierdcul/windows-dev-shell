#!/usr/bin/env bash
# Runs INSIDE the dedicated Docker WSL distro as root. Called by scripts/docker.ps1.
#
#   setup-engine.sh configure
#       Writes /etc/wsl.conf. The distro must be restarted afterwards (wsl --terminate).
#   setup-engine.sh install <windows-cert-dir>
#       Installs Docker Engine from download.docker.com, creates a TLS CA plus
#       server/client certificates, copies the client certificates to
#       <windows-cert-dir> and makes dockerd listen on 127.0.0.1:2376 (mutual TLS).
#
# Safe to run again: existing certificates are reused, packages are upgraded.
set -euo pipefail

CERT_DIR=/etc/docker/certs
TCP_ADDR=127.0.0.1:2376

log() { printf '    [wsl] %s\n' "$*"; }

require_root() {
  if [[ $EUID -ne 0 ]]; then
    echo "setup-engine.sh must run as root (wsl -d <distro> -u root ...)" >&2
    exit 1
  fi
}

configure() {
  cat > /etc/wsl.conf <<'EOF'
# Managed by windows-dev-shell (scripts/docker/setup-engine.sh)
[boot]
systemd = true

[automount]
# Windows drives appear as /c, /d, ... - the same paths MSYS2 uses. A bind mount
# like "$(pwd):/app" from the MSYS2 shell therefore resolves to the same folder here.
root = /

[interop]
appendWindowsPath = false

[user]
default = root
EOF
  log "wrote /etc/wsl.conf"
}

wait_for_systemd() {
  local state=""
  for _ in $(seq 1 60); do
    state=$(systemctl is-system-running 2>/dev/null || true)
    case "$state" in
      running | degraded) return 0 ;;
    esac
    sleep 1
  done
  echo "systemd is not up (state: ${state:-unknown}). Is [boot] systemd=true in /etc/wsl.conf active?" >&2
  return 1
}

install_docker() {
  export DEBIAN_FRONTEND=noninteractive
  # shellcheck disable=SC1091
  . /etc/os-release
  local codename=${UBUNTU_CODENAME:-$VERSION_CODENAME}

  log "installing Docker Engine for $ID $codename"
  apt-get update -q
  apt-get install -y -q ca-certificates curl openssl
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL "https://download.docker.com/linux/$ID/gpg" -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$ID $codename stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -q
  apt-get install -y -q docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
}

make_certs() {
  local client_dir
  client_dir=$(wslpath -u "$1")

  mkdir -p "$CERT_DIR"
  chmod 0700 "$CERT_DIR"
  cd "$CERT_DIR"

  if [[ -f ca.pem && -f server-cert.pem && -f cert.pem ]]; then
    log "TLS certificates already exist, reusing them"
  else
    log "creating TLS CA, server and client certificates (valid 10 years)"
    openssl genrsa -out ca-key.pem 4096
    openssl req -new -x509 -days 3650 -sha256 -key ca-key.pem -out ca.pem \
      -subj "/CN=windows-dev-shell docker CA"

    openssl genrsa -out server-key.pem 4096
    openssl req -new -sha256 -key server-key.pem -out server.csr -subj "/CN=localhost"
    printf 'subjectAltName = DNS:localhost,IP:127.0.0.1\nextendedKeyUsage = serverAuth\n' > extfile.cnf
    openssl x509 -req -days 3650 -sha256 -in server.csr -CA ca.pem -CAkey ca-key.pem \
      -CAcreateserial -out server-cert.pem -extfile extfile.cnf

    openssl genrsa -out key.pem 4096
    openssl req -new -key key.pem -out client.csr -subj "/CN=client"
    printf 'extendedKeyUsage = clientAuth\n' > extfile-client.cnf
    openssl x509 -req -days 3650 -sha256 -in client.csr -CA ca.pem -CAkey ca-key.pem \
      -CAcreateserial -out cert.pem -extfile extfile-client.cnf

    rm -f server.csr client.csr extfile.cnf extfile-client.cnf
    chmod 0400 ca-key.pem server-key.pem key.pem
    chmod 0444 ca.pem server-cert.pem cert.pem
  fi

  mkdir -p "$client_dir"
  cp -f ca.pem cert.pem key.pem "$client_dir/"
  log "client certificates copied to $client_dir"
}

configure_daemon() {
  mkdir -p /etc/docker /etc/systemd/system/docker.service.d

  cat > /etc/docker/daemon.json <<EOF
{
  "tlsverify": true,
  "tlscacert": "$CERT_DIR/ca.pem",
  "tlscert": "$CERT_DIR/server-cert.pem",
  "tlskey": "$CERT_DIR/server-key.pem",
  "log-driver": "local"
}
EOF

  # The listen addresses go into the unit, not into daemon.json: dockerd refuses to
  # start when "hosts" is set in daemon.json and -H is passed by systemd as well.
  cat > /etc/systemd/system/docker.service.d/windows-dev-shell.conf <<EOF
# Managed by windows-dev-shell. Unix socket for use inside WSL, localhost TCP with
# mutual TLS for the native docker.exe on Windows.
[Service]
ExecStart=
ExecStart=/usr/bin/dockerd -H fd:// -H tcp://$TCP_ADDR --containerd=/run/containerd/containerd.sock
EOF

  systemctl daemon-reload
  systemctl enable containerd.service docker.service
  systemctl restart docker.service
  log "dockerd listens on unix:///var/run/docker.sock and tcp://$TCP_ADDR (TLS)"
}

verify() {
  for _ in $(seq 1 30); do
    if docker info > /dev/null 2>&1; then
      log "engine OK: $(docker version --format '{{.Server.Version}}')"
      return 0
    fi
    sleep 1
  done
  echo "dockerd is not responding. Check: journalctl -u docker -n 50" >&2
  return 1
}

main() {
  require_root
  case "${1:-}" in
    configure)
      configure
      ;;
    install)
      if [[ $# -lt 2 ]]; then
        echo "usage: $0 install <windows-cert-dir>" >&2
        exit 2
      fi
      wait_for_systemd
      install_docker
      make_certs "$2"
      configure_daemon
      verify
      ;;
    *)
      echo "usage: $0 configure | install <windows-cert-dir>" >&2
      exit 2
      ;;
  esac
}

main "$@"
