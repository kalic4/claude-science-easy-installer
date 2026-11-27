# 卸载说明 (Uninstall)

我们提供分级的卸载方式，默认最大程度保护你的科研文件与其它开发工具配置。

---

## 1. 标准卸载（推荐：仅移除桥接服务与安装器配置）

运行仓库根目录下的 `uninstall.sh`：

```bash
./uninstall.sh
```

可以先使用 `--dry-run` 查看将移除哪些文件：

```bash
./uninstall.sh --dry-run
```

**标准卸载会执行的操作**：
- 停止并卸载 `com.byok.claude-science-proxy` LaunchAgent；
- 清除 `launchctl` 中的 `ANTHROPIC_BASE_URL` 环境变量；
- 若存在本地 daemon 原始备份，自动还原 `~/.claude-science/bin/claude-science`；
- 删除 `~/.claude-science/proxy`、`~/.claude-science/proxy.pid`、本地模拟 OAuth token 以及 `~/Applications/Claude Science API Bridge.app`。

**标准卸载默认保留的内容**：
- `~/.claude-science/workspaces` 与 `~/.claude-science/artifacts`（你的所有科研项目与产出文件）；
- `/Applications/Claude Science.app` 与 `/Applications/CC Switch.app`；
- `~/.cc-switch/`（包含你在 CC Switch 中配置的其它工具供应商）；
- Claude Code (`~/.claude/`)、Claude Desktop 及所有系统网络设置。

---

## 2. 连同桌面 App 本体一并移除

如果希望同时卸载 `/Applications/Claude Science.app` 和 `/Applications/CC Switch.app`（依然保留 `workspaces` 科研文件）：

```bash
./uninstall.sh --remove-apps
```
