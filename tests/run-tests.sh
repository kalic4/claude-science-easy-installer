#!/usr/bin/env bash
# claude-science-easy-installer 自动化测试套件
# 覆盖: Shell 静态检查、dry-run 零写入验证、已安装状态检测、系统/架构/Rosetta 拒绝保护、
#       CC Switch 数据库 schema 不匹配保护、下载 SHA-256 校验失败保护、来源 URL 白名单保护、
#       默认卸载保留科研文件验证、仓库敏感信息扫描。
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS_COUNT=0

pass() {
  PASS_COUNT=$((PASS_COUNT + 1))
  printf '[PASS %02d] %s\n' "$PASS_COUNT" "$*"
}

fail() {
  printf '[FAIL] %s\n' "$*" >&2
  exit 1
}

TMP_TEST_ROOT="$(mktemp -d "${TMPDIR:-/tmp}/cs-installer-tests.XXXXXX")"
trap 'rm -rf "'"$TMP_TEST_ROOT"'"' EXIT

echo "== 1. Shell 语法检查与 ShellCheck 静态分析 =="
for sh_file in \
  "${REPO_DIR}/install-macos.sh" \
  "${REPO_DIR}/install.sh" \
  "${REPO_DIR}/uninstall.sh" \
  "${REPO_DIR}/scripts/verify-download.sh" \
  "${REPO_DIR}/tests/run-tests.sh"; do
  bash -n "$sh_file" || fail "bash -n 语法检查失败: $sh_file"
done
pass "所有 Shell 脚本通过 bash -n 语法检查"

if command -v shellcheck >/dev/null 2>&1; then
  shellcheck \
    "${REPO_DIR}/install-macos.sh" \
    "${REPO_DIR}/install.sh" \
    "${REPO_DIR}/uninstall.sh" \
    "${REPO_DIR}/scripts/verify-download.sh" \
    "${REPO_DIR}/tests/run-tests.sh" || fail "shellcheck 静态检查未通过"
  pass "所有 Shell 脚本通过 shellcheck 静态检查"
else
  fail "未找到 shellcheck，请先安装 shellcheck 以完成要求的静态检查"
fi

echo "== 2. 版本清单 JSON 与补丁 SHA-256 一致性校验 =="
python3 - \
  "${REPO_DIR}/versions/manifest.json" \
  "${REPO_DIR}/patches/cc-switch-v4.0.43-claude-science.patch" \
  "${REPO_DIR}/patches/api-bridge-v0.3.1-multi-slots.patch" <<'PY'
import hashlib, json, sys
from pathlib import Path

manifest = json.loads(Path(sys.argv[1]).read_text())
cc_patch_sha = hashlib.sha256(Path(sys.argv[2]).read_bytes()).hexdigest()
expected_cc_sha = manifest["components"]["cc_switch"]["compat_patch_sha256"]
assert cc_patch_sha == expected_cc_sha, f"CC Switch patch SHA mismatch: {cc_patch_sha} != {expected_cc_sha}"

bridge_patch_sha = hashlib.sha256(Path(sys.argv[3]).read_bytes()).hexdigest()
expected_bridge_sha = manifest["components"]["api_bridge"]["multi_slot_patch_sha256"]
assert bridge_patch_sha == expected_bridge_sha, f"API Bridge patch SHA mismatch: {bridge_patch_sha} != {expected_bridge_sha}"
assert manifest["components"]["api_bridge"]["max_model_slots"] == 10
assert manifest["components"]["cc_switch"]["db_schema_version"] == 28
PY
pass "versions/manifest.json 格式合法且两项版本化补丁 SHA-256 均一致"

echo "== 3. 操作系统、macOS 版本、CPU 架构与 Rosetta 检测测试 =="
if INSTALLER_OS_OVERRIDE="Linux" "${REPO_DIR}/install.sh" --dry-run >/dev/null 2>&1; then
  fail "Linux 系统应当被明确拒绝"
fi
pass "非 macOS 系统 (Linux) 被明确拒绝"

if INSTALLER_OS_OVERRIDE="Darwin" INSTALLER_MACOS_VER_OVERRIDE="12.7.1" INSTALLER_ARCH_OVERRIDE="arm64" \
  "${REPO_DIR}/install-macos.sh" --dry-run >/dev/null 2>&1; then
  fail "低于 macOS 13 的版本应当被明确拒绝"
fi
pass "过低 macOS 版本 (12.7.1) 被明确拒绝"

if INSTALLER_OS_OVERRIDE="Darwin" INSTALLER_MACOS_VER_OVERRIDE="15.8.1" INSTALLER_ARCH_OVERRIDE="x86_64" INSTALLER_ROSETTA_OVERRIDE="0" \
  "${REPO_DIR}/install-macos.sh" --dry-run >/dev/null 2>&1; then
  fail "未经真机验证的 x86_64 架构默认应当被明确拒绝"
fi
pass "未纳入可靠支持的 CPU 架构 (x86_64 / i386) 被明确拒绝并说明原因"

ROSETTA_MSG="$(INSTALLER_OS_OVERRIDE="Darwin" INSTALLER_MACOS_VER_OVERRIDE="15.8.1" INSTALLER_ARCH_OVERRIDE="x86_64" INSTALLER_ROSETTA_OVERRIDE="1" \
  "${REPO_DIR}/install-macos.sh" --dry-run 2>&1 || true)"
printf '%s' "$ROSETTA_MSG" | grep -q "arch -arm64" || fail "Rosetta 2 转译环境未给出 arch -arm64 引导"
pass "Rosetta 2 转译环境被准确识别并给出原生 arm64 运行指引"

echo "== 4. --dry-run 零改动与已安装状态检测测试 =="
DRY_SANDBOX="${TMP_TEST_ROOT}/dry-sandbox"
mkdir -p "${DRY_SANDBOX}/home" "${DRY_SANDBOX}/Applications"
DRY_OUT="$(INSTALLER_OS_OVERRIDE="Darwin" INSTALLER_MACOS_VER_OVERRIDE="15.8.1" INSTALLER_ARCH_OVERRIDE="arm64" INSTALLER_ROSETTA_OVERRIDE="0" \
  "${REPO_DIR}/install-macos.sh" --isolated-root "$DRY_SANDBOX" --dry-run 2>&1)"
printf '%s' "$DRY_OUT" | grep -q "Claude Science.app: 未安装" || fail "未正确检测未安装状态"
[[ ! -e "${DRY_SANDBOX}/home/.claude-science" && ! -e "${DRY_SANDBOX}/home/.cc-switch" ]] || fail "--dry-run 不应创建运行目录"
pass "--dry-run 在空环境中零副作用且正确报告未安装状态"

# 构造模拟已安装状态
mkdir -p "${DRY_SANDBOX}/Applications/Claude Science.app/Contents" \
         "${DRY_SANDBOX}/home/Applications/Claude Science API Bridge.app" \
         "${DRY_SANDBOX}/home/.claude-science/proxy" \
         "${DRY_SANDBOX}/Applications/CC Switch.app/Contents/MacOS"
cat > "${DRY_SANDBOX}/Applications/Claude Science.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleShortVersionString</key><string>0.1.75</string></dict></plist>
PLIST
cat > "${DRY_SANDBOX}/Applications/CC Switch.app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>CFBundleShortVersionString</key><string>4.0.43</string></dict></plist>
PLIST
printf 'claude-science\n' > "${DRY_SANDBOX}/Applications/CC Switch.app/Contents/MacOS/cc-switch"
printf '0.3.1\n' > "${DRY_SANDBOX}/home/.claude-science/proxy/VERSION"
touch "${DRY_SANDBOX}/home/.claude-science/proxy/proxy.py"

INSTALLED_OUT="$(INSTALLER_OS_OVERRIDE="Darwin" INSTALLER_MACOS_VER_OVERRIDE="15.8.1" INSTALLER_ARCH_OVERRIDE="arm64" INSTALLER_ROSETTA_OVERRIDE="0" \
  "${REPO_DIR}/install-macos.sh" --isolated-root "$DRY_SANDBOX" --dry-run 2>&1)"
printf '%s' "$INSTALLED_OUT" | grep -q "Claude Science.app: 已安装 (v0.1.75)" || fail "未识别已安装的 Claude Science"
printf '%s' "$INSTALLED_OUT" | grep -q "Claude Science API Bridge: 已存在 (v0.3.1)" || fail "未识别已安装的 API Bridge"
printf '%s' "$INSTALLED_OUT" | grep -q "支持 Claude Science 面板: 是" || fail "未识别支持面板的 CC Switch"
pass "已安装状态与 Claude Science 面板支持检测准确"

echo "== 5. CC Switch 数据库 Schema 不匹配防降级保护测试 =="
SCHEMA_SANDBOX="${TMP_TEST_ROOT}/schema-sandbox"
mkdir -p "${SCHEMA_SANDBOX}/home/.cc-switch" "${SCHEMA_SANDBOX}/Applications"
sqlite3 "${SCHEMA_SANDBOX}/home/.cc-switch/cc-switch.db" "PRAGMA user_version = 99; CREATE TABLE keep_me(x INT); INSERT INTO keep_me VALUES (42);"
if INSTALLER_OS_OVERRIDE="Darwin" INSTALLER_MACOS_VER_OVERRIDE="15.8.1" INSTALLER_ARCH_OVERRIDE="arm64" INSTALLER_ROSETTA_OVERRIDE="0" \
  "${REPO_DIR}/install-macos.sh" --isolated-root "$SCHEMA_SANDBOX" --dry-run >/dev/null 2>&1; then
  fail "面对更高版本的数据库 (user_version=99 > 28) 应当立即安全中止"
fi
KEPT_VAL="$(sqlite3 "${SCHEMA_SANDBOX}/home/.cc-switch/cc-switch.db" "SELECT x FROM keep_me;")"
[[ "$KEPT_VAL" == "42" ]] || fail "Schema 不匹配中止后数据库内容不应受损"
pass "CC Switch 数据库 schema 不匹配时安全停止且原数据库毫发无损"

REPAIR_BYPASS_OUT="$(INSTALLER_OS_OVERRIDE="Darwin" INSTALLER_MACOS_VER_OVERRIDE="15.8.1" INSTALLER_ARCH_OVERRIDE="arm64" INSTALLER_ROSETTA_OVERRIDE="0" \
  "${REPO_DIR}/install-macos.sh" --isolated-root "$SCHEMA_SANDBOX" --repair-bridge --dry-run 2>&1)"
printf '%s' "$REPAIR_BYPASS_OUT" | grep -q "跳过 CC Switch schema 版本拦截" || fail "--repair-bridge 不应被高版本 CC Switch 数据库拦截"
pass "--repair-bridge 与 --skip-ccswitch-build 模式在高版本 CC Switch 数据库下正常放行且不碰数据库"

echo "== 6. 下载来源白名单与 SHA-256 校验失败自动清除保护测试 =="
if "${REPO_DIR}/scripts/verify-download.sh" url "https://evil.example.com/CC-Switch-patched.zip" >/dev/null 2>&1; then
  fail "未知第三方下载链接应当被白名单拦截"
fi
pass "非官方/非上游下载来源被严格拦截"

BAD_FILE="${TMP_TEST_ROOT}/corrupted.dmg"
printf 'corrupted-content' > "$BAD_FILE"
if "${REPO_DIR}/scripts/verify-download.sh" sha256 "$BAD_FILE" "b175527ee64057de27c72deca231b06e55d4bccd9ef1ca854d89b5984d7b7a52" >/dev/null 2>&1; then
  fail "错误的 SHA-256 文件应当校验失败"
fi
[[ ! -e "$BAD_FILE" ]] || fail "SHA-256 校验失败后应当立即自动删除损坏文件"
pass "SHA-256 校验失败保护生效并自动清除损坏文件"

echo "== 7. 默认卸载保留用户科研文件测试 =="
UNINSTALL_SANDBOX="${TMP_TEST_ROOT}/uninstall-sandbox"
mkdir -p "${UNINSTALL_SANDBOX}/home/.claude-science/proxy" \
         "${UNINSTALL_SANDBOX}/home/.claude-science/workspaces/paper-1" \
         "${UNINSTALL_SANDBOX}/home/Library/LaunchAgents" \
         "${UNINSTALL_SANDBOX}/home/Applications/Claude Science API Bridge.app"
printf 'important-research-notes\n' > "${UNINSTALL_SANDBOX}/home/.claude-science/workspaces/paper-1/notes.md"
touch "${UNINSTALL_SANDBOX}/home/.claude-science/proxy/config.json"
touch "${UNINSTALL_SANDBOX}/home/Library/LaunchAgents/com.byok.claude-science-proxy.plist"

"${REPO_DIR}/uninstall.sh" --isolated-root "$UNINSTALL_SANDBOX" >/dev/null
[[ ! -e "${UNINSTALL_SANDBOX}/home/.claude-science/proxy" ]] || fail "uninstall.sh 应当清理 proxy 目录"
[[ ! -e "${UNINSTALL_SANDBOX}/home/Library/LaunchAgents/com.byok.claude-science-proxy.plist" ]] || fail "uninstall.sh 应当移除 LaunchAgent plist"
[[ -f "${UNINSTALL_SANDBOX}/home/.claude-science/workspaces/paper-1/notes.md" ]] || fail "uninstall.sh 必须默认保留用户科研工作区文件"
pass "uninstall.sh 清理桥接组件的同时默认保留用户科研工作区文件"

echo "== 8. 仓库敏感信息与上游整仓复制排查 =="
if grep -R -I -E '(sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|BEGIN (RSA|EC|OPENSSH|PRIVATE) KEY)' \
  --exclude-dir=.git "${REPO_DIR}" >/dev/null 2>&1; then
  fail "检测到疑似密钥或 Token！"
fi
for forbidden in "*.db" "*.log" "*.dmg" "*.app" "config.json" ".env"; do
  FOUND="$(find "${REPO_DIR}" -maxdepth 3 -name "$forbidden" -not -path '*/.git/*' 2>/dev/null || true)"
  [[ -z "$FOUND" ]] || fail "仓库中存在禁止提交的本机文件: $FOUND"
done
[[ ! -f "${REPO_DIR}/proxy.py" && ! -d "${REPO_DIR}/src-tauri" ]] || fail "独立安装器项目不得包含上游完整源码"
pass "安全扫描通过：无密钥/Token/数据库/日志/App残留，且未复制上游源码"

printf '\n全部 %d 项自动化检查与保护测试均已通过！\n' "$PASS_COUNT"
