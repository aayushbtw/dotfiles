export XDG_CONFIG_HOME="$HOME/.config"
export ZDOTDIR="$XDG_CONFIG_HOME/zsh"
export HOMEBREW_NO_ENV_HINTS=1

# Nested shells and macOS's path_helper re-add entries; this drops the repeats.
typeset -U path fpath

# Fills Keychain-stored SSH passwords; other prompts fall back to the terminal. `prefer` is ignored without DISPLAY.
if [[ -x $HOME/.ssh/askpass-keychain ]]; then
  export SSH_ASKPASS="$HOME/.ssh/askpass-keychain" SSH_ASKPASS_REQUIRE=force
fi

# Vite+ bin (https://viteplus.dev)
. "$HOME/.config/vite-plus/env"

# Blood toolchain (https://blood-lang.org)
path=("$HOME/.blood/bin" $path)
