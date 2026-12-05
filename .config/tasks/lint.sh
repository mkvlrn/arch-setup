#!/usr/bin/env bash
#MISE description="Run ShellCheck"

set -euo pipefail

mise exec -- shellcheck index.html setup.sh config.sh lib/*.sh .config/tasks/*.sh .github/workflows/scripts/*.sh "$@"
