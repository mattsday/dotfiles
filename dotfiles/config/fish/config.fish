# Homebrew setup (Apple Silicon and Intel macOS)
if test -x /opt/homebrew/bin/brew
    set -gx HOMEBREW_PREFIX /opt/homebrew
    set -gx HOMEBREW_CELLAR /opt/homebrew/Cellar
    set -gx HOMEBREW_REPOSITORY /opt/homebrew
else if test -x /usr/local/bin/brew; and test -d /usr/local/Homebrew
    set -gx HOMEBREW_PREFIX /usr/local
    set -gx HOMEBREW_CELLAR /usr/local/Cellar
    set -gx HOMEBREW_REPOSITORY /usr/local/Homebrew
end

if set -q HOMEBREW_PREFIX
    if not set -q MANPATH
        set -gx MANPATH ""
    end
    for p in "$HOMEBREW_PREFIX/sbin" "$HOMEBREW_PREFIX/bin" "$HOMEBREW_PREFIX/opt/gnu-getopt/bin"
        if test -d "$p"
            set -gx PATH "$p" $PATH
        end
    end
    if test -d "$HOMEBREW_PREFIX/share/man"
        set -gx MANPATH "$HOMEBREW_PREFIX/share/man" $MANPATH
    end
    for pkg in coreutils findutils ed libtool gnu-indent gnu-time gnu-which gpatch make gawk grep gnu-tar gnu-sed
        if test -d "$HOMEBREW_PREFIX/opt/$pkg/libexec/gnubin"
            set -gx PATH "$HOMEBREW_PREFIX/opt/$pkg/libexec/gnubin" $PATH
        end
        if test -d "$HOMEBREW_PREFIX/opt/$pkg/libexec/gnuman"
            set -gx MANPATH "$HOMEBREW_PREFIX/opt/$pkg/libexec/gnuman" $MANPATH
        end
    end
    for pkg in uutils-diffutils uutils-findutils uutils-coreutils
        if test -d "$HOMEBREW_PREFIX/opt/$pkg/libexec/uubin"
            set -gx PATH "$HOMEBREW_PREFIX/opt/$pkg/libexec/uubin" $PATH
        end
        if test -d "$HOMEBREW_PREFIX/opt/$pkg/libexec/uuman"
            set -gx MANPATH "$HOMEBREW_PREFIX/opt/$pkg/libexec/uuman" $MANPATH
        end
    end
end

# Load and update aliases
if test -e ~/.update_aliases
    ~/.update_aliases
end
if test -e ~/.fish_env-vars
    source ~/.fish_env-vars
end

if test -e ~/.fish_aliases
    source ~/.fish_aliases
end

# Useful functions
function f
    find . -iname "*$argv*"
end

function gf
    grep -Ri "$argv"
end

# Update
function update
    if test -x ~/.update
        ~/.update
    end
end

if test -d "$HOME/.local/bin"
    set -gx PATH "$HOME/.local/bin" $PATH
end

# Set colours
set -u fish_color_cwd cyan
set -u fish_color_user green
set -u fish_color_host yellow
set -u fish_color_autosuggestion 808080
set -u fish_color_comment 00ff5f
set -u fish_color_redirection afffff
