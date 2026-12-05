# 故障排查指南 (Troubleshooting)

本文档汇总初学者在安装与使用过程中最常见的问题及安全排查步骤。

> **排障铁律**：排障过程中**不要**修改 Clash、VPN、TUN、DNS、系统代理、`/etc/hosts`、系统证书或 443 端口；绝大多数问题都来自本地服务状态、API Key 未填或版本 schema 不匹配。

---

## 1. 浏览器提示「无法访问此网站 / `127.0.0.1` 拒绝了我们的连接请求」（打不开 `http://127.0.0.1:9876/dashboard`）

这个报错代表**客户电脑本机的 `9876` 端口当前没有 API Bridge 进程在监听**（或者浏览器代理插件把本地回环地址 `127.0.0.1` 误转发到了远程代理服务器）。

### 一键自动修复命令（推荐直接发给客户在终端运行）

```bash
curl -fsSL https://raw.githubusercontent.com/kalic4/claude-science-easy-installer/main/install-macos.sh | bash -s -- --repair-bridge
```

该命令会在保留现有配置的前提下，自动完成以下修复并重新打开控制台：
1. 检查本机是否有可用的 `Python 3.9+`（若全新 Mac 未安装命令行开发者工具，会明确提示运行 `xcode-select --install`）；
2. 重建损坏的虚拟环境，若连国外 PyPI 超时会自动切换**清华 / 阿里云镜像源**完成 `fastapi / uvicorn / httpx / cryptography` 安装；
3. 重新启用并拉起 LaunchAgent（若用户在「系统设置 → 通用 → 登录项与扩展」中禁用了后台项，会自动回退为后台守护进程直接拉起 `9876` 端口）。

### 手动三步定位原因（不触碰系统代理与 Clash）

如果运行修复后浏览器依然打不开，让客户在终端粘贴下面这一行只读检查命令：

```bash
lsof -nP -iTCP:9876 -sTCP:LISTEN && curl --noproxy '*' -i http://127.0.0.1:9876/health || tail -n 30 ~/.claude-science/logs/proxy-error.log
```

- **情况 A：终端输出了 `HTTP/1.1 200 OK`，但浏览器仍报错拒绝连接**  
  说明服务其实已经正常跑起来了，只是客户浏览器安装了代理扩展（如 SwitchyOmega / ZeroOmega）且把 `127.0.0.1` 也送进了代理。让客户把浏览器插件切为「系统代理 / 直连」或用无痕窗口访问 `http://127.0.0.1:9876/dashboard` 即可（无需改动 Clash/VPN 本身）。
- **情况 B：`lsof` 无输出，且提示 `xcode-select`**  
  全新 Mac 尚未安装 Apple 命令行工具，先运行 `xcode-select --install`，点弹窗「安装」完成后再跑上面的 `--repair-bridge` 命令。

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
