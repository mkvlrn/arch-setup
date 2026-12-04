#!/usr/bin/env bash
#MISE description="Format Bash scripts"

set -euo pipefail

mise exec -- shfmt -w -ln sh -i 2 index.html
mise exec -- shfmt -w -i 2 setup.sh config.sh lib/*.sh \
  .config/tasks/format.sh \
  .config/tasks/lint.sh \
  .config/tasks/test.sh \
  .github/workflows/scripts/test-vm.sh
