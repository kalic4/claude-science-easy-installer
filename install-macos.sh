#!/usr/bin/env bash
# Claude Science + API Bridge + CC Switch (Claude Science 面板) macOS 一键安装器
# 独立安装器与初学者引导脚本 —— 不包含上游项目源码副本，不触碰系统网络/代理/证书配置，不在终端回显或收集 API Key。
set -euo pipefail

INSTALLER_VERSION="1.0.0"

# 组件版本与校验基准（与 versions/manifest.json 保持一致）
MIN_MACOS_MAJOR=13
MIN_CLAUDE_SCIENCE_VERSION="0.1.75"
CLAUDE_SCIENCE_PRODUCT_PAGE="https://claude.com/product/claude-science"
CLAUDE_SCIENCE_DMG_URL_ARM64="https://downloads.claude.ai/claude-science/latest/mac-arm64.dmg"
ANTHROPIC_TEAM_ID="Q6L2SF6YDW"

BRIDGE_TAG="v0.3.1"
BRIDGE_VERSION="0.3.1"
BRIDGE_DMG_URL="https://github.com/Jyx0208/claude-science-api-bridge/releases/download/${BRIDGE_TAG}/Claude.Science.API.Bridge.dmg"
BRIDGE_RELEASE_API_URL="https://api.github.com/repos/Jyx0208/claude-science-api-bridge/releases/tags/${BRIDGE_TAG}"
BRIDGE_EXPECTED_SHA256="b175527ee64057de27c72deca231b06e55d4bccd9ef1ca854d89b5984d7b7a52"
BRIDGE_MULTI_SLOT_PATCH_REL_PATH="patches/api-bridge-v0.3.1-multi-slots.patch"
BRIDGE_MULTI_SLOT_PATCH_SHA256="ca846b7977a1763325f1e4c02f53a3a04678ba2cb2b8ac0210135d9c75bb60da"
BRIDGE_PORT=9876
BRIDGE_LABEL="com.byok.claude-science-proxy"

CCSWITCH_TAG="v4.0.43"
CCSWITCH_VERSION="4.0.43"
CCSWITCH_TARGET_SCHEMA=28
CCSWITCH_OFFICIAL_DMG_URL="https://github.com/farion1231/cc-switch/releases/download/${CCSWITCH_TAG}/CC-Switch-${CCSWITCH_TAG}-macOS.dmg"
CCSWITCH_RELEASE_API_URL="https://api.github.com/repos/farion1231/cc-switch/releases/tags/${CCSWITCH_TAG}"
CCSWITCH_OFFICIAL_DMG_SHA256="c4c080ceb7ae771bc8ce17e78cf18071be16e26697a413bc1e29d681493f69be"
CCSWITCH_TEAM_ID="R8UR22V2F9"
CCSWITCH_SRC_TARBALL_URL="https://github.com/farion1231/cc-switch/archive/refs/tags/${CCSWITCH_TAG}.tar.gz"
CCSWITCH_SRC_TARBALL_SHA256="0eb797a51cd4de040572140c43316f78c8efc1bf3fe4e64f80595bd383fe546c"
COMPAT_PATCH_REL_PATH="patches/cc-switch-v4.0.43-claude-science.patch"
COMPAT_PATCH_SHA256="3d0b153d2b5b2d13c550d7326ef8cdf0bdfc14949fec13bd410c962bba9a3cec"

# 远端仓库 Raw 地址（供 curl | bash 单文件管道模式拉取小补丁与校验清单）
INSTALLER_REPO_OWNER="${INSTALLER_REPO_OWNER:-kalic4}"
INSTALLER_REPO_NAME="${INSTALLER_REPO_NAME:-claude-science-easy-installer}"
INSTALLER_REPO_BRANCH="${INSTALLER_REPO_BRANCH:-main}"
INSTALLER_RAW_BASE="${INSTALLER_RAW_BASE:-https://raw.githubusercontent.com/${INSTALLER_REPO_OWNER}/${INSTALLER_REPO_NAME}/${INSTALLER_REPO_BRANCH}}"

DRY_RUN=0
FRESH_MODE=0
VERIFY_ONLY=0
REPAIR_BRIDGE=0
SKIP_CCSWITCH_BUILD=0
ISOLATED_ROOT="${INSTALLER_ISOLATED_ROOT:-}"

usage() {
  cat <<'EOF'
Claude Science 一键安装器 (macOS Apple Silicon)

用法:
  ./install-macos.sh [选项]
  curl -fsSL https://raw.githubusercontent.com/<owner>/claude-science-easy-installer/main/install-macos.sh | bash
  curl -fsSL https://raw.githubusercontent.com/<owner>/claude-science-easy-installer/main/install-macos.sh | bash -s -- --repair-bridge

选项:
  --dry-run             只读预检模式：检查系统/架构、现有安装、数据库 schema 与下载计划，不修改任何文件
  --repair-bridge       快速修复并拉起本地 API Bridge (127.0.0.1:9876)，专治打不开 /dashboard 或拒绝连接
  --fresh               完整清理重装模式：先列出涉及路径与大小，经二次确认后清理旧配置并全新安装
  --verify-only         仅对当前本机已安装的组件做健康检查、签名核验、schema 与关联状态检查
  --skip-ccswitch-build 若本机已安装兼容版 CC Switch，跳过源码补丁重编译；若未安装则安全提示
  --isolated-root DIR   在独立沙盒根目录演练安装（仅供测试演练，不触碰日常目录与全局 LaunchAgent）
  -h, --help            显示本帮助说明

安全承诺:
  - 默认模式绝不删除现有配置、数据库或科研工作区文件。
  - 绝不在终端输入、回显或记录 API Key；API Key 仅由您在本机 Bridge 网页控制台填写。
  - 绝不修改 Clash、VPN、TUN、DNS、系统代理、/etc/hosts、系统证书或 443 端口。
  - 绝不将 Claude Science 配置写入 Claude Code 或 Claude Desktop。
EOF
}

log_info()  { printf '[INFO] %s\n' "$*"; }
log_ok()    { printf '[ OK ] %s\n' "$*"; }
log_warn()  { printf '[WARN] %s\n' "$*" >&2; }
log_error() { printf '[ERR ] %s\n' "$*" >&2; }

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --fresh)
      FRESH_MODE=1
      shift
      ;;
    --verify-only)
      VERIFY_ONLY=1
      shift
      ;;
    --repair-bridge)
      REPAIR_BRIDGE=1
      shift
      ;;
    --skip-ccswitch-build)
      SKIP_CCSWITCH_BUILD=1
      shift
      ;;
    --isolated-root)
      if [[ $# -lt 2 || -z "${2:-}" ]]; then
        log_error "--isolated-root 需要指定目录路径"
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
      log_error "未知参数: $1"
      usage >&2
      exit 2
      ;;
  esac
done

# 目录路径解析（支持测试隔离演练，不触碰日常目录）
if [[ -n "$ISOLATED_ROOT" ]]; then
  mkdir -p "$ISOLATED_ROOT/home" "$ISOLATED_ROOT/Applications"
  TARGET_HOME="$(cd "$ISOLATED_ROOT/home" && pwd)"
  SYSTEM_APPS_DIR="$(cd "$ISOLATED_ROOT/Applications" && pwd)"
  ISOLATED_MODE=1
else
  TARGET_HOME="$HOME"
  SYSTEM_APPS_DIR="${INSTALLER_SYSTEM_APPS_DIR:-/Applications}"
  ISOLATED_MODE=0
fi

USER_APPS_DIR="${INSTALLER_USER_APPS_DIR:-${TARGET_HOME}/Applications}"
CLAUDE_SCIENCE_APP="${SYSTEM_APPS_DIR}/Claude Science.app"
BRIDGE_APP="${USER_APPS_DIR}/Claude Science API Bridge.app"
CCSWITCH_APP="${SYSTEM_APPS_DIR}/CC Switch.app"

CLAUDE_SCIENCE_HOME="${TARGET_HOME}/.claude-science"
BRIDGE_RUNTIME_DIR="${CLAUDE_SCIENCE_HOME}/proxy"
CCSWITCH_HOME="${TARGET_HOME}/.cc-switch"
CCSWITCH_DB="${CCSWITCH_HOME}/cc-switch.db"
LAUNCH_AGENT_PLIST="${TARGET_HOME}/Library/LaunchAgents/${BRIDGE_LABEL}.plist"

SCRIPT_SOURCE="${BASH_SOURCE[0]:-}"
LOCAL_REPO_DIR=""
if [[ -n "$SCRIPT_SOURCE" && -f "$SCRIPT_SOURCE" ]]; then
  CANDIDATE_DIR="$(cd "$(dirname "$SCRIPT_SOURCE")" && pwd)"
  if [[ -f "${CANDIDATE_DIR}/versions/manifest.json" ]]; then
    LOCAL_REPO_DIR="$CANDIDATE_DIR"
  fi
fi

ALLOWED_URL_PREFIXES=(
  "https://claude.com/product/claude-science"
  "https://downloads.claude.ai/claude-science/"
  "https://github.com/Jyx0208/claude-science-api-bridge/releases/download/"
  "https://api.github.com/repos/Jyx0208/claude-science-api-bridge/releases"
  "https://github.com/farion1231/cc-switch/releases/download/"
  "https://github.com/farion1231/cc-switch/archive/refs/tags/"
  "https://api.github.com/repos/farion1231/cc-switch/releases"
  "${INSTALLER_RAW_BASE}/"
)

assert_allowed_url() {
  local url="$1"
  local prefix
  for prefix in "${ALLOWED_URL_PREFIXES[@]}"; do
    if [[ "$url" == "${prefix}"* ]]; then
      return 0
    fi
  done
  log_error "安全拦截：下载 URL 不在官方/上游白名单内: $url"
  exit 1
}

verify_file_sha256() {
  local file_path="$1"
  local expected_raw="$2"
  local expected="${expected_raw#sha256:}"
  expected="$(printf '%s' "$expected" | tr '[:upper:]' '[:lower:]')"
  local actual
  actual="$(shasum -a 256 "$file_path" | awk '{print $1}')"
  if [[ "$actual" != "$expected" ]]; then
    log_error "SHA-256 校验不通过: $file_path"
    log_error "  期望: $expected"
    log_error "  实际: $actual"
    rm -f "$file_path"
    exit 1
  fi
  log_ok "SHA-256 校验通过: $(basename "$file_path") (${actual:0:16}...)"
}

verify_app_codesign() {
  local app_path="$1"
  local expected_team="${2:-}"
  if ! codesign --verify --deep --strict "$app_path" >/dev/null 2>&1; then
    log_error "App 签名完整性校验失败: $app_path"
    exit 1
  fi
  if [[ -n "$expected_team" ]]; then
    local info
    info="$(codesign -dv --verbose=4 "$app_path" 2>&1 || true)"
    if ! printf '%s\n' "$info" | grep -q "TeamIdentifier=${expected_team}"; then
      log_error "App 签名开发者 TeamIdentifier 不匹配（期望 ${expected_team}）: $app_path"
      exit 1
    fi
  fi
}

check_platform_support() {
  local os_name="${INSTALLER_OS_OVERRIDE:-$(uname -s)}"
  if [[ "$os_name" != "Darwin" ]]; then
    log_error "不支持当前操作系统: ${os_name}。"
    log_error "本安装器仅支持 macOS 13.0+ (Apple Silicon arm64)，不宣称跨平台可用。"
    exit 1
  fi

  local macos_ver="${INSTALLER_MACOS_VER_OVERRIDE:-$(sw_vers -productVersion 2>/dev/null || echo "0.0")}"
  local macos_major="${macos_ver%%.*}"
  if [[ ! "$macos_major" =~ ^[0-9]+$ ]] || (( macos_major < MIN_MACOS_MAJOR )); then
    log_error "不支持当前 macOS 版本: ${macos_ver}（最低要求 macOS ${MIN_MACOS_MAJOR}.0 Ventura）。"
    exit 1
  fi

  local arch_name="${INSTALLER_ARCH_OVERRIDE:-$(uname -m)}"
  local rosetta="${INSTALLER_ROSETTA_OVERRIDE:-$(sysctl -n sysctl.proc_translated 2>/dev/null || echo "0")}"
  if [[ "$arch_name" == "x86_64" && "$rosetta" == "1" ]]; then
    log_error "检测到您正在 Apple Silicon Mac 的 Rosetta 2 (x86_64) 转译终端中运行脚本。"
    log_error "请改用原生 arm64 模式运行: arch -arm64 bash install-macos.sh"
    exit 1
  fi

  if [[ "$arch_name" != "arm64" ]]; then
    log_error "当前 CPU 架构 (${arch_name}) 暂未纳入可靠支持范围。"
    if [[ "$arch_name" == "x86_64" ]]; then
      log_error "说明：虽然 Anthropic 提供了 Intel DMG，但本地 daemon 补丁与 CC Switch v4.0.43 构建仅在 Apple Silicon (arm64) 真机完成验证；为避免破坏您的环境，安装器默认拒绝在 Intel Mac 上自动执行。"
    fi
    exit 1
  fi

  log_ok "系统环境检查通过: macOS ${macos_ver} (${arch_name})"
}

check_ccswitch_schema_safety() {
  if [[ ! -f "$CCSWITCH_DB" ]]; then
    log_info "未检测到既有 CC Switch 数据库，将在首次启动时按最新 schema (${CCSWITCH_TARGET_SCHEMA}) 初始化。"
    return 0
  fi

  if ! command -v sqlite3 >/dev/null 2>&1; then
    log_error "存在 CC Switch 数据库 (${CCSWITCH_DB}) 但缺少 sqlite3，无法核对 schema 版本，安全停止。"
    exit 1
  fi

  local db_ver
  db_ver="$(sqlite3 "$CCSWITCH_DB" "PRAGMA user_version;" 2>/dev/null | tr -d '[:space:]' || true)"
  if [[ ! "$db_ver" =~ ^[0-9]+$ ]]; then
    log_error "无法解析 CC Switch 数据库版本 (${CCSWITCH_DB})，拒绝继续操作以保护数据安全。"
    exit 1
  fi

  if (( db_ver > CCSWITCH_TARGET_SCHEMA )); then
    log_error "检测到 CC Switch 数据库 schema 不兼容！"
    log_error "  本机数据库版本: user_version = ${db_ver} (${CCSWITCH_DB})"
    log_error "  本安装器目标 CC Switch (${CCSWITCH_TAG}) 支持上限: SCHEMA_VERSION = ${CCSWITCH_TARGET_SCHEMA}"
    log_error "安全策略禁止通过降级 CC Switch 覆盖或损坏更高版本的数据库，已安全中止。"
    log_error "提示：若只需安装或修复 Claude Science + API Bridge（保留现有新版 CC Switch 不动），请追加 --skip-ccswitch-build 或 --repair-bridge 运行。"
    exit 1
  fi

  log_ok "CC Switch 数据库 schema 兼容性检查通过: 当前 user_version=${db_ver} <= 目标 SCHEMA_VERSION=${CCSWITCH_TARGET_SCHEMA}"
}

app_has_claude_science_panel() {
  local app_dir="$1"
  local bin_path="${app_dir}/Contents/MacOS/cc-switch"
  [[ -f "$bin_path" ]] && grep -a -q "claude-science" "$bin_path" 2>/dev/null
}

detect_existing_state() {
  log_info "检查当前安装状态 (目标主目录: ${TARGET_HOME}):"
  if [[ -d "$CLAUDE_SCIENCE_APP" ]]; then
    local cs_ver
    cs_ver="$(defaults read "${CLAUDE_SCIENCE_APP}/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "unknown")"
    log_info "  - Claude Science.app: 已安装 (v${cs_ver}) -> ${CLAUDE_SCIENCE_APP}"
  else
    log_info "  - Claude Science.app: 未安装"
  fi

  if [[ -d "$BRIDGE_APP" || -f "${BRIDGE_RUNTIME_DIR}/proxy.py" ]]; then
    local br_ver="unknown"
    [[ -f "${BRIDGE_RUNTIME_DIR}/VERSION" ]] && br_ver="$(tr -d '[:space:]' < "${BRIDGE_RUNTIME_DIR}/VERSION")"
    log_info "  - Claude Science API Bridge: 已存在 (v${br_ver}) -> ${BRIDGE_APP}"
  else
    log_info "  - Claude Science API Bridge: 未安装"
  fi

  if [[ -d "$CCSWITCH_APP" ]]; then
    local cc_ver panel_flag="否"
    cc_ver="$(defaults read "${CCSWITCH_APP}/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "unknown")"
    if app_has_claude_science_panel "$CCSWITCH_APP"; then
      panel_flag="是"
    fi
    log_info "  - CC Switch.app: 已安装 (v${cc_ver}, 支持 Claude Science 面板: ${panel_flag}) -> ${CCSWITCH_APP}"
  else
    log_info "  - CC Switch.app: 未安装"
  fi
}

run_fresh_cleanup() {
  local candidates=(
    "$CLAUDE_SCIENCE_APP"
    "$BRIDGE_APP"
    "$CCSWITCH_APP"
    "${BRIDGE_RUNTIME_DIR}"
    "${CLAUDE_SCIENCE_HOME}/.oauth-tokens"
    "${CLAUDE_SCIENCE_HOME}/logs"
    "${CLAUDE_SCIENCE_HOME}/ccswitch-backups"
    "${CCSWITCH_HOME}"
    "${TARGET_HOME}/Library/Application Support/com.ccswitch.desktop"
    "${TARGET_HOME}/Library/Caches/com.ccswitch.desktop"
    "${TARGET_HOME}/Library/WebKit/com.ccswitch.desktop"
    "${LAUNCH_AGENT_PLIST}"
  )

  local existing=()
  local item
  for item in "${candidates[@]}"; do
    if [[ -e "$item" || -L "$item" ]]; then
      existing+=("$item")
    fi
  done

  log_warn "您启用了 --fresh 完整重装模式。"
  log_info "注意：用户科研目录 (${CLAUDE_SCIENCE_HOME}/workspaces 与 artifacts)、Claude Code (~/.claude) 与 Claude Desktop 均不在清理范围内。"

  if [[ ${#existing[@]} -eq 0 ]]; then
    log_info "当前没有需要清理的旧路径。"
    return 0
  fi

  printf '\n将要清理以下专属路径及大小：\n'
  for item in "${existing[@]}"; do
    local sz
    sz="$(du -sh "$item" 2>/dev/null | awk '{print $1}' || echo "0B")"
    printf '  [%s]\t%s\n' "$sz" "$item"
  done
  printf '\n'

  if (( DRY_RUN == 1 )); then
    log_info "[DRY-RUN] 跳过 --fresh 确认与删除操作。"
    return 0
  fi

  local answer="${INSTALLER_CONFIRM_FRESH:-}"
  if [[ -z "$answer" ]]; then
    if [[ ! -r /dev/tty ]]; then
      log_error "--fresh 模式需要交互确认，但当前无法读取 /dev/tty；为安全起见已取消清理。"
      exit 1
    fi
    printf '请输入大写的 FRESH 以确认删除上述路径并继续重装（输入其他任意内容取消）: ' >/dev/tty
    read -r answer </dev/tty || answer=""
  fi

  if [[ "$answer" != "FRESH" ]]; then
    log_warn "未确认 FRESH，已安全取消清理与安装，未改动任何文件。"
    exit 0
  fi

  if (( ISOLATED_MODE == 0 )); then
    osascript -e 'tell application "Claude Science" to quit' >/dev/null 2>&1 || true
    osascript -e 'tell application "CC Switch" to quit' >/dev/null 2>&1 || true
    pkill -f "${CLAUDE_SCIENCE_HOME}/bin/claude-science" >/dev/null 2>&1 || true
    launchctl bootout "gui/$(id -u)" "$LAUNCH_AGENT_PLIST" >/dev/null 2>&1 || true
    launchctl remove "$BRIDGE_LABEL" >/dev/null 2>&1 || true
    launchctl unsetenv ANTHROPIC_BASE_URL >/dev/null 2>&1 || true
  fi

  for item in "${existing[@]}"; do
    rm -rf "$item"
  done
  log_ok "已完成旧配置与组件清理。"
}

download_checked() {
  local url="$1"
  local dest="$2"
  local expected_sha="${3:-}"
  assert_allowed_url "$url"
  log_info "下载: $url"
  curl -fL --retry 3 --connect-timeout 20 "$url" -o "$dest"
  if [[ -n "$expected_sha" ]]; then
    verify_file_sha256 "$dest" "$expected_sha"
  fi
}

find_working_python3() {
  local candidate resolved
  for candidate in \
    /opt/homebrew/bin/python3 \
    /usr/local/bin/python3 \
    /opt/miniconda3/bin/python3 \
    "$HOME/miniconda3/bin/python3" \
    "$HOME/anaconda3/bin/python3" \
    /Library/Frameworks/Python.framework/Versions/Current/bin/python3 \
    /usr/bin/python3 \
    python3; do
    command -v "$candidate" >/dev/null 2>&1 || continue
    resolved="$(command -v "$candidate")"
    if [[ "$resolved" == "/usr/bin/python3" ]] && ! xcode-select -p >/dev/null 2>&1; then
      continue
    fi
    if "$resolved" -c 'import sys; raise SystemExit(0 if sys.version_info >= (3, 9) else 1)' >/dev/null 2>&1; then
      printf '%s\n' "$resolved"
      return 0
    fi
  done
  return 1
}

ensure_python3_ready() {
  local py_bin=""
  if py_bin="$(find_working_python3)"; then
    export PYTHON="$py_bin"
    log_ok "检测到可用 Python 环境: ${py_bin}"
    return 0
  fi
  log_error "未检测到可用的 Python 3.9+ 运行环境（macOS 首次使用需先安装 Apple 命令行开发者工具）。"
  log_error "请先在终端运行以下命令并在弹窗中点击「安装」，安装完成后再重新执行本脚本："
  log_error "  xcode-select --install"
  exit 1
}

fetch_github_asset_digest() {
  local api_url="$1"
  local asset_name="$2"
  local fallback_sha="$3"
  assert_allowed_url "$api_url"
  local py_bin=""
  if ! py_bin="$(find_working_python3)"; then
    printf '%s\n' "$fallback_sha"
    return 0
  fi
  local live_sha=""
  live_sha="$(curl -fsSL "$api_url" 2>/dev/null | "$py_bin" -c '
import json, sys
asset_name = sys.argv[1]
data = json.load(sys.stdin)
for a in data.get("assets", []):
    if a.get("name") == asset_name and a.get("digest"):
        print(str(a["digest"]).removeprefix("sha256:"))
        break
' "$asset_name" 2>/dev/null || true)"
  if [[ "$live_sha" =~ ^[0-9a-f]{64}$ ]]; then
    printf '%s\n' "$live_sha"
  else
    printf '%s\n' "$fallback_sha"
  fi
}

version_is_older_than() {
  local cur="$1"
  local min="$2"
  local py_bin
  py_bin="$(find_working_python3 || echo "python3")"
  "$py_bin" -c '
import re, sys
def parse(v):
    nums = [int(x) for x in re.findall(r"\d+", str(v))[:4]]
    return tuple(nums + [0] * (4 - len(nums)))
raise SystemExit(0 if parse(sys.argv[1]) < parse(sys.argv[2]) else 1)
' "$cur" "$min" 2>/dev/null
}

install_claude_science() {
  local work_dir="$1"
  if [[ -d "$CLAUDE_SCIENCE_APP" ]] && (( FRESH_MODE == 0 )); then
    local cur_cs_ver
    cur_cs_ver="$(defaults read "${CLAUDE_SCIENCE_APP}/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "0.0.0")"
    if version_is_older_than "$cur_cs_ver" "$MIN_CLAUDE_SCIENCE_VERSION"; then
      log_info "检测到本机 Claude Science 版本过旧 (v${cur_cs_ver} < v${MIN_CLAUDE_SCIENCE_VERSION})，将自动升级至官方最新版（保留全部工作区数据）..."
    else
      verify_app_codesign "$CLAUDE_SCIENCE_APP" "$ANTHROPIC_TEAM_ID"
      log_ok "复用已安装且官方签名有效的 Claude Science.app (v${cur_cs_ver})"
      return 0
    fi
  fi

  assert_allowed_url "$CLAUDE_SCIENCE_PRODUCT_PAGE"
  log_info "核验 Anthropic 官方产品页下载链接..."
  local page_html=""
  page_html="$(curl -fsSL "$CLAUDE_SCIENCE_PRODUCT_PAGE" 2>/dev/null || true)"
  if ! grep -q "$CLAUDE_SCIENCE_DMG_URL_ARM64" <<<"$page_html"; then
    log_warn "无法从产品页静态文本匹配下载链接，将继续校验安装包里的 Anthropic 官方公证签名。"
  fi

  local dmg="${work_dir}/Claude-Science-mac-arm64.dmg"
  download_checked "$CLAUDE_SCIENCE_DMG_URL_ARM64" "$dmg"

  local mnt="${work_dir}/mnt-cs"
  mkdir -p "$mnt" "$SYSTEM_APPS_DIR"
  hdiutil attach "$dmg" -mountpoint "$mnt" -nobrowse -readonly -quiet
  trap 'hdiutil detach "'"$mnt"'" -quiet >/dev/null 2>&1 || true' RETURN

  verify_app_codesign "${mnt}/Claude Science.app" "$ANTHROPIC_TEAM_ID"
  rm -rf "$CLAUDE_SCIENCE_APP"
  ditto "${mnt}/Claude Science.app" "$CLAUDE_SCIENCE_APP"
  xattr -dr com.apple.quarantine "$CLAUDE_SCIENCE_APP" 2>/dev/null || true
  hdiutil detach "$mnt" -quiet >/dev/null 2>&1 || true
  trap - RETURN

  verify_app_codesign "$CLAUDE_SCIENCE_APP" "$ANTHROPIC_TEAM_ID"
  # 清理旧版本遗留的 daemon 备份，避免跨版本升级后旧二进制导致 status 9 (SIGKILL)
  rm -f "${CLAUDE_SCIENCE_HOME}/bin/claude-science" \
        "${CLAUDE_SCIENCE_HOME}/bin/claude-science.byok-auth-original" \
        "${CLAUDE_SCIENCE_HOME}/bin/claude-science.byok-model-original"
  local ver
  ver="$(defaults read "${CLAUDE_SCIENCE_APP}/Contents/Info" CFBundleShortVersionString)"
  log_ok "Claude Science v${ver} 安装并完成 Anthropic 签名校验: ${CLAUDE_SCIENCE_APP}"
}

obtain_bridge_patch() {
  local work_dir="$1"
  local patch_dest="$2"
  if [[ -n "$LOCAL_REPO_DIR" && -f "${LOCAL_REPO_DIR}/${BRIDGE_MULTI_SLOT_PATCH_REL_PATH}" ]]; then
    cp "${LOCAL_REPO_DIR}/${BRIDGE_MULTI_SLOT_PATCH_REL_PATH}" "$patch_dest"
    verify_file_sha256 "$patch_dest" "$BRIDGE_MULTI_SLOT_PATCH_SHA256"
  else
    download_checked "${INSTALLER_RAW_BASE}/${BRIDGE_MULTI_SLOT_PATCH_REL_PATH}" "$patch_dest" "$BRIDGE_MULTI_SLOT_PATCH_SHA256"
  fi
}

install_api_bridge() {
  local work_dir="$1"
  local sha
  sha="$(fetch_github_asset_digest "$BRIDGE_RELEASE_API_URL" "Claude.Science.API.Bridge.dmg" "$BRIDGE_EXPECTED_SHA256")"
  local bridge_patch="${work_dir}/api-bridge-multi-slots.patch"
  obtain_bridge_patch "$work_dir" "$bridge_patch"

  local dmg="${work_dir}/Claude.Science.API.Bridge.dmg"
  download_checked "$BRIDGE_DMG_URL" "$dmg" "$sha"

  local mnt="${work_dir}/mnt-bridge"
  mkdir -p "$mnt" "$USER_APPS_DIR"
  hdiutil attach "$dmg" -mountpoint "$mnt" -nobrowse -readonly -quiet
  trap 'hdiutil detach "'"$mnt"'" -quiet >/dev/null 2>&1 || true' RETURN

  verify_app_codesign "${mnt}/Claude Science API Bridge.app"
  rm -rf "$BRIDGE_APP"
  ditto "${mnt}/Claude Science API Bridge.app" "$BRIDGE_APP"
  xattr -dr com.apple.quarantine "$BRIDGE_APP" 2>/dev/null || true
  hdiutil detach "$mnt" -quiet >/dev/null 2>&1 || true
  trap - RETURN

  # 套用版本化 10 槽位菜单与名称过滤兼容补丁并重签 App 包
  patch -d "${BRIDGE_APP}/Contents/Resources/proxy" -p1 --forward < "$bridge_patch" >/dev/null
  codesign --force --deep --sign - "$BRIDGE_APP"
  verify_app_codesign "$BRIDGE_APP"

  mkdir -p "$BRIDGE_RUNTIME_DIR" "${CLAUDE_SCIENCE_HOME}/logs"
  # 同步运行文件，绝不覆盖用户已有的 config.json 或证书
  /usr/bin/rsync -a \
    --exclude config.json \
    --exclude certs \
    --exclude .env \
    --exclude .git \
    --exclude .venv \
    --exclude __pycache__ \
    --exclude .daemon-model-patch.json \
    "${BRIDGE_APP}/Contents/Resources/proxy/" "$BRIDGE_RUNTIME_DIR/"

  if [[ ! -f "${BRIDGE_RUNTIME_DIR}/config.json" ]]; then
    cp "${BRIDGE_RUNTIME_DIR}/config.example.json" "${BRIDGE_RUNTIME_DIR}/config.json"
    chmod 600 "${BRIDGE_RUNTIME_DIR}/config.json"
  fi

  log_ok "API Bridge v${BRIDGE_VERSION}（含 10 槽位菜单扩展）已安装至 ${BRIDGE_APP}（现有配置已安全保留）"
}

find_node_bin_dir() {
  if command -v node >/dev/null 2>&1; then
    dirname "$(command -v node)"
    return 0
  fi
  local candidate
  for candidate in \
    "/opt/homebrew/bin" \
    "/usr/local/bin" \
    "$HOME/.nvm/versions/node/"*/bin \
    "$HOME/.workbuddy-ai/binaries/node/versions/"*/bin; do
    if [[ -x "${candidate}/node" ]]; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done
  return 1
}

ensure_build_toolchains() {
  local helper_bin="$1"
  mkdir -p "$helper_bin"

  local node_dir=""
  if ! node_dir="$(find_node_bin_dir)"; then
    if command -v brew >/dev/null 2>&1; then
      log_info "未检测到 Node.js，正通过 Homebrew 安装 node..."
      brew install node || return 1
      node_dir="$(dirname "$(command -v node)")"
    else
      log_warn "未检测到 Homebrew / Node.js，跳过可选的 CC Switch 本地源码构建（不影响 Claude Science 与 API Bridge 正常使用）。"
      return 1
    fi
  fi
  export PATH="${helper_bin}:${node_dir}:$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

  if ! command -v pnpm >/dev/null 2>&1; then
    if [[ -x "${node_dir}/corepack" ]]; then
      cat > "${helper_bin}/pnpm" <<WRAP
#!/usr/bin/env bash
COREPACK_ENABLE_DOWNLOAD_PROMPT=0 exec "${node_dir}/corepack" pnpm "\$@"
WRAP
      chmod +x "${helper_bin}/pnpm"
    else
      log_warn "未找到 pnpm 或 corepack，跳过可选的 CC Switch 本地源码构建。"
      return 1
    fi
  fi

  if ! command -v cargo >/dev/null 2>&1; then
    if command -v brew >/dev/null 2>&1; then
      log_info "未检测到 Rust/cargo，正通过 Homebrew 安装 rust..."
      brew install rust || return 1
    else
      log_warn "未检测到 Rust 工具链 (cargo)，跳过可选的 CC Switch 本地源码构建（Claude Science + API Bridge 已就绪可直接通过网页控制台使用）。"
      return 1
    fi
  fi
  return 0
}

obtain_compat_patch() {
  local work_dir="$1"
  local patch_dest="$2"
  if [[ -n "$LOCAL_REPO_DIR" && -f "${LOCAL_REPO_DIR}/${COMPAT_PATCH_REL_PATH}" ]]; then
    cp "${LOCAL_REPO_DIR}/${COMPAT_PATCH_REL_PATH}" "$patch_dest"
    verify_file_sha256 "$patch_dest" "$COMPAT_PATCH_SHA256"
  else
    download_checked "${INSTALLER_RAW_BASE}/${COMPAT_PATCH_REL_PATH}" "$patch_dest" "$COMPAT_PATCH_SHA256"
  fi
}

install_ccswitch() {
  local work_dir="$1"

  # 若本机已有兼容版且 schema 匹配、版本 >= 目标版本，默认直接复用
  if [[ -d "$CCSWITCH_APP" ]] && (( FRESH_MODE == 0 )); then
    local cur_ver
    cur_ver="$(defaults read "${CCSWITCH_APP}/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "0.0.0")"
    if [[ "$cur_ver" == "$CCSWITCH_VERSION" ]] && app_has_claude_science_panel "$CCSWITCH_APP"; then
      verify_app_codesign "$CCSWITCH_APP"
      log_ok "复用已安装的兼容版 CC Switch v${cur_ver}（含 Claude Science 独立面板）"
      return 0
    fi
  fi

  # 1. 下载并核对官方 Release DMG
  local dmg_sha
  dmg_sha="$(fetch_github_asset_digest "$CCSWITCH_RELEASE_API_URL" "CC-Switch-${CCSWITCH_TAG}-macOS.dmg" "$CCSWITCH_OFFICIAL_DMG_SHA256")"
  local official_dmg="${work_dir}/CC-Switch-${CCSWITCH_TAG}-macOS.dmg"
  download_checked "$CCSWITCH_OFFICIAL_DMG_URL" "$official_dmg" "$dmg_sha"

  local mnt="${work_dir}/mnt-ccswitch"
  mkdir -p "$mnt" "$SYSTEM_APPS_DIR"
  hdiutil attach "$official_dmg" -mountpoint "$mnt" -nobrowse -readonly -quiet
  trap 'hdiutil detach "'"$mnt"'" -quiet >/dev/null 2>&1 || true' RETURN

  verify_app_codesign "${mnt}/CC Switch.app" "$CCSWITCH_TEAM_ID"

  if app_has_claude_science_panel "${mnt}/CC Switch.app"; then
    log_ok "官方 CC Switch ${CCSWITCH_TAG} 已原生内置 Claude Science 面板，直接安装官方公证版！"
    rm -rf "$CCSWITCH_APP"
    ditto "${mnt}/CC Switch.app" "$CCSWITCH_APP"
    xattr -dr com.apple.quarantine "$CCSWITCH_APP" 2>/dev/null || true
    hdiutil detach "$mnt" -quiet >/dev/null 2>&1 || true
    trap - RETURN
    return 0
  fi

  hdiutil detach "$mnt" -quiet >/dev/null 2>&1 || true
  trap - RETURN

  if (( SKIP_CCSWITCH_BUILD == 1 )); then
    log_warn "官方 CC Switch ${CCSWITCH_TAG} 暂未内置 Claude Science 面板，且指定了 --skip-ccswitch-build，跳过源码构建。"
    return 0
  fi

  log_info "官方 CC Switch ${CCSWITCH_TAG} 尚未内置 Claude Science 面板；尝试从官方对应 tag (${CCSWITCH_TAG}) 源码套用最小版本化补丁在本地构建。"
  if ! ensure_build_toolchains "${work_dir}/helper-bin"; then
    log_warn "本机暂未安装完整编译工具链（Homebrew / Node.js / Rust），已跳过可选组件 CC Switch 构建。"
    log_info "核心服务 Claude Science + API Bridge (http://127.0.0.1:${BRIDGE_PORT}/dashboard) 不依赖 CC Switch，可直接正常使用！"
    return 0
  fi

  local patch_file="${work_dir}/cc-switch-compat.patch"
  obtain_compat_patch "$work_dir" "$patch_file"
  local src_tar="${work_dir}/cc-switch-${CCSWITCH_TAG}.tar.gz"
  download_checked "$CCSWITCH_SRC_TARBALL_URL" "$src_tar" "$CCSWITCH_SRC_TARBALL_SHA256"

  local build_root="${work_dir}/src-build"
  mkdir -p "$build_root"
  tar -xzf "$src_tar" -C "$build_root"
  local src_dir="${build_root}/cc-switch-${CCSWITCH_VERSION}"

  if ! (
    cd "$src_dir"
    git apply --check "$patch_file"
    git apply "$patch_file"
    COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install --frozen-lockfile
    ./node_modules/.bin/tsc --noEmit
    pnpm tauri build --bundles app -c '{"bundle":{"createUpdaterArtifacts":false}}'
  ); then
    log_warn "CC Switch 本地源码编译未成功，已跳过（不影响已启动的 Claude Science 与 API Bridge 控制台）。"
    return 0
  fi

  local built_app="${src_dir}/src-tauri/target/release/bundle/macos/CC Switch.app"
  if [[ ! -d "$built_app" ]]; then
    log_error "CC Switch 本地构建未产出 App 包: $built_app"
    exit 1
  fi

  rm -rf "$CCSWITCH_APP"
  ditto "$built_app" "$CCSWITCH_APP"
  xattr -dr com.apple.quarantine "$CCSWITCH_APP" 2>/dev/null || true
  codesign --force --deep --sign - "$CCSWITCH_APP"
  verify_app_codesign "$CCSWITCH_APP"
  log_ok "兼容版 CC Switch v${CCSWITCH_VERSION} (SCHEMA_VERSION=${CCSWITCH_TARGET_SCHEMA}) 构建并安装完成: ${CCSWITCH_APP}"
}

start_core_bridge_service() {
  if (( ISOLATED_MODE == 1 )); then
    return 0
  fi

  if [[ -d "$CLAUDE_SCIENCE_APP" && ! -f "${CLAUDE_SCIENCE_HOME}/encryption.key" ]]; then
    log_info "首次初始化 Claude Science 运行目录..."
    open -g -a "$CLAUDE_SCIENCE_APP" || true
    local waited=0
    while [[ ! -f "${CLAUDE_SCIENCE_HOME}/encryption.key" && $waited -lt 15 ]]; do
      sleep 1
      waited=$((waited + 1))
    done
  fi

  # 在对用户目录 daemon 复制件打补丁前先优雅退出，避免 arm64 内核签名页缓存冲突 (SIGKILL)
  osascript -e 'tell application "Claude Science" to quit' >/dev/null 2>&1 || true
  pkill -f "${CLAUDE_SCIENCE_HOME}/bin/claude-science" >/dev/null 2>&1 || true
  sleep 1

  log_info "配置并启动 API Bridge 本地服务 (127.0.0.1:${BRIDGE_PORT})..."
  local install_rc=0
  (
    cd "$BRIDGE_RUNTIME_DIR"
    ./scripts/install-safe.sh
  ) || install_rc=$?
  if (( install_rc != 0 )); then
    log_warn "install-safe.sh 返回非零状态码 (${install_rc})，将继续执行本地健康探测与日志诊断..."
  fi

  # 轮询等待冷启动健康检查（强制绕过任何终端代理环境变量）
  local health_ok=0
  for _ in $(seq 1 15); do
    if curl --noproxy '*' -fsS "http://127.0.0.1:${BRIDGE_PORT}/health" >/dev/null 2>&1; then
      health_ok=1
      break
    fi
    sleep 1
  done
  if (( health_ok == 0 )); then
    log_error "API Bridge 未能在 15 秒内通过 http://127.0.0.1:${BRIDGE_PORT}/health 响应！"
    if [[ -f "${CLAUDE_SCIENCE_HOME}/logs/proxy-error.log" ]]; then
      log_error "最近错误日志 (${CLAUDE_SCIENCE_HOME}/logs/proxy-error.log):"
      tail -n 25 "${CLAUDE_SCIENCE_HOME}/logs/proxy-error.log" >&2 || true
    fi
    exit 1
  fi
  log_ok "API Bridge 健康检查通过: http://127.0.0.1:${BRIDGE_PORT}/health"
  open "http://127.0.0.1:${BRIDGE_PORT}/dashboard" >/dev/null 2>&1 || true
}

link_ccswitch_and_open_apps() {
  if (( ISOLATED_MODE == 1 )); then
    log_info "[隔离演练模式] 跳过全局 LaunchAgent 注册与真实桌面 App 唤起，初始化隔离 SQLite 数据库以验证关联..."
    mkdir -p "$CCSWITCH_HOME"
    sqlite3 "$CCSWITCH_DB" "PRAGMA user_version = ${CCSWITCH_TARGET_SCHEMA};
      CREATE TABLE IF NOT EXISTS providers (
        id TEXT NOT NULL, app_type TEXT NOT NULL, name TEXT NOT NULL, settings_config TEXT NOT NULL,
        website_url TEXT, category TEXT, created_at INTEGER, sort_index INTEGER, notes TEXT,
        icon TEXT, icon_color TEXT, meta TEXT NOT NULL DEFAULT '{}',
        is_current BOOLEAN NOT NULL DEFAULT 0, in_failover_queue BOOLEAN NOT NULL DEFAULT 0,
        cost_multiplier TEXT NOT NULL DEFAULT '1.0', limit_daily_usd TEXT, limit_monthly_usd TEXT,
        provider_type TEXT, PRIMARY KEY (id, app_type)
      );
      CREATE TABLE IF NOT EXISTS provider_endpoints (
        id INTEGER PRIMARY KEY AUTOINCREMENT, provider_id TEXT NOT NULL, app_type TEXT NOT NULL,
        url TEXT NOT NULL, added_at INTEGER
      );"
    HOME="$TARGET_HOME" "${PYTHON:-python3}" "${BRIDGE_RUNTIME_DIR}/scripts/integrate-ccswitch.py" --activate --no-backup
    log_ok "[隔离演练模式] CC Switch (app_type=claude-science) 关联验证通过: ${CCSWITCH_DB}"
    return 0
  fi

  if [[ -d "$CCSWITCH_APP" ]] && app_has_claude_science_panel "$CCSWITCH_APP"; then
    if [[ ! -f "$CCSWITCH_DB" ]]; then
      open -g -a "$CCSWITCH_APP" || true
      for _ in $(seq 1 15); do
        [[ -f "$CCSWITCH_DB" ]] && break
        sleep 1
      done
    fi
    if [[ -f "$CCSWITCH_DB" ]]; then
      check_ccswitch_schema_safety
      osascript -e 'tell application "CC Switch" to quit' >/dev/null 2>&1 || true
      sleep 1
      "${PYTHON:-python3}" "${BRIDGE_RUNTIME_DIR}/scripts/integrate-ccswitch.py" --activate || true
      open -g -a "$CCSWITCH_APP" || true
    fi
  fi

  if [[ -d "$CLAUDE_SCIENCE_APP" ]]; then
    open -g -a "$CLAUDE_SCIENCE_APP" || true
  fi
}

verify_installation() {
  log_info "执行安装后完整性与关联校验..."
  verify_app_codesign "$CLAUDE_SCIENCE_APP" "$ANTHROPIC_TEAM_ID"
  log_ok "Claude Science 签名有效: $(defaults read "${CLAUDE_SCIENCE_APP}/Contents/Info" CFBundleShortVersionString)"

  verify_app_codesign "$BRIDGE_APP"
  log_ok "API Bridge 签名有效: v${BRIDGE_VERSION}"

  if [[ -d "$CCSWITCH_APP" ]]; then
    verify_app_codesign "$CCSWITCH_APP"
    if app_has_claude_science_panel "$CCSWITCH_APP"; then
      log_ok "CC Switch 签名有效且包含独立 Claude Science 面板"
    else
      log_warn "CC Switch 已安装但未检测到独立 Claude Science 面板"
    fi
  fi

  check_ccswitch_schema_safety

  if [[ -f "$CCSWITCH_DB" ]]; then
    local cs_count
    cs_count="$(sqlite3 "$CCSWITCH_DB" "SELECT COUNT(*) FROM providers WHERE app_type='claude-science';" 2>/dev/null || echo "0")"
    if (( cs_count > 0 )); then
      log_ok "CC Switch 数据库已关联独立 app_type='claude-science' 条目 (${cs_count} 条)"
    else
      log_warn "CC Switch 数据库中暂未找到 app_type='claude-science' 条目"
    fi
  fi

  if (( ISOLATED_MODE == 0 )); then
    local health_json
    health_json="$(curl --noproxy '*' -fsS "http://127.0.0.1:${BRIDGE_PORT}/health")"
    log_ok "Bridge /health 响应正常"
    curl --noproxy '*' -fsS "http://127.0.0.1:${BRIDGE_PORT}/v1/models" >/dev/null
    log_ok "Bridge /v1/models 模型列表响应正常"

    local py_bin="${PYTHON:-python3}"
    local has_key
    has_key="$(printf '%s' "$health_json" | "$py_bin" -c '
import json, sys
d = json.load(sys.stdin)
print("yes" if any(d.get(k) for k in ("deepseek_configured", "openai_configured", "custom_configured")) else "no")
')"
    if [[ "$has_key" == "yes" ]]; then
      log_ok "检测到本机已在 Bridge 中配置第三方 API Key。"
    else
      printf '\n================================================================\n'
      printf '下一步（需您在本机网页界面完成，切勿粘贴到聊天或终端）：\n'
      printf '  1. 浏览器打开本机控制台: http://127.0.0.1:%s/dashboard\n' "$BRIDGE_PORT"
      printf '  2. 在「Providers」中添加或选择服务商（如 DeepSeek / 硅基流动 Kimi / OpenAI）\n'
      printf '  3. 在本机网页输入框填写您的 API Key，拉取并选择模型后点击保存应用\n'
      printf '  4. 点击控制台「一键测试」确认真实推理请求命中后再开始使用 Claude Science\n'
      printf '================================================================\n'
    fi
  fi
}

main() {
  log_info "Claude Science Easy Installer v${INSTALLER_VERSION}"
  check_platform_support
  detect_existing_state
  if (( REPAIR_BRIDGE == 1 || SKIP_CCSWITCH_BUILD == 1 )); then
    log_info "当前模式不改动现有 CC Switch 应用或数据库，跳过 CC Switch schema 版本拦截。"
  else
    check_ccswitch_schema_safety
  fi

  if (( VERIFY_ONLY == 1 )); then
    verify_installation
    exit 0
  fi

  if (( FRESH_MODE == 1 )); then
    run_fresh_cleanup
  fi

  if (( DRY_RUN == 1 )); then
    printf '\n[DRY-RUN] 计划执行的安装步骤（未做任何磁盘或系统修改）：\n'
    printf '  1. Claude Science -> %s (来源: %s, 校验 Anthropic TeamID=%s)\n' "$CLAUDE_SCIENCE_APP" "$CLAUDE_SCIENCE_DMG_URL_ARM64" "$ANTHROPIC_TEAM_ID"
    printf '  2. API Bridge %s -> %s (来源: %s, SHA-256=%s)\n' "$BRIDGE_TAG" "$BRIDGE_APP" "$BRIDGE_DMG_URL" "$BRIDGE_EXPECTED_SHA256"
    printf '  3. CC Switch %s  -> %s (核对官方 DMG SHA-256=%s; 若无原生面板则从官方 tag 源码套用 %s 构建, 目标 DB schema=%s)\n' "$CCSWITCH_TAG" "$CCSWITCH_APP" "$CCSWITCH_OFFICIAL_DMG_SHA256" "$COMPAT_PATCH_REL_PATH" "$CCSWITCH_TARGET_SCHEMA"
    printf '  4. 同步关联 CC Switch 独立面板 app_type=claude-science 并打开本机控制台 http://127.0.0.1:%s/dashboard\n' "$BRIDGE_PORT"
    log_ok "[DRY-RUN] 预检全部通过，未改动任何文件。"
    exit 0
  fi

  local tmp_work
  tmp_work="$(mktemp -d "${TMPDIR:-/tmp}/cs-easy-installer.XXXXXX")"
  trap 'rm -rf "'"$tmp_work"'"' EXIT

  ensure_python3_ready

  if (( REPAIR_BRIDGE == 1 )); then
    log_info "进入 --repair-bridge 快速修复模式：更新并拉起本地 API Bridge (127.0.0.1:${BRIDGE_PORT}，保留现有配置与 CC Switch)..."
    install_api_bridge "$tmp_work"
    start_core_bridge_service
    if [[ -d "$CLAUDE_SCIENCE_APP" ]]; then
      local existing_cs_ver
      existing_cs_ver="$(defaults read "${CLAUDE_SCIENCE_APP}/Contents/Info" CFBundleShortVersionString 2>/dev/null || echo "0.0.0")"
      if version_is_older_than "$existing_cs_ver" "$MIN_CLAUDE_SCIENCE_VERSION"; then
        install_claude_science "$tmp_work"
        start_core_bridge_service
      fi
    fi
    log_ok "API Bridge 已成功修复并启动！请在浏览器访问: http://127.0.0.1:${BRIDGE_PORT}/dashboard"
    exit 0
  fi

  install_claude_science "$tmp_work"
  install_api_bridge "$tmp_work"
  # 优先拉起核心 API Bridge 服务并打开控制台，避免可选的 CC Switch 编译耗时或缺少编译环境阻塞 Bridge 启动
  start_core_bridge_service
  install_ccswitch "$tmp_work"
  link_ccswitch_and_open_apps
  verify_installation
}

main
