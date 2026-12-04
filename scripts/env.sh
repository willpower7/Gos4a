# Source this file before running repo, adevtool, kernel, or AOSP build commands:
#   source scripts/env.sh

REPO_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"

export PATH="$HOME/.local/bin:$HOME/.local/node24/bin:$PATH"

export USE_CCACHE=1
export CCACHE_EXEC="${CCACHE_EXEC:-/usr/bin/ccache}"
export CCACHE_DIR="$REPO_ROOT/ccache"
export CCACHE_MAXSIZE="${CCACHE_MAXSIZE:-30G}"

export GOS4A_ROOT="$REPO_ROOT"
