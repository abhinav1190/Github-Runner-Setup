#!/bin/bash

# =============================================================================
# GitHub Actions Runner - Automated Setup Script
# =============================================================================

set -e  # Exit immediately on any error

# ── Colors for better readability ────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

# ── Runner version ────────────────────────────────────────────────────────────
RUNNER_VERSION="2.321.0"
RUNNER_ARCH="linux-x64"
RUNNER_FILENAME="actions-runner-${RUNNER_ARCH}-${RUNNER_VERSION}.tar.gz"
RUNNER_DOWNLOAD_URL="https://github.com/actions/runner/releases/download/v${RUNNER_VERSION}/${RUNNER_FILENAME}"

# =============================================================================
# Helper functions
# =============================================================================

print_banner() {
  echo -e "${CYAN}"
  echo "╔══════════════════════════════════════════════════════════╗"
  echo "║       GitHub Actions Runner - Automated Setup            ║"
  echo "║                  Runner v${RUNNER_VERSION}                        ║"
  echo "╚══════════════════════════════════════════════════════════╝"
  echo -e "${RESET}"
}

print_step() {
  echo -e "\n${BOLD}${CYAN}▶  $1${RESET}"
}

print_success() {
  echo -e "${GREEN}✔  $1${RESET}"
}

print_error() {
  echo -e "${RED}✖  ERROR: $1${RESET}" >&2
}

print_warning() {
  echo -e "${YELLOW}⚠  $1${RESET}"
}

# Prompt with a default value
prompt() {
  local var_name="$1"
  local prompt_text="$2"
  local default_val="$3"
  local is_secret="$4"   # pass "secret" to hide input

  if [[ -n "$default_val" ]]; then
    prompt_text="${prompt_text} [${default_val}]"
  fi

  if [[ "$is_secret" == "secret" ]]; then
    read -rsp "${prompt_text}: " input
    echo ""
  else
    read -rp "${prompt_text}: " input
  fi

  if [[ -z "$input" && -n "$default_val" ]]; then
    input="$default_val"
  fi

  # Assign to the caller's variable name
  eval "${var_name}=\"${input}\""
}

# =============================================================================
# Validate required tools
# =============================================================================

check_dependencies() {
  print_step "Checking dependencies..."
  local missing=()

  for cmd in curl tar jq sudo; do
    if ! command -v "$cmd" &>/dev/null; then
      missing+=("$cmd")
    fi
  done

  if [[ ${#missing[@]} -gt 0 ]]; then
    print_error "The following required tools are missing: ${missing[*]}"
    echo -e "${YELLOW}Install them and re-run this script.${RESET}"
    exit 1
  fi

  print_success "All dependencies found."
}

# =============================================================================
# Collect user inputs
# =============================================================================

collect_inputs() {
  echo -e "\n${BOLD}Please answer the following questions to configure your runner:${RESET}\n"

  # ── 1. Runner base directory ───────────────────────────────────────────────
  prompt RUNNER_BASE_DIR \
    "📂  Base directory to create the runner in (e.g. /u000/runners)" \
    "/u000/runners"

  # ── 2. Runner folder name ─────────────────────────────────────────────────
  prompt RUNNER_FOLDER \
    "📁  Runner folder name (will be created inside the base dir)" \
    "frontend-runner"

  # Full path
  RUNNER_DIR="${RUNNER_BASE_DIR}/${RUNNER_FOLDER}"

  # ── 3. Repo type ──────────────────────────────────────────────────────────
  echo ""
  echo -e "  ${BOLD}Repo type:${RESET}"
  echo "    1) Personal repository"
  echo "    2) Organisation repository"
  while true; do
    read -rp "  Select [1/2]: " repo_type_choice
    case "$repo_type_choice" in
      1) REPO_TYPE="personal"; break ;;
      2) REPO_TYPE="org";      break ;;
      *) echo -e "${RED}  Please enter 1 or 2.${RESET}" ;;
    esac
  done

  # ── 4. Owner (user / org) ─────────────────────────────────────────────────
  if [[ "$REPO_TYPE" == "personal" ]]; then
    prompt OWNER "👤  Your GitHub username" ""
  else
    prompt OWNER "🏢  Organisation name" ""
  fi

  # ── 5. Repository name ────────────────────────────────────────────────────
  prompt REPO_NAME "📦  Repository name" ""

  # ── 6. PAT token ─────────────────────────────────────────────────────────
  prompt PAT_TOKEN \
    "🔑  Personal Access Token (PAT) – input is hidden" \
    "" "secret"

  # ── 7. Runner display name ────────────────────────────────────────────────
  prompt RUNNER_NAME "🏷️   Runner name" "${RUNNER_FOLDER}"

  # ── 8. Labels ─────────────────────────────────────────────────────────────
  prompt RUNNER_LABELS \
    "🏷️   Runner labels (comma-separated)" \
    "self-hosted,linux"

  # ── Summary ───────────────────────────────────────────────────────────────
  echo -e "\n${BOLD}${CYAN}── Configuration summary ────────────────────────────────────${RESET}"
  echo -e "  Runner directory : ${BOLD}${RUNNER_DIR}${RESET}"
  echo -e "  Repo type        : ${BOLD}${REPO_TYPE}${RESET}"
  echo -e "  Owner            : ${BOLD}${OWNER}${RESET}"
  echo -e "  Repository       : ${BOLD}${REPO_NAME}${RESET}"
  echo -e "  Runner name      : ${BOLD}${RUNNER_NAME}${RESET}"
  echo -e "  Labels           : ${BOLD}${RUNNER_LABELS}${RESET}"
  echo -e "  Runner version   : ${BOLD}${RUNNER_VERSION}${RESET}"
  echo -e "${CYAN}─────────────────────────────────────────────────────────────${RESET}\n"

  read -rp "Proceed with this configuration? [Y/n]: " confirm
  confirm="${confirm:-Y}"
  if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
    echo "Aborted."
    exit 0
  fi
}

# =============================================================================
# Fetch registration token from GitHub API
# =============================================================================

fetch_registration_token() {
  print_step "Fetching registration token from GitHub API..."

  local api_url="https://api.github.com/repos/${OWNER}/${REPO_NAME}/actions/runners/registration-token"

  local response
  response=$(curl -s -w "\n%{http_code}" \
    -X POST "$api_url" \
    -H "Authorization: Bearer ${PAT_TOKEN}" \
    -H "Accept: application/vnd.github+json" \
    -H "X-GitHub-Api-Version: 2022-11-28")

  local http_code
  http_code=$(echo "$response" | tail -n1)
  local body
  body=$(echo "$response" | head -n -1)

  if [[ "$http_code" != "201" ]]; then
    print_error "GitHub API returned HTTP ${http_code}."
    echo -e "${YELLOW}Response body:${RESET} ${body}"
    echo ""
    echo "Common causes:"
    echo "  • Invalid or expired PAT token"
    echo "  • PAT missing 'repo' scope (personal) or 'manage_runners:org' scope (org)"
    echo "  • Incorrect owner / repository name"
    exit 1
  fi

  REGISTRATION_TOKEN=$(echo "$body" | jq -r '.token')

  if [[ -z "$REGISTRATION_TOKEN" || "$REGISTRATION_TOKEN" == "null" ]]; then
    print_error "Could not parse registration token from API response."
    echo "Response: $body"
    exit 1
  fi

  print_success "Registration token fetched successfully."
}

# =============================================================================
# Create runner directory and download runner package
# =============================================================================

setup_runner_directory() {
  print_step "Setting up runner directory: ${RUNNER_DIR}"

  if [[ -d "$RUNNER_DIR" ]]; then
    print_warning "Directory already exists: ${RUNNER_DIR}"
    read -rp "  Continue and overwrite/reuse it? [Y/n]: " ow
    ow="${ow:-Y}"
    if [[ ! "$ow" =~ ^[Yy]$ ]]; then
      echo "Aborted."
      exit 0
    fi
  else
    mkdir -p "$RUNNER_DIR"
    print_success "Created directory: ${RUNNER_DIR}"
  fi

  cd "$RUNNER_DIR"
}

download_runner() {
  print_step "Downloading GitHub Actions runner v${RUNNER_VERSION}..."

  if [[ -f "$RUNNER_FILENAME" ]]; then
    print_warning "Archive already present – skipping download."
  else
    curl -o "$RUNNER_FILENAME" -L "$RUNNER_DOWNLOAD_URL" \
      --progress-bar \
      || { print_error "Download failed."; exit 1; }
    print_success "Download complete."
  fi
}

extract_runner() {
  print_step "Extracting runner archive..."
  tar xzf "./${RUNNER_FILENAME}"
  print_success "Extraction complete."
}

# =============================================================================
# Configure the runner
# =============================================================================

configure_runner() {
  print_step "Configuring the runner..."

  local repo_url="https://github.com/${OWNER}/${REPO_NAME}"

  ./config.sh \
    --url "$repo_url" \
    --token "$REGISTRATION_TOKEN" \
    --name "$RUNNER_NAME" \
    --labels "$RUNNER_LABELS" \
    --unattended \
    --replace

  print_success "Runner configured successfully."
}

# =============================================================================
# Install and start as a system service
# =============================================================================

install_service() {
  print_step "Installing runner as a system service..."
  sudo ./svc.sh install
  print_success "Service installed."

  print_step "Starting the runner service..."
  sudo ./svc.sh start
  print_success "Service started."

  print_step "Checking service status..."
  sudo ./svc.sh status
}

# =============================================================================
# Main
# =============================================================================

main() {
  print_banner
  check_dependencies
  collect_inputs
  fetch_registration_token
  setup_runner_directory
  download_runner
  extract_runner
  configure_runner
  install_service

  echo ""
  echo -e "${GREEN}${BOLD}╔══════════════════════════════════════════════════════════╗${RESET}"
  echo -e "${GREEN}${BOLD}║   ✔  Runner setup completed successfully!                ║${RESET}"
  echo -e "${GREEN}${BOLD}╚══════════════════════════════════════════════════════════╝${RESET}"
  echo ""
  echo -e "  Runner URL  : ${BOLD}https://github.com/${OWNER}/${REPO_NAME}/settings/actions/runners${RESET}"
  echo -e "  Runner dir  : ${BOLD}${RUNNER_DIR}${RESET}"
  echo ""
  echo -e "${YELLOW}Tip: To check runner logs run:${RESET}"
  echo -e "  sudo journalctl -u $(ls ${RUNNER_DIR}/.service 2>/dev/null || echo 'actions.runner.*') -f"
  echo ""
}

main "$@"
