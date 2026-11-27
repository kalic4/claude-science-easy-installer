# 版本升级指南 (Upgrade)

本指南说明如何安全升级 Claude Science、API Bridge 与 CC Switch，同时保留现有 API Key 配置与科研数据。

---

## 1. 常规升级（保留全部配置）

直接重新运行默认安装命令（**不要加 `--fresh`**）：

```bash
./install-macos.sh
```

默认升级流程会：
- 保留 `~/.claude-science/proxy/config.json` 中你在本机保存的供应商与 API Key；
- 保留 `~/.claude-science/workspaces` 与 `artifacts` 科研文件；
- 保留 `~/.cc-switch/cc-switch.db` 全部供应商记录。

---

## 2. 单独升级 Claude Science 后需要做什么？

当 Claude Science 自动更新或重新安装新版本后，`~/.claude-science/bin/claude-science` 会刷新为新版本二进制。此时只需重启一次桥接关联脚本即可重新应用本地登录与模型菜单补丁：

```bash
~/.claude-science/proxy/scripts/start-claude-science.sh
```

---

## 3. 升级 CC Switch 时的数据库 Schema 注意事项

1. 升级前可先查看本机当前数据库 schema 版本：
   ```bash
   sqlite3 ~/.cc-switch/cc-switch.db "PRAGMA user_version;"
   ```
2. 切勿将已升级到高版本 schema 的数据库降级回旧版本 CC Switch 打开。
3. 当官方 `farion1231/cc-switch` 发布新版并原生支持 `claude-science` 面板时，`install-macos.sh` 会自动检测到原生支持并直接安装官方公证安装包，无需再本地编译补丁。
