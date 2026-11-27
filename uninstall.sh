#!/usr/bin/env bash
# 安全卸载脚本：停止服务、清理本项目创建的 Bridge 运行配置与 LaunchAgent，默认完整保留用户科研文件与 CC Switch / Claude 数据。
set -euo pipefail

BRIDGE_LABEL="com.byok.claude-science-proxy"
DRY_RUN=0
REMOVE_APPS=0
ISOLATED_ROOT="${INSTALLER_ISOLATED_ROOT:-}"

usage() {
  cat <<'EOF'
Claude Science Easy Installer 卸载工具

用法:
  ./uninstall.sh [选项]

选项:
  --dry-run             仅列出将要停止的服务和移除的路径，不执行删除
  --remove-apps         同时移除 Claude Science.app、Claude Science API Bridge.app 与 CC Switch.app 应用本体
  --isolated-root DIR   仅在指定的测试沙盒根目录执行卸载演练
  -h, --help            显示帮助信息

默认保留项（绝不默认删除）:
  - 您的 Claude Science 科研工作区与产出文件 (~/.claude-science/workspaces, ~/.claude-science/artifacts)
  - CC Switch 数据库与其它工具配置 (~/.cc-switch, ~/.claude, Claude Desktop)
  - 系统代理、Clash、VPN、DNS、/etc/hosts、证书等网络配置
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --remove-apps)
      REMOVE_APPS=1
      shift
      ;;
    --isolated-root)
      if [[ $# -lt 2 || -z "${2:-}" ]]; then
        echo "[ERR ] --isolated-root 需要目录参数" >&2
        exit 2
      fi
      ISOLATED_ROOT="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "[ERR ] 未知参数: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

if [[ -n "$ISOLATED_ROOT" ]]; then
  TARGET_HOME="${ISOLATED_ROOT}/home"
  SYSTEM_APPS_DIR="${ISOLATED_ROOT}/Applications"
  ISOLATED_MODE=1
else
  TARGET_HOME="$HOME"
  SYSTEM_APPS_DIR="${INSTALLER_SYSTEM_APPS_DIR:-/Applications}"
  ISOLATED_MODE=0
fi

USER_APPS_DIR="${INSTALLER_USER_APPS_DIR:-${TARGET_HOME}/Applications}"
CLAUDE_SCIENCE_HOME="${TARGET_HOME}/.claude-science"
LAUNCH_AGENT_PLIST="${TARGET_HOME}/Library/LaunchAgents/${BRIDGE_LABEL}.plist"

TARGETS=(
  "$LAUNCH_AGENT_PLIST"
  "${CLAUDE_SCIENCE_HOME}/proxy"
  "${CLAUDE_SCIENCE_HOME}/proxy.pid"
  "${CLAUDE_SCIENCE_HOME}/.oauth-tokens/byok-user-000000000000000000.enc"
  "${USER_APPS_DIR}/Claude Science API Bridge.app"
)

if (( REMOVE_APPS == 1 )); then
  TARGETS+=(
    "${SYSTEM_APPS_DIR}/Claude Science.app"
    "${SYSTEM_APPS_DIR}/CC Switch.app"
  )
fi

printf '[INFO] 准备停止服务并清理安装器创建的组件（保留 %s/workspaces 与 artifacts 科研文件）...\n' "$CLAUDE_SCIENCE_HOME"
for p in "${TARGETS[@]}"; do
  if [[ -e "$p" || -L "$p" ]]; then
    printf '  - 待移除: %s\n' "$p"
  fi
done

if (( DRY_RUN == 1 )); then
  echo "[ OK ] [DRY-RUN] 预览完成，未执行任何停止或删除操作。"
  exit 0
fi

# 如果存在 daemon 原始备份，先还原再移除 proxy 目录
DAEMON_BIN="${CLAUDE_SCIENCE_HOME}/bin/claude-science"
if (( ISOLATED_MODE == 0 )); then
  pkill -f "${CLAUDE_SCIENCE_HOME}/bin/claude-science" >/dev/null 2>&1 || true
  launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENT_PLIST" >/dev/null 2>&1 || true
  launchctl remove "$BRIDGE_LABEL" >/dev/null 2>&1 || true
  launchctl unsetenv ANTHROPIC_BASE_URL >/dev/null 2>&1 || true
fi

if [[ -f "${DAEMON_BIN}.byok-auth-original" ]]; then
  cp -f "${DAEMON_BIN}.byok-auth-original" "$DAEMON_BIN"
  rm -f "${DAEMON_BIN}.byok-auth-original" "${DAEMON_BIN}.byok-model-original"
fi

for p in "${TARGETS[@]}"; do
  rm -rf "$p"
done

echo "[ OK ] 已停止 API Bridge 服务并清理安装器配置；您的科研文件与其它工具数据已完整保留。"
