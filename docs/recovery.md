# 环境恢复指南 (Recovery)

当本地组件出现异常、需要回退到未打补丁的原版状态，或从备份恢复 CC Switch 配置时，请按以下步骤操作。

---

## 1. 恢复 Claude Science 本地 Daemon 为原版

API Bridge 仅修改用户目录下的 `~/.claude-science/bin/claude-science` 复制件，从未修改 `/Applications/Claude Science.app` 本体，且自动保留了原始备份：

```bash
osascript -e 'tell application "Claude Science" to quit' || true
pkill -f "$HOME/.claude-science/bin/claude-science" || true

if [ -f "$HOME/.claude-science/bin/claude-science.byok-auth-original" ]; then
  cp -f "$HOME/.claude-science/bin/claude-science.byok-auth-original" \
        "$HOME/.claude-science/bin/claude-science"
fi
launchctl unsetenv ANTHROPIC_BASE_URL || true
```

或者直接删除 `~/.claude-science/bin/claude-science`，重新打开 `/Applications/Claude Science.app` 即会从官方签名的 App 包重新释放原版二进制。

---

## 2. 恢复原版官方公证 CC Switch.app

如果你不再需要 CC Switch 中的 `Claude Science` 面板，希望换回上游官方公证 DMG：

1. 从官方发行页下载与当前数据库 schema 匹配（或更新）的 `CC-Switch-v4.0.43-macOS.dmg`：
   `https://github.com/farion1231/cc-switch/releases`
2. 退出 CC Switch 后将官方 `CC Switch.app` 拖入 `/Applications` 替换即可。
3. 数据库中 `app_type = 'claude-science'` 的记录会被官方版忽略，不会影响 Claude Code、Codex 或 Gemini 面板。

---

## 3. 从自动备份恢复 CC Switch 数据库

同步脚本每次写入前都会在 `~/.cc-switch/backups/` 下生成带时间戳的备份文件：

```bash
ls -lt ~/.cc-switch/backups/
```

恢复指定备份前请先完全退出 CC Switch：

```bash
osascript -e 'tell application "CC Switch" to quit' || true
cp -f ~/.cc-switch/backups/cc-switch.db-<时间戳> ~/.cc-switch/cc-switch.db
```
