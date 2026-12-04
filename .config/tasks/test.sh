#!/usr/bin/env bash
#MISE description="Check Bash syntax"

set -euo pipefail

sh -n index.html
for script in setup.sh config.sh lib/*.sh .config/tasks/*.sh .github/workflows/scripts/*.sh; do
  bash -n "$script"
done
