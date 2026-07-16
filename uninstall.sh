#!/bin/bash

################################################################################
# AghaSeyedSetup Uninstaller v1.0
# Safely removes installed components and restores backups
################################################################################

set -o pipefail

# ============================================================================
# CONFIGURATION & GLOBALS
# ============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
LOG_FILE="${SCRIPT_DIR}/uninstall.log"
SCRIPT_VERSION="1.0"

# CLI Flags
FORCE_REMOVE=false
RESTORE_BACKUP=false
DRY_RUN=false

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
NC='\033[0m'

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

# ============================================================================
# UTILITY FUNCTIONS
# ============================================================================

check_root() {
    if [[ $EUID -eq 0 ]]; then
        error "This script must NOT be run as root."
        exit 1
    fi
}

prompt_user() {
    local message="$1"
    local default="${2:-n}"
    
    if [[ "$FORCE_REMOVE" == true ]]; then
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
# REMOVAL FUNCTIONS
# ============================================================================

remove_nvm() {
    info "Removing NVM..."
    
    local nvm_dir="$HOME/.nvm"
    
    if [[ ! -d "$nvm_dir" ]]; then
        success "NVM not found (already removed or never installed)"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would remove $nvm_dir"
        return 0
    fi
    
    if ! prompt_user "Remove NVM and all Node versions?"; then
        warning "Skipped NVM removal"
        return 0
    fi
    
    rm -rf "$nvm_dir"
    success "NVM removed"
}

remove_starship() {
    info "Removing Starship..."
    
    if ! command -v starship >/dev/null 2>&1; then
        success "Starship not found (already removed or never installed)"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would remove Starship binary"
        return 0
    fi
    
    # Starship is typically in ~/.cargo/bin, but we need to be careful
    local starship_path=$(command -v starship)
    
    if [[ -f "$starship_path" ]]; then
        rm -f "$starship_path"
        success "Starship removed"
    else
        warning "Could not find Starship binary at $starship_path"
    fi
}

remove_zoxide() {
    info "Removing zoxide..."
    
    if ! command -v zoxide >/dev/null 2>&1; then
        success "zoxide not found (already removed or never installed)"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would remove zoxide binary"
        return 0
    fi
    
    local zoxide_path=$(command -v zoxide)
    
    if [[ -f "$zoxide_path" ]]; then
        rm -f "$zoxide_path"
        success "zoxide removed"
    else
        warning "Could not find zoxide binary at $zoxide_path"
    fi
}

remove_neovim() {
    info "Removing Neovim..."
    
    local nvim_path="$HOME/.local/bin/nvim"
    
    if [[ ! -f "$nvim_path" ]]; then
        success "Neovim AppImage not found"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would remove $nvim_path"
        return 0
    fi
    
    rm -f "$nvim_path"
    success "Neovim removed"
}

backup_nvim_config() {
    info "Backing up current Neovim config..."
    
    local nvim_config="$HOME/.config/nvim"
    
    if [[ ! -d "$nvim_config" ]]; then
        info "Neovim config not found"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would backup $nvim_config"
        return 0
    fi
    
    local backup_path="${nvim_config}.removed-$(date +%Y-%m-%d-%H-%M-%S)"
    cp -r "$nvim_config" "$backup_path"
    success "Config backed up to $backup_path"
}

restore_nvim_backup() {
    info "Looking for Neovim config backups..."
    
    local nvim_config="$HOME/.config/nvim"
    local backup_pattern="${nvim_config}.backup-*"
    
    # Find the most recent backup
    local latest_backup=$(find "$HOME/.config" -maxdepth 1 -name "nvim.backup-*" -type d | sort | tail -1)
    
    if [[ -z "$latest_backup" ]]; then
        warning "No backups found"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would restore from $latest_backup"
        return 0
    fi
    
    if ! prompt_user "Restore Neovim config from $latest_backup?"; then
        warning "Skipped restore"
        return 0
    fi
    
    rm -rf "$nvim_config"
    cp -r "$latest_backup" "$nvim_config"
    success "Neovim config restored"
}

remove_nvim_config() {
    info "Removing Neovim configuration..."
    
    if ! prompt_user "Remove Neovim config directory (~/.config/nvim)?"; then
        warning "Skipped removing Neovim config"
        return 0
    fi
    
    local nvim_config="$HOME/.config/nvim"
    
    if [[ ! -d "$nvim_config" ]]; then
        success "Neovim config not found"
        return 0
    fi
    
    if [[ "$RESTORE_BACKUP" == true ]]; then
        restore_nvim_backup
    else
        if [[ "$DRY_RUN" == false ]]; then
            backup_nvim_config
        else
            info "[DRY-RUN] Would backup before removal"
        fi
        
        if [[ "$DRY_RUN" == false ]]; then
            rm -rf "$nvim_config"
            success "Neovim config removed"
        else
            info "[DRY-RUN] Would remove $nvim_config"
        fi
    fi
}

remove_fonts() {
    info "Removing JetBrainsMono Nerd Font..."
    
    local font_dir="$HOME/.local/share/fonts"
    
    if [[ ! -d "$font_dir" ]]; then
        success "Font directory not found"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would remove JetBrainsMono fonts from $font_dir"
        return 0
    fi
    
    # Remove JetBrainsMono Nerd Font files
    find "$font_dir" -name "*JetBrainsMono*" -type f -delete
    
    # Update font cache
    fc-cache -fv >/dev/null 2>&1
    
    success "JetBrainsMono Nerd Font removed"
}

restore_fish_config() {
    info "Looking for Fish config backups..."
    
    local fish_config="$HOME/.config/fish/config.fish"
    local backup_pattern="${fish_config}.backup-*"
    
    local latest_backup=$(find "$HOME/.config/fish" -maxdepth 1 -name "config.fish.backup-*" -type f 2>/dev/null | sort | tail -1)
    
    if [[ -z "$latest_backup" ]]; then
        warning "No Fish config backup found"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would restore Fish config from $latest_backup"
        return 0
    fi
    
    if ! prompt_user "Restore Fish config from backup?"; then
        warning "Skipped restore"
        return 0
    fi
    
    cp "$latest_backup" "$fish_config"
    success "Fish config restored"
}

reset_fish_config() {
    info "Resetting Fish configuration..."
    
    local fish_config="$HOME/.config/fish/config.fish"
    
    if [[ ! -f "$fish_config" ]]; then
        success "Fish config not found"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would reset Fish config"
        return 0
    fi
    
    if [[ "$RESTORE_BACKUP" == true ]]; then
        restore_fish_config
    else
        # Create backup
        if [[ -f "$fish_config" ]]; then
            cp "$fish_config" "${fish_config}.removed-$(date +%Y-%m-%d-%H-%M-%S)"
        fi
        
        # Remove AghaSeyedSetup config lines
        sed -i '/AghaSeyedSetup Configuration/,/^$/d' "$fish_config"
        sed -i '/# Starship prompt/,/end$/d' "$fish_config"
        
        success "Fish config reset"
    fi
}

remove_shell_change() {
    info "Considering shell reset..."
    
    local current_shell="${SHELL}"
    
    if [[ "$current_shell" != "/usr/bin/fish" ]]; then
        success "Fish is not currently the default shell"
        return 0
    fi
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would prompt to change shell back"
        return 0
    fi
    
    if ! prompt_user "Change default shell back to bash?"; then
        warning "Skipped shell change"
        return 0
    fi
    
    chsh -s /bin/bash
    success "Shell changed to bash"
}

remove_packages() {
    info "Package management..."
    
    if [[ "$DRY_RUN" == true ]]; then
        info "[DRY-RUN] Would keep system packages (eza, bat, ripgrep, etc.) - they're useful!"
        return 0
    fi
    
    echo -e "${YELLOW}Note:${NC} System packages are being kept as they're useful tools:"
    echo "  • eza, bat, ripgrep, fd-find, fzf, fish, build-essential, etc."
    echo "  You can manually remove any with: ${CYAN}sudo apt remove PACKAGE${NC}"
}

# ============================================================================
# SUMMARY
# ============================================================================

print_header() {
    clear
    echo -e "${BOLD}${RED}"
    cat << "ASCII_ART"
    ╔════════════════════════════════════════════════════════════╗
    ║          AghaSeyedSetup Uninstaller v1.0                  ║
    ║                                                            ║
    ║            Removing personal dev setup...                 ║
    ╚════════════════════════════════════════════════════════════╝
ASCII_ART
    echo -e "${NC}"
}

print_summary() {
    echo
    echo -e "${RED}${BOLD}╔════════════════════════════════════════════════════════════╗${NC}"
    echo -e "${RED}${BOLD}║  Uninstallation Completed ✓                                ║${NC}"
    echo -e "${RED}${BOLD}╚════════════════════════════════════════════════════════════╝${NC}"
    echo
    
    echo -e "${BOLD}Items Removed:${NC}"
    echo "  ✓ NVM and Node.js"
    echo "  ✓ Starship"
    echo "  ✓ zoxide"
    echo "  ✓ Neovim AppImage"
    echo "  ✓ JetBrainsMono Nerd Font"
    echo "  ✓ Neovim configuration"
    echo "  ✓ Fish shell configuration"
    echo
    
    echo -e "${BOLD}Kept (useful tools):${NC}"
    echo "  • System packages: fish, eza, bat, ripgrep, fzf, etc."
    echo "  • Shell preference: You can manually change if needed"
    echo
    
    echo -e "${BOLD}Backups Created:${NC}"
    echo "  • Neovim config: ~/.config/nvim.removed-*"
    echo "  • Fish config: ~/.config/fish/config.fish.removed-*"
    echo
    
    if [[ "$DRY_RUN" == true ]]; then
        echo -e "${YELLOW}${BOLD}Note: This was a DRY-RUN. No changes were made.${NC}"
        echo
    fi
    
    echo -e "${BOLD}Manual cleanup (optional):${NC}"
    echo "  • Remove packages: ${CYAN}sudo apt remove PACKAGE_NAME${NC}"
    echo "  • Remove backups: ${CYAN}rm -rf ~/.config/nvim.removed-*${NC}"
    echo "  • Change shell: ${CYAN}chsh -s /bin/bash${NC}"
    echo
}

# ============================================================================
# CLI ARGUMENTS PARSING
# ============================================================================

parse_args() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --force)
                FORCE_REMOVE=true
                info "Force mode enabled (no prompts)"
                shift
                ;;
            --dry-run)
                DRY_RUN=true
                info "Running in DRY-RUN mode"
                shift
                ;;
            --restore)
                RESTORE_BACKUP=true
                info "Restore mode enabled"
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
    cat << 'HELP_TEXT'
AghaSeyedSetup Uninstaller v1.0

USAGE:
    ./uninstall.sh [OPTIONS]

OPTIONS:
    --force              Skip all confirmation prompts
    --dry-run            Show what would be removed without making changes
    --restore            Restore from backups instead of deleting
    --help               Show this help message

EXAMPLES:
    ./uninstall.sh                   # Interactive uninstall
    ./uninstall.sh --dry-run         # Preview removals
    ./uninstall.sh --force           # Non-interactive removal
    ./uninstall.sh --restore         # Restore from backups

NOTES:
    • Backups are created before removal
    • Useful system packages are kept (eza, bat, fish, etc.)
    • You can manually remove packages with: sudo apt remove PACKAGE
    • Configuration backups are saved with .removed-DATE suffix

For more information, visit: https://github.com/AghaSeyedSetup

HELP_TEXT
}

# ============================================================================
# MAIN UNINSTALL FLOW
# ============================================================================

main() {
    print_header
    
    check_root
    
    # Initialize
    mkdir -p "$(dirname "$LOG_FILE")"
    echo "AghaSeyedSetup Uninstaller v${SCRIPT_VERSION} - Started at $(date)" > "$LOG_FILE"
    
    echo -e "${BOLD}Uninstallation Sequence:${NC}"
    echo
    
    # Removal steps
    remove_nvm
    remove_starship
    remove_zoxide
    remove_neovim
    remove_nvim_config
    remove_fonts
    reset_fish_config
    remove_shell_change
    remove_packages
    
    # Summary
    print_summary
}

# ============================================================================
# ENTRY POINT
# ============================================================================

parse_args "$@"
main

