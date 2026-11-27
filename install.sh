#!/usr/bin/env bash
# 跨入口转发脚本：明确检查平台并委托给 install-macos.sh
set -euo pipefail

OS_NAME="${INSTALLER_OS_OVERRIDE:-$(uname -s)}"
if [[ "$OS_NAME" != "Darwin" ]]; then
  echo "[ERR ] 当前操作系统 (${OS_NAME}) 不受支持。本安装器仅支持 macOS 13.0+ (Apple Silicon arm64)。" >&2
  exit 1
fi

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
exec "${SCRIPT_DIR}/install-macos.sh" "$@"
