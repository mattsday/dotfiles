#!/bin/bash

if [[ -z "${DOTFILES_ROOT}" ]]; then
	if command -v dirname >/dev/null 2>&1 && command -v realpath >/dev/null 2>&1; then
		DOTFILES_ROOT="$(realpath "$(dirname "$0")")"
	elif command -v dirname >/dev/null 2>&1; then
		DOTFILES_ROOT="$(
			cd "$(dirname "$0")" || exit 1
			pwd
		)"
	else
		echo >&2 '[Error] cannot determine root (try running from working directory)'
		exit 1
	fi
fi

# Load common settings and functions
. "${DOTFILES_ROOT}/common.sh"

BREW_BIN=""

find_brew() {
	if [[ -x /opt/homebrew/bin/brew ]]; then
		echo "/opt/homebrew/bin/brew"
	elif [[ -x /usr/local/bin/brew ]]; then
		echo "/usr/local/bin/brew"
	elif command -v brew >/dev/null 2>&1; then
		command -v brew
	fi
}

install_xcode_clt() {
	if ! xcode-select -p >/dev/null 2>&1; then
		info "Installing Xcode Command Line Tools"
		xcode-select --install || warn "Xcode Command Line Tools installation returned non-zero (may already be in progress)"
	fi
}

install_homebrew() {
	info "Installing Homebrew"
	/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
}

configure_homebrew() {
	install_xcode_clt

	export HOMEBREW_NO_ANALYTICS=1

	BREW_BIN="$(find_brew)"
	if [[ -z "${BREW_BIN}" ]]; then
		install_homebrew
		BREW_BIN="$(find_brew)"
		if [[ -z "${BREW_BIN}" ]]; then
			fail "Could not install Homebrew - install manually from https://brew.sh"
			return 1
		fi
	fi

	# Load Homebrew environment for the rest of this script
	eval "$("${BREW_BIN}" shellenv bash)"

	info "Updating Homebrew"
	"${BREW_BIN}" update >/dev/null || warn "Homebrew update failed"

	# Formulae matching Linux workflow and GNU/uutils preferences
	local -a formulae=(
		# uutils & GNU replacements for macOS BSD tools
		uutils-coreutils
		uutils-findutils
		diffutils
		gnu-sed
		gnu-tar
		gawk
		grep
		gnu-which
		gnu-time
		make
		gpatch
		less
		gzip

		# Shells & terminal
		bash
		bash-completion@2
		zsh
		tmux

		# Networking, dev & utilities
		openssh
		git
		gh
		vim
		rsync
		wget
		gnupg
		jq
		htop
		watch
		shellcheck
		shfmt
		multimarkdown
		ffmpeg
		yt-dlp
		xz
		ripgrep
		fd
		bat
		fzf
		tree
	)

	local installed_formulae
	installed_formulae="$("${BREW_BIN}" list --formula -1)"

	local -a formulae_install=()
	local formula
	for formula in "${formulae[@]}"; do
		if ! grep -qxF "${formula}" <<<"${installed_formulae}"; then
			formulae_install+=("${formula}")
		fi
	done

	if ((${#formulae_install[@]} > 0)); then
		info "Installing Homebrew formulae:" "${formulae_install[@]}"
		HOMEBREW_NO_AUTO_UPDATE=1 "${BREW_BIN}" install "${formulae_install[@]}" || fail "Failed installing some Homebrew formulae"
	fi
}

configure_fonts() {
	# Install JetBrains Mono (prefer Homebrew cask on macOS; skip if already present)
	if [[ -f "${HOME}/Library/Fonts/JetBrainsMono-Regular.ttf" ]] || [[ -f "/Library/Fonts/JetBrainsMono-Regular.ttf" ]]; then
		return 0
	fi

	if [[ -n "${BREW_BIN}" ]]; then
		local installed_casks
		installed_casks="$("${BREW_BIN}" list --cask -1 2>/dev/null)"
		if ! grep -qxF "font-jetbrains-mono" <<<"${installed_casks}"; then
			info "Installing JetBrains Mono font"
			HOMEBREW_NO_AUTO_UPDATE=1 "${BREW_BIN}" install --cask font-jetbrains-mono || warn "Failed to install font-jetbrains-mono cask"
		fi
	elif [[ -f "${OS_BOOTSTRAP_ROOT}/jetbrains-mono-font.sh" ]]; then
		"${OS_BOOTSTRAP_ROOT}/jetbrains-mono-font.sh"
	fi
}

configure_sudo() {
	# Skip if running as root or sudo is disabled
	if [[ "${NO_SUDO}" = 1 ]] || [[ "${IS_ROOT}" = 1 ]]; then
		return 0
	fi
	if command -v id >/dev/null 2>&1 && [[ "$(id -u)" = 0 ]]; then
		return 0
	fi

	local username
	if [[ -n "${USER}" ]]; then
		username="${USER}"
	else
		username="$(id -un)"
	fi

	local sudoers_file="/etc/sudoers.d/nopasswd-${username}"
	# /etc/sudoers.d is 0750 on macOS, so test with sudo
	if sudo test ! -f "${sudoers_file}"; then
		info "Configuring passwordless sudo"
		local tmp_sudoers
		tmp_sudoers="$(mktemp)" || {
			warn "Could not create temporary file for sudoers"
			return 1
		}
		printf '%s ALL=(ALL:ALL) NOPASSWD: ALL\n' "${username}" >"${tmp_sudoers}"
		local visudo_bin="/usr/sbin/visudo"
		if [[ ! -x "${visudo_bin}" ]]; then
			visudo_bin="$(command -v visudo 2>/dev/null)"
		fi
		if [[ -n "${visudo_bin}" ]] && "${visudo_bin}" -cf "${tmp_sudoers}" >/dev/null 2>&1; then
			sudo install -o root -g wheel -m 0440 "${tmp_sudoers}" "${sudoers_file}" || warn "Failed to install ${sudoers_file}"
		else
			warn "Generated sudoers file failed visudo validation; skipping"
		fi
		rm -f "${tmp_sudoers}"
	fi
}

configure_zsh() {
	if command -v zsh >/dev/null 2>&1 && [[ -f "${OS_BOOTSTRAP_ROOT}/zsh.sh" ]]; then
		"${OS_BOOTSTRAP_ROOT}/zsh.sh"
	fi
}

main() {
	# Only run on macOS
	local os_name
	os_name="$(uname)"
	if [[ "${os_name}" != "Darwin" ]]; then
		error "Not macOS, stopping"
		exit 1
	fi

	configure_homebrew
	configure_fonts
	configure_sudo
	configure_zsh

	# Refresh aliases if run standalone (bootstrap.sh runs this at the end)
	if [[ -z "${_bootstrap_mattsday}" ]] && [[ -x "${HOME}/.update_aliases" ]]; then
		(
			if [[ -f "${HOME}/.env_common" ]]; then
				. "${HOME}/.env_common"
			fi
			"${HOME}/.update_aliases" force
		)
	fi
}

main
