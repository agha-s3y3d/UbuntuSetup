#!/bin/bash

################################################################################
# AghaSeyedSetup v1.0
# An opinionated Ubuntu/Kubuntu 24.04+ development environment installer
# For the AghaSeyed personal development setup
################################################################################

set -o pipefail

# ============================================================================
# CONFIGURATION & GLOBALS
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="${SCRIPT_DIR}/install.log"
TEMP_DIR="/tmp/agha_setup_$$"
SCRIPT_VERSION="1.0"
TOTAL_STEPS=12
CURRENT_STEP=0

# Backup timestamp for config preservation
BACKUP_TIMESTAMP=$(date +%Y-%m-%d-%H-%M-%S)

# CLI Flags
DRY_RUN=false
AUTO_YES=false
SKIP_SHELL_CHANGE=false

# ============================================================================
# COLORS & FORMATTING
# ============================================================================

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
MAGENTA='\033[0;35m'
BOLD='\033[1m'
DIM='\033[2m'
NC='\033[0m' # No Color

# ============================================================================
# LOGGING FUNCTIONS
# ============================================================================

log() {
  echo "$@" | tee -a "$LOG_FILE"
}

info() {
  local msg="$1"
  echo -e "${BLUE}[INFO]${NC} ${msg}" | tee -a "$LOG_FILE"
}

success() {
  local msg="$1"
  echo -e "${GREEN}[ OK ]${NC} ${msg}" | tee -a "$LOG_FILE"
}

warning() {
  local msg="$1"
  echo -e "${YELLOW}[WARN]${NC} ${msg}" | tee -a "$LOG_FILE"
}

error() {
  local msg="$1"
  echo -e "${RED}[ERR ]${NC} ${msg}" | tee -a "$LOG_FILE"
}

progress_step() {
  ((CURRENT_STEP++))
  local pct=$((CURRENT_STEP * 100 / TOTAL_STEPS))
  echo -e "${CYAN}[${CURRENT_STEP}/${TOTAL_STEPS}]${NC} ${BOLD}${1}${NC} ${DIM}(${pct}%)${NC}" | tee -a "$LOG_FILE"
}

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

cleanup() {
  if [[ -d "$TEMP_DIR" ]]; then
    rm -rf "$TEMP_DIR"
  fi
}

trap cleanup EXIT

check_root() {
  if [[ $EUID -eq 0 ]]; then
    error "This script must NOT be run as root. Please run as a regular user."
    exit 1
  fi
}

check_os() {
  if ! grep -qi "ubuntu\|kubuntu" /etc/os-release; then
    error "This script only supports Ubuntu/Kubuntu 24.04+"
    exit 1
  fi

  if ! grep -q "24.04\|24.10\|25" /etc/os-release; then
    warning "This script was tested on Ubuntu/Kubuntu 24.04+. Proceeding anyway..."
  fi
}

check_internet() {
  local max_retries=12
  local retry_count=0

  while ! ping -c 1 -W 2 8.8.8.8 >/dev/null 2>&1; do
    ((retry_count++))
    if [[ $retry_count -eq 1 ]]; then
      info "Checking internet connection..."
    fi

    if [[ $retry_count -ge $max_retries ]]; then
      error "No internet connection after $(($max_retries * 5)) seconds."
      exit 1
    fi

    warning "No connection. Retrying in 5 seconds... (${retry_count}/${max_retries})"
    sleep 5
  done

  success "Internet connection confirmed"
}

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

is_installed() {
  if dpkg-query -W "$1" 2>/dev/null | grep -q "^$1"; then
    return 0
  else
    return 1
  fi
}

prompt_user() {
  local message="$1"
  local default="${2:-y}"

  if [[ "$AUTO_YES" == true ]]; then
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    echo -e "${YELLOW}[DRY-RUN]${NC} Would prompt: $message"
    return 0
  fi

  local prompt="${CYAN}?${NC} ${message} [${default,,}] "
  read -r -p "$(echo -e "$prompt")" response

  if [[ -z "$response" ]]; then
    response="$default"
  fi

  [[ "$response" =~ ^[Yy]$ ]]
}

# ============================================================================
# BACKUP FUNCTIONS
# ============================================================================

backup_config() {
  local config_path="$1"
  local backup_name=$(basename "$config_path")

  if [[ -e "$config_path" ]]; then
    local backup_path="${config_path}.backup-${BACKUP_TIMESTAMP}"
    if [[ "$DRY_RUN" == true ]]; then
      info "[DRY-RUN] Would backup $config_path to $backup_path"
    else
      cp -r "$config_path" "$backup_path"
      success "Backed up to ${backup_path}"
    fi
  fi
}

# ============================================================================
# PACKAGE INSTALLATION
# ============================================================================

install_package() {
  local package_name="$1"

  if is_installed "$package_name"; then
    success "$package_name already installed"
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would install $package_name"
    return 0
  fi

  info "Installing $package_name..."
  if sudo apt-get install -y "$package_name" >>"$LOG_FILE" 2>&1; then
    success "$package_name installed"
    return 0
  else
    error "Failed to install $package_name"
    return 1
  fi
}

install_packages() {
  progress_step "Installing system packages"

  # Update package list first
  if [[ "$DRY_RUN" == false ]]; then
    info "Updating package lists..."
    if ! sudo apt-get update >>"$LOG_FILE" 2>&1; then
      error "Failed to update package lists"
      return 1
    fi
  fi

  local packages=(
    "git"
    "curl"
    "wget"
    "zip"
    "unzip"
    "build-essential"
    "make"
    "gcc"
    "python3"
    "python3-pip"
    "python3-venv"
    "fish"
    "ripgrep"
    "fd-find"
    "fzf"
    "bat"
    "eza"
    "xclip"
  )

  local failed_packages=()

  for pkg in "${packages[@]}"; do
    if ! install_package "$pkg"; then
      failed_packages+=("$pkg")
    fi
  done

  if [[ ${#failed_packages[@]} -gt 0 ]]; then
    error "Failed to install: ${failed_packages[*]}"
    return 1
  fi

  return 0
}

# ============================================================================
# NODE.JS & NVM
# ============================================================================

install_nvm_and_node() {
  progress_step "Installing Node.js via NVM"

  if command_exists node; then
    local node_version=$(node -v)
    success "Node.js already installed: $node_version"
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would install NVM and Node.js LTS"
    return 0
  fi

  info "Installing NVM..."

  # Download and install NVM
  local nvm_dir="$HOME/.nvm"
  local nvm_script_url="https://raw.githubusercontent.com/nvm-sh/nvm/v0.39.0/install.sh"

  if ! curl -sSL "$nvm_script_url" | bash >>"$LOG_FILE" 2>&1; then
    error "Failed to install NVM"
    return 1
  fi

  # Source NVM
  export NVM_DIR="$nvm_dir"
  [[ -s "$NVM_DIR/nvm.sh" ]] && \. "$NVM_DIR/nvm.sh"

  # Install Node LTS
  info "Installing Node.js LTS..."
  if ! nvm install --lts >>"$LOG_FILE" 2>&1; then
    error "Failed to install Node.js"
    return 1
  fi

  if ! nvm alias default node >>"$LOG_FILE" 2>&1; then
    error "Failed to set default Node version"
    return 1
  fi

  success "Node.js LTS installed: $(node -v)"
  success "npm version: $(npm -v)"

  return 0
}

# ============================================================================
# STARSHIP PROMPT
# ============================================================================

install_starship() {
  progress_step "Installing Starship prompt"

  if command_exists starship; then
    local starship_version=$(starship --version 2>/dev/null | head -1)
    success "Starship already installed: $starship_version"
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would install Starship"
    return 0
  fi

  info "Installing Starship..."
  local starship_url="https://starship.rs/install.sh"

  if ! curl -sSL "$starship_url" | sh -s -- -y >>"$LOG_FILE" 2>&1; then
    error "Failed to install Starship"
    return 1
  fi

  success "Starship installed"
  return 0
}

# ============================================================================
# ZOXIDE
# ============================================================================

install_zoxide() {
  progress_step "Installing zoxide"

  if command_exists zoxide; then
    local zoxide_version=$(zoxide --version 2>/dev/null)
    success "zoxide already installed: $zoxide_version"
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would install zoxide"
    return 0
  fi

  info "Installing zoxide..."
  local zoxide_url="https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh"

  if ! curl -sSL "$zoxide_url" | bash >>"$LOG_FILE" 2>&1; then
    error "Failed to install zoxide"
    return 1
  fi

  success "zoxide installed"
  return 0
}

# ============================================================================
# NEOVIM
# ============================================================================

install_neovim() {
  progress_step "Installing Neovim (latest)"

  if command_exists nvim; then
    local nvim_version=$(nvim --version 2>/dev/null | head -1)
    success "Neovim already installed: $nvim_version"
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would install Neovim from AppImage"
    return 0
  fi

  info "Installing Neovim AppImage..."

  mkdir -p "$TEMP_DIR"
  cd "$TEMP_DIR" || return 1

  local nvim_url="https://github.com/neovim/neovim/releases/latest/download/nvim.appimage"

  if ! wget -q "$nvim_url" -O nvim.appimage >>"$LOG_FILE" 2>&1; then
    error "Failed to download Neovim AppImage"
    return 1
  fi

  chmod +x nvim.appimage

  # Install to ~/.local/bin
  mkdir -p "$HOME/.local/bin"
  mv nvim.appimage "$HOME/.local/bin/nvim"

  # Add to PATH if not already there
  if [[ ":$PATH:" != *":$HOME/.local/bin:"* ]]; then
    export PATH="$HOME/.local/bin:$PATH"
  fi

  if ! command_exists nvim; then
    error "Neovim installation verification failed"
    return 1
  fi

  success "Neovim installed: $(nvim --version | head -1)"
  return 0
}

# ============================================================================
# FONTS
# ============================================================================

install_fonts() {
  progress_step "Installing JetBrainsMono Nerd Font"

  local font_dir="$HOME/.local/share/fonts"

  if fc-list : family | grep -qi "JetBrainsMono Nerd"; then
    success "JetBrainsMono Nerd Font already installed"
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would install JetBrainsMono Nerd Font"
    return 0
  fi

  info "Installing JetBrainsMono Nerd Font..."
  mkdir -p "$font_dir"

  cd "$TEMP_DIR" || return 1

  local font_url="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip"

  if ! wget -q "$font_url" -O JetBrainsMono.zip >>"$LOG_FILE" 2>&1; then
    error "Failed to download JetBrainsMono Nerd Font"
    return 1
  fi

  if ! unzip -q -o JetBrainsMono.zip -d "$font_dir" >>"$LOG_FILE" 2>&1; then
    error "Failed to extract font"
    return 1
  fi

  if ! fc-cache -fv >/dev/null 2>&1; then
    warning "Failed to update font cache, but font files were installed"
  fi

  success "JetBrainsMono Nerd Font installed"
  return 0
}

# ============================================================================
# FISH SHELL & CONFIG
# ============================================================================

setup_fish_shell() {
  progress_step "Setting Fish as default shell"

  local fish_path="/usr/bin/fish"
  local current_shell="${SHELL}"

  if [[ "$current_shell" == "$fish_path" ]]; then
    success "Fish is already the default shell"
    return 0
  fi

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would change shell to $fish_path"
    return 0
  fi

  if [[ "$SKIP_SHELL_CHANGE" == true ]]; then
    warning "Skipping shell change per user request"
    return 0
  fi

  if ! prompt_user "Change default shell to Fish? This is permanent."; then
    warning "Skipped changing default shell"
    SKIP_SHELL_CHANGE=true
    return 0
  fi

  info "Changing default shell to Fish..."

  if ! chsh -s "$fish_path" >>"$LOG_FILE" 2>&1; then
    error "Failed to change shell. You may need to do this manually: chsh -s /usr/bin/fish"
    return 1
  fi

  success "Default shell changed to Fish"
  return 0
}

configure_fish() {
  progress_step "Configuring Fish shell"

  local fish_config_dir="$HOME/.config/fish"
  local fish_config_file="$fish_config_dir/config.fish"

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would configure Fish"
    return 0
  fi

  mkdir -p "$fish_config_dir"

  # Check if config already has our settings
  if [[ -f "$fish_config_file" ]] && grep -q "starship init fish" "$fish_config_file"; then
    success "Fish config already configured"
    return 0
  fi

  # Backup existing config if it exists
  if [[ -f "$fish_config_file" ]]; then
    backup_config "$fish_config_file"
  fi

  info "Adding Fish configuration..."

  cat >>"$fish_config_file" <<'FISH_CONFIG'

# AghaSeyedSetup Configuration
# Generated on $(date)

# Starship prompt
starship init fish | source

# Zoxide
zoxide init fish | source

# Aliases
alias ls="eza"
alias ll="eza -la"
alias cat="bat"
if command -v fdfind >/dev/null
    alias fd=fdfind
end

# Add ~/.local/bin to PATH if not already there
if not contains $HOME/.local/bin $fish_function_path
    set -gx PATH $HOME/.local/bin $PATH
end

FISH_CONFIG

  success "Fish configuration completed"
  return 0
}

# ============================================================================
# NEOVIM CONFIG
# ============================================================================

copy_nvim_config() {
  progress_step "Installing Neovim configuration"

  if [[ ! -d "$SCRIPT_DIR/nvim" ]]; then
    error "nvim folder not found at $SCRIPT_DIR/nvim"
    return 1
  fi

  local nvim_config_dir="$HOME/.config/nvim"

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would copy nvim config from $SCRIPT_DIR/nvim to $nvim_config_dir"
    return 0
  fi

  info "Copying Neovim configuration..."

  # Backup existing config
  if [[ -d "$nvim_config_dir" ]]; then
    backup_config "$nvim_config_dir"
  fi

  mkdir -p "$HOME/.config"
  rm -rf "$nvim_config_dir"
  cp -r "$SCRIPT_DIR/nvim" "$nvim_config_dir"

  success "Neovim configuration copied"
  return 0
}

# ============================================================================
# LAZY & MASON
# ============================================================================

install_lazy_plugins() {
  progress_step "Installing Lazy plugins"

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would run: nvim --headless '+Lazy! sync' +qa"
    return 0
  fi

  if ! command_exists nvim; then
    error "Neovim not found. Cannot install plugins."
    return 1
  fi

  info "Syncing Lazy plugins..."

  if ! nvim --headless "+Lazy! sync" +qa >>"$LOG_FILE" 2>&1; then
    error "Failed to sync Lazy plugins"
    return 1
  fi

  success "Lazy plugins installed"
  return 0
}

run_mason() {
  progress_step "Running Mason (LSP/DAP tools)"

  if [[ "$DRY_RUN" == true ]]; then
    info "[DRY-RUN] Would run: nvim --headless '+MasonToolsInstallSync' +qa"
    return 0
  fi

  if ! command_exists nvim; then
    error "Neovim not found. Cannot run Mason."
    return 1
  fi

  info "Running Mason installation..."

  # Mason may fail if no tools are configured, but we don't want to fail the whole install
  if ! nvim --headless "+MasonToolsInstallSync" +qa >>"$LOG_FILE" 2>&1; then
    warning "Mason encountered an issue, but this is non-critical"
  fi

  success "Mason completed"
  return 0
}

# ============================================================================
# SUMMARY & REPORT
# ============================================================================

print_header() {
  clear
  echo -e "${BOLD}${CYAN}"
  cat <<"ASCII_ART"
    ╔════════════════════════════════════════════════════════════╗
    ║          AghaSeyedSetup v1.0                               ║
    ║     Personal Development Environment Installer             ║
    ║                                                            ║
    ║        Building your perfect dev setup... 🚀               ║
    ╚════════════════════════════════════════════════════════════╝
ASCII_ART
  echo -e "${NC}"
}

print_summary() {
  echo
  echo -e "${CYAN}${BOLD}╔════════════════════════════════════════════════════════════╗${NC}"
  echo -e "${CYAN}${BOLD}║  Installation Completed Successfully! 🎉                   ║${NC}"
  echo -e "${CYAN}${BOLD}╚════════════════════════════════════════════════════════════╝${NC}"
  echo

  echo -e "${BOLD}Installed Versions:${NC}"
  echo "  Git        : $(git --version 2>/dev/null || echo "Not found")"
  echo "  Python     : $(python3 --version 2>/dev/null || echo "Not found")"
  echo "  Node.js    : $(node -v 2>/dev/null || echo "Not found")"
  echo "  npm        : $(npm -v 2>/dev/null || echo "Not found")"
  echo "  Fish       : $(fish --version 2>/dev/null || echo "Not found")"
  echo "  Neovim     : $(nvim --version 2>/dev/null | head -1 || echo "Not found")"
  echo "  Starship   : $(starship --version 2>/dev/null || echo "Not found")"
  echo "  zoxide     : $(zoxide --version 2>/dev/null || echo "Not found")"
  echo

  echo -e "${BOLD}Next Steps:${NC}"
  echo "  1. ${MAGENTA}Log out and log back in${NC} (or restart) to activate Fish shell"
  echo "  2. ${MAGENTA}Restart your terminal${NC} to load all configurations"
  echo "  3. ${MAGENTA}Open Neovim${NC} with 'nvim' to verify your editor setup"
  echo

  if [[ "$DRY_RUN" == true ]]; then
    echo -e "${YELLOW}${BOLD}Note: This was a DRY-RUN. No changes were actually made.${NC}"
    echo
  fi

  echo -e "${BOLD}Tips:${NC}"
  echo "  • Terminal Font: Set to 'JetBrainsMono Nerd Font' in your terminal"
  echo "  • Aliases available: ${CYAN}ls${NC}, ${CYAN}ll${NC}, ${CYAN}cat${NC}, ${CYAN}fd${NC}"
  echo "  • Log file: ${DIM}${LOG_FILE}${NC}"
  echo

  echo -e "${BOLD}${GREEN}Happy Coding! 😎${NC}"
  echo
}

print_error_summary() {
  echo
  echo -e "${RED}${BOLD}╔════════════════════════════════════════════════════════════╗${NC}"
  echo -e "${RED}${BOLD}║  Installation Failed ❌                                    ║${NC}"
  echo -e "${RED}${BOLD}╚════════════════════════════════════════════════════════════╝${NC}"
  echo

  echo -e "${BOLD}What went wrong:${NC}"
  echo "  Step: $1"
  echo "  Reason: $2"
  echo

  echo -e "${BOLD}Troubleshooting:${NC}"
  echo "  1. Check the log file: ${DIM}${LOG_FILE}${NC}"
  echo "  2. Verify internet connection"
  echo "  3. Ensure you're not running with sudo"
  echo "  4. Try running: ${CYAN}bash install.sh --dry-run${NC} to see what would happen"
  echo

  echo -e "${BOLD}For manual steps:${NC}"
  echo "  • Visit: ${CYAN}https://github.com/AghaSeyedSetup${NC}"
  echo
}

# ============================================================================
# CLI ARGUMENTS PARSING
# ============================================================================

parse_args() {
  while [[ $# -gt 0 ]]; do
    case $1 in
    --yes)
      AUTO_YES=true
      info "Auto-confirming all prompts"
      shift
      ;;
    --dry-run)
      DRY_RUN=true
      info "Running in DRY-RUN mode (no changes will be made)"
      shift
      ;;
    --skip-shell)
      SKIP_SHELL_CHANGE=true
      info "Will skip changing default shell"
      shift
      ;;
    --help)
      print_help
      exit 0
      ;;
    *)
      error "Unknown option: $1"
      print_help
      exit 1
      ;;
    esac
  done
}

print_help() {
  cat <<'HELP_TEXT'
AghaSeyedSetup v1.0 - Personal Development Environment Installer

USAGE:
    ./install.sh [OPTIONS]

OPTIONS:
    --yes                Auto-confirm all prompts (non-interactive mode)
    --dry-run            Simulate installation without making changes
    --skip-shell         Don't change the default shell to Fish
    --help               Show this help message

EXAMPLES:
    ./install.sh                    # Interactive installation
    ./install.sh --yes              # Automatic installation
    ./install.sh --dry-run          # Preview what would be installed
    ./install.sh --yes --dry-run    # Preview in non-interactive mode

REQUIREMENTS:
    • Ubuntu/Kubuntu 24.04 or later
    • Running as a regular user (not root)
    • Active internet connection
    • sudo access

FEATURES:
    • Automatic backup of existing configurations
    • Detailed logging to install.log
    • Progress tracking
    • Error recovery
    • Colorized output

For more information, visit: https://github.com/AghaSeyedSetup

HELP_TEXT
}

# ============================================================================
# MAIN INSTALLATION FLOW
# ============================================================================

main() {
  print_header

  # Pre-flight checks
  info "Running pre-flight checks..."
  check_root
  check_os
  check_internet
  success "Pre-flight checks passed"
  echo

  # Initialize
  mkdir -p "$TEMP_DIR"
  mkdir -p "$(dirname "$LOG_FILE")"
  echo "AghaSeyedSetup v${SCRIPT_VERSION} - Started at $(date)" >"$LOG_FILE"

  # Installation steps
  local failed_step=""

  install_packages || {
    failed_step="Package Installation"
    error "$failed_step failed"
    print_error_summary "$failed_step" "See log for details"
    exit 1
  }
  install_nvm_and_node || {
    failed_step="Node.js Installation"
    error "$failed_step failed"
    print_error_summary "$failed_step" "NVM/Node installation issue"
    exit 1
  }
  install_starship || {
    failed_step="Starship Installation"
    error "$failed_step failed"
    print_error_summary "$failed_step" "Starship installation issue"
  }
  install_zoxide || {
    failed_step="zoxide Installation"
    error "$failed_step failed"
    print_error_summary "$failed_step" "zoxide installation issue"
  }
  install_neovim || {
    failed_step="Neovim Installation"
    error "$failed_step failed"
    print_error_summary "$failed_step" "Neovim AppImage download/setup issue"
    exit 1
  }
  install_fonts || {
    failed_step="Font Installation"
    warning "$failed_step had issues (non-critical)"
  }
  setup_fish_shell || {
    failed_step="Fish Shell Setup"
    warning "$failed_step had issues"
  }
  configure_fish || {
    failed_step="Fish Configuration"
    warning "$failed_step had issues (non-critical)"
  }
  copy_nvim_config || {
    failed_step="Neovim Config Copy"
    error "$failed_step failed"
    print_error_summary "$failed_step" "nvim folder not found in script directory"
    exit 1
  }
  install_lazy_plugins || {
    failed_step="Lazy Plugin Installation"
    error "$failed_step failed"
    print_error_summary "$failed_step" "Lazy sync issue"
    exit 1
  }
  run_mason || {
    failed_step="Mason Setup"
    warning "$failed_step had issues (non-critical)"
  }

  # Success
  print_summary
}

# ============================================================================
# ENTRY POINT
# ============================================================================

parse_args "$@"
main
