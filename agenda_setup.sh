#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════════════════════
#  agenda_setup.sh
#  One-shot script that:
#    1. Detects the OS (Debian/Ubuntu, RHEL/Fedora, Alpine, macOS)
#    2. Installs Go (if missing / too old)
#    3. Installs Docker Engine + Docker Compose plugin (if missing)
#    4. Builds the Go binary locally (optional smoke-check)
#    5. Builds the Docker image via docker-compose
#    6. Starts all services on port 8077
# ══════════════════════════════════════════════════════════════════════════════
set -euo pipefail

# ── Colour helpers ─────────────────────────────────────────────────────────
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; BOLD='\033[1m'; RESET='\033[0m'

info()    { echo -e "${CYAN}[INFO]${RESET}  $*"; }
ok()      { echo -e "${GREEN}[ OK ]${RESET}  $*"; }
warn()    { echo -e "${YELLOW}[WARN]${RESET}  $*"; }
error()   { echo -e "${RED}[ERR ]${RESET}  $*" >&2; exit 1; }
banner()  { echo -e "\n${BOLD}${CYAN}══════════════════════════════════════${RESET}"; \
            echo -e "${BOLD}${CYAN}  $*${RESET}"; \
            echo -e "${BOLD}${CYAN}══════════════════════════════════════${RESET}\n"; }

# ── Minimum versions ───────────────────────────────────────────────────────
MIN_GO_MAJOR=1
MIN_GO_MINOR=22

MIN_NODE_MAJOR=18
MIN_NPM_MAJOR=9
NODE_INSTALL_VERSION="20.18.1"  # Latest LTS version (as of 2024)
NODE_MAJOR_VERSION="20"

GO_INSTALL_VERSION="1.22.4"   # downloaded if system Go is absent/old
DOCKER_MIN="20.10"
APP_PORT=8077

# ── Script directory (locate project root) ─────────────────────────────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="${SCRIPT_DIR}"

# ─────────────────────────────────────────────────────────────────────────────
#  Helper: compare semver  (returns 0 if $1 >= $2)
# ─────────────────────────────────────────────────────────────────────────────
version_gte() {
  [ "$(printf '%s\n' "$1" "$2" | sort -V | head -n1)" = "$2" ]
}

# ─────────────────────────────────────────────────────────────────────────────
#  1. Detect OS
# ─────────────────────────────────────────────────────────────────────────────
detect_os() {
  if [[ "$OSTYPE" == "darwin"* ]]; then
    OS="macos"
  elif [[ -f /etc/alpine-release ]]; then
    OS="alpine"
  elif [[ -f /etc/debian_version ]]; then
    OS="debian"   # Ubuntu, Debian, Raspbian, etc.
  elif [[ -f /etc/redhat-release ]] || [[ -f /etc/fedora-release ]]; then
    OS="rhel"     # RHEL, CentOS, Fedora, Rocky, Alma
  else
    OS="unknown"
  fi
  info "Detected OS: ${OS}"
}

# ─────────────────────────────────────────────────────────────────────────────
#  2. Ensure Go >= MIN_GO_MAJOR.MIN_GO_MINOR
# ─────────────────────────────────────────────────────────────────────────────
install_go() {
  banner "Checking Go"

  local arch
  case "$(uname -m)" in
    x86_64)  arch="amd64" ;;
    aarch64|arm64) arch="arm64" ;;
    armv7l)  arch="armv6l" ;;
    *)       error "Unsupported architecture: $(uname -m)" ;;
  esac

  local os_name="linux"
  [[ "$OS" == "macos" ]] && os_name="darwin"

  if command -v go &>/dev/null; then
    local current
    current="$(go version | awk '{print $3}' | sed 's/go//')"
    local major minor
    major=$(echo "$current" | cut -d. -f1)
    minor=$(echo "$current" | cut -d. -f2)
    if (( major > MIN_GO_MAJOR )) || { (( major == MIN_GO_MAJOR )) && (( minor >= MIN_GO_MINOR )); }; then
      ok "Go ${current} already installed — meets requirement (>= ${MIN_GO_MAJOR}.${MIN_GO_MINOR})"
      return
    fi
    warn "Go ${current} is too old. Installing ${GO_INSTALL_VERSION}…"
  else
    info "Go not found. Installing ${GO_INSTALL_VERSION}…"
  fi

  local tarball="go${GO_INSTALL_VERSION}.${os_name}-${arch}.tar.gz"
  local url="https://go.dev/dl/${tarball}"
  local tmp
  tmp="$(mktemp -d)"

  info "Downloading ${url}"
  curl -fsSL "${url}" -o "${tmp}/${tarball}"

  info "Extracting to /usr/local/go"
  if [[ "$OS" == "macos" ]]; then
    sudo tar -C /usr/local -xzf "${tmp}/${tarball}"
  else
    sudo rm -rf /usr/local/go
    sudo tar -C /usr/local -xzf "${tmp}/${tarball}"
  fi
  rm -rf "${tmp}"

  # Add to PATH for this session
  export PATH="/usr/local/go/bin:${PATH}"

  # Persist to common shell profiles
  for profile in ~/.bashrc ~/.bash_profile ~/.zshrc ~/.profile; do
    if [[ -f "$profile" ]] && ! grep -q '/usr/local/go/bin' "$profile"; then
      echo 'export PATH="/usr/local/go/bin:$PATH"' >> "$profile"
    fi
  done

  ok "Go $(go version) installed"
}

# ─────────────────────────────────────────────────────────────────────────────
#  3. Ensure Docker Engine
# ─────────────────────────────────────────────────────────────────────────────
install_docker() {
  banner "Checking Docker"

  if command -v docker &>/dev/null; then
    local ver
    ver="$(docker version --format '{{.Server.Version}}' 2>/dev/null || echo "0.0.0")"
    ok "Docker ${ver} already installed"
  else
    info "Docker not found — installing…"
    case "$OS" in
      debian)
        sudo apt-get update -qq
        sudo apt-get install -y -qq \
          ca-certificates curl gnupg lsb-release
        sudo install -m 0755 -d /etc/apt/keyrings
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
          | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
        sudo chmod a+r /etc/apt/keyrings/docker.gpg
        echo \
          "deb [arch=$(dpkg --print-architecture) \
          signed-by=/etc/apt/keyrings/docker.gpg] \
          https://download.docker.com/linux/ubuntu \
          $(lsb_release -cs) stable" \
          | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
        sudo apt-get update -qq
        sudo apt-get install -y -qq \
          docker-ce docker-ce-cli containerd.io \
          docker-buildx-plugin docker-compose-plugin
        ;;
      rhel)
        sudo dnf -y install dnf-plugins-core
        sudo dnf config-manager --add-repo \
          https://download.docker.com/linux/centos/docker-ce.repo
        sudo dnf -y install \
          docker-ce docker-ce-cli containerd.io \
          docker-buildx-plugin docker-compose-plugin
        sudo systemctl enable --now docker
        ;;
      alpine)
        sudo apk add --no-cache docker docker-compose
        sudo rc-update add docker boot
        sudo service docker start
        ;;
      macos)
        if command -v brew &>/dev/null; then
          brew install --cask docker
          warn "Docker Desktop installed. Please start it manually, then re-run this script."
          exit 0
        else
          error "Please install Docker Desktop from https://www.docker.com/products/docker-desktop"
        fi
        ;;
      *)
        info "Trying convenience script…"
        curl -fsSL https://get.docker.com | sudo sh
        ;;
    esac
    ok "Docker installed"
  fi

  # Start / enable Docker daemon if needed
  if [[ "$OS" != "macos" ]]; then
    if ! sudo systemctl is-active --quiet docker 2>/dev/null; then
      sudo systemctl enable --now docker 2>/dev/null || true
    fi
  fi

  # Allow current user to run docker without sudo
  if ! groups "$USER" | grep -q docker; then
    sudo usermod -aG docker "$USER" 2>/dev/null || true
    warn "Added ${USER} to docker group. You may need to log out and back in, or run:"
    warn "  newgrp docker"
  fi
}
# ─────────────────────────────────────────────────────────────────────────────
#  2.5 Ensure Node.js and npm (for frontend builds)
# ─────────────────────────────────────────────────────────────────────────────

install_node_npm() {
  banner "Checking Node.js and npm"

  local arch
  case "$(uname -m)" in
    x86_64)  arch="x64" ;;
    aarch64|arm64) arch="arm64" ;;
    armv7l)  arch="armv7l" ;;
    *)       error "Unsupported architecture: $(uname -m)" ;;
  esac

  local os_name="linux"
  [[ "$OS" == "macos" ]] && os_name="darwin"

  # Check for Node.js
  local node_installed=false
  local current_node=""
  
  if command -v node &>/dev/null; then
    current_node="$(node --version | sed 's/v//')"
    local major=$(echo "$current_node" | cut -d. -f1)
    if (( major >= MIN_NODE_MAJOR )); then
      ok "Node.js ${current_node} already installed — meets requirement (>= ${MIN_NODE_MAJOR}.0.0)"
      node_installed=true
    else
      warn "Node.js ${current_node} is too old (need >= ${MIN_NODE_MAJOR})"
    fi
  else
    info "Node.js not found"
  fi

  # Check for npm
  local npm_installed=false
  if command -v npm &>/dev/null; then
    local current_npm="$(npm --version)"
    local major=$(echo "$current_npm" | cut -d. -f1)
    if (( major >= MIN_NPM_MAJOR )); then
      ok "npm ${current_npm} already installed — meets requirement (>= ${MIN_NPM_MAJOR}.0.0)"
      npm_installed=true
    else
      warn "npm ${current_npm} is too old (need >= ${MIN_NPM_MAJOR})"
    fi
  else
    info "npm not found"
  fi

  # Install if needed
  if [[ "$node_installed" == "false" ]] || [[ "$npm_installed" == "false" ]]; then
    info "Installing Node.js ${NODE_INSTALL_VERSION} and npm..."
    
    case "$OS" in
      debian|ubuntu)
        # Use NodeSource repository for newer versions
        curl -fsSL "https://deb.nodesource.com/setup_${NODE_MAJOR_VERSION}.x" | sudo -E bash -
        sudo apt-get install -y nodejs
        ;;
      rhel|fedora|centos)
        curl -fsSL "https://rpm.nodesource.com/setup_${NODE_MAJOR_VERSION}.x" | sudo bash -
        sudo dnf install -y nodejs
        ;;
      alpine)
        # Alpine has older versions, use binary instead
        install_node_binary
        return
        ;;
      macos)
        if command -v brew &>/dev/null; then
          brew install node@${NODE_MAJOR_VERSION}
          brew link --overwrite node@${NODE_MAJOR_VERSION}
        else
          install_node_binary
        fi
        ;;
      *)
        install_node_binary
        ;;
    esac

    # Update PATH for this session
    export PATH="/usr/local/bin:/usr/bin:${PATH}"
    
    ok "Node.js $(node --version) and npm $(npm --version) installed"
  fi

  # Generate package-lock.json if missing
  ensure_frontend_lockfile
}

# ─────────────────────────────────────────────────────────────────────────────
#  Fallback: Install Node.js from official binary (works on all Linux distros)
# ─────────────────────────────────────────────────────────────────────────────
install_node_binary() {
  info "Installing Node.js ${NODE_INSTALL_VERSION} from official binary..."

  local arch
  case "$(uname -m)" in
    x86_64)  arch="x64" ;;
    aarch64|arm64) arch="arm64" ;;
    armv7l)  arch="armv7l" ;;
    *)       error "Unsupported architecture: $(uname -m)" ;;
  esac

  local os_name="linux"
  [[ "$OS" == "macos" ]] && os_name="darwin"

  local tarball="node-v${NODE_INSTALL_VERSION}-${os_name}-${arch}.tar.gz"
  local url="https://nodejs.org/dist/v${NODE_INSTALL_VERSION}/${tarball}"
  local tmp="$(mktemp -d)"
  
  info "Downloading ${url}"
  if ! curl -fsSL "${url}" -o "${tmp}/${tarball}"; then
    error "Failed to download Node.js. Please check your internet connection or try a different version."
  fi
  
  info "Extracting to /usr/local/nodejs"
  sudo rm -rf /usr/local/nodejs
  sudo mkdir -p /usr/local/nodejs
  sudo tar -C /usr/local/nodejs --strip-components=1 -xzf "${tmp}/${tarball}"
  rm -rf "${tmp}"
  
  # Create symlinks
  sudo ln -sf /usr/local/nodejs/bin/node /usr/local/bin/node
  sudo ln -sf /usr/local/nodejs/bin/npm /usr/local/bin/npm
  sudo ln -sf /usr/local/nodejs/bin/npx /usr/local/bin/npx
  
  # Add to PATH for this session
  export PATH="/usr/local/nodejs/bin:${PATH}"
  
  # Persist to shell profiles
  for profile in ~/.bashrc ~/.bash_profile ~/.zshrc ~/.profile; do
    if [[ -f "$profile" ]] && ! grep -q '/usr/local/nodejs/bin' "$profile"; then
      echo 'export PATH="/usr/local/nodejs/bin:$PATH"' >> "$profile"
    fi
  done
  
  # Verify installation
  if command -v node &>/dev/null && command -v npm &>/dev/null; then
    ok "Node.js $(node --version) and npm $(npm --version) installed successfully"
  else
    error "Node.js installation failed"
  fi
}

# ─────────────────────────────────────────────────────────────────────────────
#  Ensure frontend package-lock.json exists
# ─────────────────────────────────────────────────────────────────────────────
ensure_frontend_lockfile() {
  if [[ -d "${PROJECT_ROOT}/frontend" ]]; then
    if [[ ! -f "${PROJECT_ROOT}/frontend/package-lock.json" ]]; then
      info "Generating package-lock.json for frontend..."
      cd "${PROJECT_ROOT}/frontend"
      
      # Check if package.json exists
      if [[ ! -f "package.json" ]]; then
        warn "No package.json found in frontend directory"
        cd "${PROJECT_ROOT}"
        return
      fi
      
      # Generate package-lock.json
      if command -v npm &>/dev/null; then
        npm install --package-lock-only --no-audit --no-fund 2>/dev/null || true
        if [[ -f "package-lock.json" ]]; then
          ok "package-lock.json generated"
        else
          warn "Failed to generate package-lock.json, Docker build may fail"
        fi
      else
        warn "npm not available, cannot generate package-lock.json"
      fi
      
      cd "${PROJECT_ROOT}"
    else
      ok "package-lock.json found"
    fi
  fi
}
# ─────────────────────────────────────────────────────────────────────────────
#  4. Ensure Docker Compose (v2 plugin or standalone v1)
# ─────────────────────────────────────────────────────────────────────────────
install_docker_compose() {
  banner "Checking Docker Compose"

  # Prefer plugin (docker compose)
  if docker compose version &>/dev/null 2>&1; then
    ok "Docker Compose plugin: $(docker compose version --short 2>/dev/null || echo 'OK')"
    COMPOSE_CMD="docker compose"
    return
  fi

  # Fallback: standalone binary
  if command -v docker-compose &>/dev/null; then
    ok "docker-compose standalone: $(docker-compose version --short)"
    COMPOSE_CMD="docker-compose"
    return
  fi

  info "Docker Compose not found — installing standalone binary…"
  local arch
  case "$(uname -m)" in
    x86_64)  arch="x86_64" ;;
    aarch64) arch="aarch64" ;;
    *)       arch="x86_64" ;;
  esac
  local os_name
  os_name="$(uname -s)"
  local compose_version="v2.27.1"
  local url="https://github.com/docker/compose/releases/download/${compose_version}/docker-compose-${os_name}-${arch}"

  sudo curl -fsSL "$url" -o /usr/local/bin/docker-compose
  sudo chmod +x /usr/local/bin/docker-compose

  ok "docker-compose $(docker-compose version --short) installed"
  COMPOSE_CMD="docker-compose"
}

# ─────────────────────────────────────────────────────────────────────────────
#  5. Build the Go binary locally (smoke-check + produces ./agenda binary)
# ─────────────────────────────────────────────────────────────────────────────
build_go_binary() {
  banner "Building Go binary"

  cd "${PROJECT_ROOT}/backend"

  # Check if go.mod exists
  if [[ ! -f "go.mod" ]]; then
    error "go.mod not found in ${PROJECT_ROOT}/backend"
  fi

  # Get the module name from go.mod
  MODULE_NAME=$(grep "^module" go.mod | awk '{print $2}')
  info "Module name: ${MODULE_NAME}"

  # Check if there's a mismatch between module name and import paths
  if [[ "${MODULE_NAME}" != "github.com/yourusername/agenda" ]]; then
    warn "Module name '${MODULE_NAME}' doesn't match import paths in code"
    warn "You may need to update imports or go.mod"
  fi

  # Remove go.sum to force fresh download
  if [[ -f "go.sum" ]]; then
    info "Removing existing go.sum to ensure clean download..."
    rm -f go.sum
  fi

  # Download all dependencies
  info "Downloading and resolving dependencies..."
  go get -d -v ./...
  
  # Tidy up
  info "Tidying module..."
  go mod tidy -v

  # Verify dependencies
  info "Verifying dependencies..."
  go mod verify

  # Build the binary
  info "Compiling binary (CGO_ENABLED=0, static)..."
  if CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
    go build \
      -ldflags="-s -w -extldflags '-static'" \
      -trimpath \
      -v \
      -o "${PROJECT_ROOT}/backend/agenda" \
      ./cmd/server; then
    
    ok "Binary built successfully: ${PROJECT_ROOT}/backend/agenda"
    ls -lh "${PROJECT_ROOT}/backend/agenda"
  else
    error "Binary build failed"
  fi

  cd "${PROJECT_ROOT}"
}

# ─────────────────────────────────────────────────────────────────────────────
#  6. Build Docker images & start all services
# ─────────────────────────────────────────────────────────────────────────────
build_and_run() {
  banner "Building Docker images"

  cd "${PROJECT_ROOT}"

  # Copy .env if missing
  if [[ ! -f .env ]]; then
    if [[ -f .env.example ]]; then
      cp .env.example .env
      info "Created .env from .env.example (review & update secrets before production use)"
    fi
  fi

  info "Pulling base images…"
  # Pull the linuxserver base image explicitly so we surface auth errors early
  docker pull ghcr.io/linuxserver/baseimage-alpine:3.23-version-ee6b2f87 || \
    warn "Could not pre-pull base image — will attempt during build"

  info "Building all service images (this may take a few minutes)…"
  $COMPOSE_CMD build --pull --no-cache

  ok "Images built successfully"

  banner "Starting Agenda on port ${APP_PORT}"

  # Stop any previous run
  $COMPOSE_CMD down --remove-orphans 2>/dev/null || true

  info "Starting containers…"
  $COMPOSE_CMD up -d

  # Wait for frontend to be reachable
  info "Waiting for services to become healthy…"
  local attempts=0 max=40
  until curl -sf "http://localhost:${APP_PORT}" >/dev/null 2>&1; do
    attempts=$(( attempts + 1 ))
    if (( attempts >= max )); then
      warn "Frontend not responding after ${max} attempts — check logs:"
      warn "  $COMPOSE_CMD logs --tail=50"
      break
    fi
    printf '.'
    sleep 3
  done
  echo ""

  banner "🎉 Agenda is running!"
  echo -e "  ${GREEN}Frontend${RESET}  →  ${BOLD}http://localhost:${APP_PORT}${RESET}"
  echo -e "  ${GREEN}API${RESET}       →  ${BOLD}http://localhost:${APP_PORT}/api/v1${RESET}"
  echo -e "  ${GREEN}Health${RESET}    →  ${BOLD}http://localhost:${APP_PORT}/api/v1/health${RESET} (via backend)"
  echo ""
  echo -e "  Useful commands:"
  echo -e "    ${CYAN}$COMPOSE_CMD ps${RESET}           — show container status"
  echo -e "    ${CYAN}$COMPOSE_CMD logs -f${RESET}      — stream logs"
  echo -e "    ${CYAN}$COMPOSE_CMD down${RESET}          — stop everything"
  echo ""
}

# ─────────────────────────────────────────────────────────────────────────────
#  MAIN
# ─────────────────────────────────────────────────────────────────────────────
main() {
  banner "Agenda Setup"
  echo -e "  Project root : ${PROJECT_ROOT}"
  echo -e "  Target port  : ${APP_PORT}"
  echo ""

  detect_os
  install_go
  install_docker
  install_docker_compose   # sets COMPOSE_CMD
  install_node_npm
  #install_node_binary 
  #ensure_frontend_lockfile 
  build_go_binary
  build_and_run
}

main "$@"
