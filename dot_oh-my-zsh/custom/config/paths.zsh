export PATH="$HOME/bin:$PATH"

[[ -d "$HOME/.duckdb/cli/latest" ]] && export PATH="$HOME/.duckdb/cli/latest:$PATH"

[[ -d /usr/local/texlive/2024/bin/x86_64-linux ]] && \
  export PATH="$PATH:/usr/local/texlive/2024/bin/x86_64-linux"

[[ -d /usr/local/cuda-12.4 ]] && \
  export PATH="$PATH:/usr/local/cuda-12.4/bin"

[[ -d "/usr/local/go/bin" ]] && export PATH="$PATH:/usr/local/go/bin"

[[ -d "$HOME/bin/x86_64-linux-musl-cross-gcc-9.4.0" ]] && \
  export PATH="$PATH:$HOME/bin/x86_64-linux-musl-cross-gcc-9.4.0/bin"

[[ -d "$HOME/bin/riscv64-linux-musl-cross-gcc-9.4.0" ]] && \
  export PATH="$PATH:$HOME/bin/riscv64-linux-musl-cross-gcc-9.4.0/bin"

[[ -d "$HOME/bin/loongarch64-cross-14.2.0" ]] && \
  export PATH="$PATH:$HOME/bin/loongarch64-cross-14.2.0/bin"

[[ -d "$HOME/tools/x86_64-linux-musl-cross" ]] && \
  export PATH="$HOME/tools/x86_64-linux-musl-cross/bin/:$PATH"
