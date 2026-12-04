export EDITOR="nvim"
export VISUAL="nvim"
export TERM=xterm-256color
export FZF_DEFAULT_OPTS="$FZF_DEFAULT_OPTS --layout=reverse --color=base16 --color=gutter:-1"
export DISABLE_UPDATE_PROMPT=true # disable oh-my-zsh update prompt
export CALIBRE_LIBRARY="$HOME/GDrive/AppSync/Calibre"
export KEYTIMEOUT=1 # for vi mode
export STARSHIP_LOG=error

# PATH
export PATH="$PATH:/usr/local/bin:/usr/local/go/bin:$HOME/.local/bin:$HOME/bin:$HOME/go/bin"

# Fedora flags
export LDFLAGS="-L/usr/local/opt/zlib/lib"
export CPPFLAGS="-I/usr/local/opt/zlib/include"
export PKG_CONFIG_PATH="/usr/local/opt/zlib/lib/pkgconfig"

# MATLAB (sometimes necessary for Linux)
# export LD_LIBRARY_PATH="usr/local/MATLAB/R2021a/bin/glnxa64/:$LD_LIBRARY_PATH"

# ZSH Plugins
export _Z_EXCLUDE_DIRS="$HOME/Videos"
typeset -ga ZSHZ_EXCLUDE_DIRS=("$HOME/Videos")

# CUDA
export PATH="$PATH:/usr/local/cuda/bin"
export LD_LIBRARY_PATH="/usr/local/cuda/lib64:$LD_LIBRARY_PATH"

export COOKIECUTTER_CONFIG=$HOME/dotfiles/.config/cookieconfig.yaml

# runai
export SUPPRESS_DEPRECATION_MESSAGE=true
