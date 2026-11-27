#!/usr/bin/env bash
# 下载来源白名单校验、SHA-256 校验、Apple 签名校验与 CC Switch Schema 保护工具库
set -euo pipefail

ALLOWED_PREFIXES=(
  "https://claude.com/product/claude-science"
  "https://downloads.claude.ai/claude-science/"
  "https://github.com/Jyx0208/claude-science-api-bridge/releases/download/"
  "https://api.github.com/repos/Jyx0208/claude-science-api-bridge/releases"
  "https://github.com/farion1231/cc-switch/releases/download/"
  "https://github.com/farion1231/cc-switch/archive/refs/tags/"
  "https://api.github.com/repos/farion1231/cc-switch/releases"
)

verify_allowed_url() {
  local url="$1"
  local extra_prefix="${INSTALLER_RAW_PREFIX:-}"
  local prefix
  for prefix in "${ALLOWED_PREFIXES[@]}"; do
    if [[ "$url" == "${prefix}"* ]]; then
      return 0
    fi
  done
  if [[ -n "$extra_prefix" && "$url" == "${extra_prefix}"* ]]; then
    return 0
  fi
  echo "[ERROR] 拒绝未授权的下载来源 URL: $url" >&2
  return 1
}

compute_sha256() {
  local file_path="$1"
  if [[ ! -f "$file_path" ]]; then
    echo "[ERROR] 待校验文件不存在: $file_path" >&2
    return 1
  fi
  shasum -a 256 "$file_path" | awk '{print $1}'
}

verify_sha256() {
  local file_path="$1"
  local expected_raw="$2"
  local expected="${expected_raw#sha256:}"
  expected="$(printf '%s' "$expected" | tr '[:upper:]' '[:lower:]')"

  if [[ ! "$expected" =~ ^[0-9a-f]{64}$ ]]; then
    echo "[ERROR] 无效的期望 SHA-256 值: $expected_raw" >&2
    rm -f "$file_path"
    return 1
  fi

  local actual
  actual="$(compute_sha256 "$file_path")"
  if [[ "$actual" != "$expected" ]]; then
    echo "[ERROR] SHA-256 校验失败: $file_path" >&2
    echo "        期望: $expected" >&2
    echo "        实际: $actual" >&2
    echo "        已自动删除不可信文件以保护本机安全。" >&2
    rm -f "$file_path"
    return 1
  fi
  return 0
}

verify_macos_app_signature() {
  local app_path="$1"
  local expected_team_id="${2:-}"

  if [[ ! -d "$app_path" ]]; then
    echo "[ERROR] App 包不存在: $app_path" >&2
    return 1
  fi

  if ! codesign --verify --deep --strict "$app_path" >/dev/null 2>&1; then
    echo "[ERROR] macOS 代码签名完整性校验失败: $app_path" >&2
    return 1
  fi

  if [[ -n "$expected_team_id" ]]; then
    local sig_info
    sig_info="$(codesign -dv --verbose=4 "$app_path" 2>&1 || true)"
    if ! printf '%s\n' "$sig_info" | grep -q "TeamIdentifier=${expected_team_id}"; then
      echo "[ERROR] App 开发者签名 TeamIdentifier 不匹配（期望 ${expected_team_id}）: $app_path" >&2
      return 1
    fi
  fi
  return 0
}

check_ccswitch_db_schema() {
  local db_path="$1"
  local target_schema="$2"

  if [[ ! -f "$db_path" ]]; then
    echo "0"
    return 0
  fi

  if ! command -v sqlite3 >/dev/null 2>&1; then
    echo "[ERROR] 检测到已有 CC Switch 数据库 ($db_path)，但本机缺少 sqlite3 无法核对 schema 版本，安全停止。" >&2
    return 2
  fi

  local current_version
  current_version="$(sqlite3 "$db_path" "PRAGMA user_version;" 2>/dev/null | tr -d '[:space:]' || true)"
  if [[ ! "$current_version" =~ ^[0-9]+$ ]]; then
    echo "[ERROR] 无法读取 CC Switch 数据库 user_version ($db_path)，为防止损坏用户数据已安全停止。" >&2
    return 2
  fi

  if (( current_version > target_schema )); then
    echo "[ERROR] CC Switch 数据库 schema 版本不兼容保护触发！" >&2
    echo "        当前本机数据库版本: user_version = ${current_version} ($db_path)" >&2
    echo "        目标 CC Switch 支持版本: SCHEMA_VERSION = ${target_schema}" >&2
    echo "        拒绝通过降级 CC Switch 覆盖或读取更高版本的用户数据库。请升级兼容补丁或先阅读 docs/recovery.md。" >&2
    return 3
  fi

  echo "$current_version"
  return 0
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  cmd="${1:-}"
  shift || true
  case "$cmd" in
    url) verify_allowed_url "$@" ;;
    sha256) verify_sha256 "$@" ;;
    codesign) verify_macos_app_signature "$@" ;;
    schema) check_ccswitch_db_schema "$@" ;;
    *)
      echo "用法: $0 {url <url>|sha256 <file> <expected_hex>|codesign <app_path> [team_id]|schema <db_path> <target_schema>}" >&2
      exit 2
      ;;
  esac
fi
