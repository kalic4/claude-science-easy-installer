# 故障排查指南 (Troubleshooting)

本文档汇总初学者在安装与使用过程中最常见的问题及安全排查步骤。

> **排障铁律**：排障过程中**不要**修改 Clash、VPN、TUN、DNS、系统代理、`/etc/hosts`、系统证书或 443 端口；绝大多数问题都来自本地服务状态、API Key 未填或版本 schema 不匹配。

---

## 1. 打不开 `http://127.0.0.1:9876/dashboard`

1. 检查本地 API Bridge LaunchAgent 是否在运行：
   ```bash
   launchctl print "gui/$(id -u)/com.byok.claude-science-proxy" | head -n 30
   ```
2. 查看本地错误日志（日志已对密钥脱敏）：
   ```bash
   tail -n 50 ~/.claude-science/logs/proxy-error.log ~/.claude-science/logs/proxy.log
   ```
3. 重新拉起安全安装脚本（不会覆盖已保存的 `config.json`）：
   ```bash
   ~/.claude-science/proxy/scripts/install-safe.sh
   ```

---

## 2. Claude Science 启动后闪退或提示未登录

- **原因 A（Apple Silicon 签名缓存）**：如果在 `claude-science` 后台进程运行时直接修改二进制文件，macOS `arm64` 内核会因代码签名页哈希不一致发送 `SIGKILL`。
  - **解决**：先退出 Claude Science 并结束 `~/.claude-science/bin/claude-science` 进程，再执行补丁并重新签名：
    ```bash
    osascript -e 'tell application "Claude Science" to quit' || true
    pkill -f "$HOME/.claude-science/bin/claude-science" || true
    ~/.claude-science/proxy/scripts/start-claude-science.sh
    ```
- **原因 B（首次启动尚未生成 `encryption.key`）**：
  - **解决**：单独打开一次 `/Applications/Claude Science.app`，等待 `~/.claude-science/encryption.key` 生成后重新运行 `./install-macos.sh`。

---

## 3. CC Switch 提示数据库版本不兼容（Database Schema Mismatch）

- **现象**：安装器报错 `CC Switch 数据库 schema 版本不兼容保护触发`，或者旧版 CC Switch 弹窗提示数据库版本过高。
- **原因**：本机 `~/.cc-switch/cc-switch.db` 由更新版本的 CC Switch 创建（例如 `user_version > 28`），而旧版二进制不支持新表结构。
- **解决**：
  1. **切勿**用旧版 App 强行覆盖数据库。
  2. 查看当前数据库版本：
     ```bash
     sqlite3 ~/.cc-switch/cc-switch.db "PRAGMA user_version;"
     ```
  3. 参考 [恢复指南](recovery.md) 从 `~/.cc-switch/backups/` 还原对应版本的备份，或升级兼容补丁到匹配的官方 tag。

---

## 4. 本地 `/health` 正常，但对话报错 401 / 403 / 404

- `401 Unauthorized`：在 `http://127.0.0.1:9876/dashboard` 检查对应供应商的 API Key 是否填写完整、有无多余空格，以及账户余额是否充足。
- `404 Not Found`：检查供应商 `Base URL` 是否正确（例如 DeepSeek 为 `https://api.deepseek.com`，硅基流动为 `https://api.siliconflow.cn`），并在控制台点击「拉取模型列表」选择真实存在的模型 ID。
