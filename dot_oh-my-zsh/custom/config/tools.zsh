bindkey '\el' autosuggest-accept

__conda_setup="$("$HOME/miniconda3/bin/conda" "shell.zsh" "hook" 2> /dev/null)"
if [[ $? -eq 0 ]]; then
  eval "$__conda_setup"
elif [[ -f "$HOME/miniconda3/etc/profile.d/conda.sh" ]]; then
  source "$HOME/miniconda3/etc/profile.d/conda.sh"
else
  export PATH="$HOME/miniconda3/bin:$PATH"
fi
unset __conda_setup

[[ -f "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"

if [[ -f "$HOME/tools/antlr-4.13.2-complete.jar" ]] || [[ -f "/usr/local/lib/antlr-4.13.2-complete.jar" ]]; then
  [[ -f "$HOME/tools/antlr-4.13.2-complete.jar" ]] && \
    export CLASSPATH=".:$HOME/tools/antlr-4.13.2-complete.jar:$CLASSPATH"

  [[ -f "/usr/local/lib/antlr-4.13.2-complete.jar" ]] && {
    alias antlr4='java -Xmx500M -cp "/usr/local/lib/antlr-4.13.2-complete.jar:$CLASSPATH" org.antlr.v4.Tool'
    alias grun='java -Xmx500M -cp "/usr/local/lib/antlr-4.13.2-complete.jar:$CLASSPATH" org.antlr.v4.gui.TestRig'
  }
fi

export NVM_DIR="$HOME/.nvm"
[[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh"
[[ -s "$NVM_DIR/bash_completion" ]] && source "$NVM_DIR/bash_completion"

nvm use default &> /dev/null || nvm use node &> /dev/null
conda activate base &> /dev/null

eval "$(zoxide init --cmd cd zsh)"

edge() {
  microsoft-edge \
    --force-device-scale-factor=1.75 \
    --window-size=1600,900 \
    "$@" >/dev/null 2>&1 &
}

edge-debug() {
  microsoft-edge \
    --remote-debugging-port=9222 \
    --force-device-scale-factor=1.75 \
    --window-size=1600,900 \
    "$@" >/dev/null 2>&1 &
}
