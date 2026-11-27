# CC Switch 兼容补丁说明

## 为什么需要这个小型补丁？

截至官方 `farion1231/cc-switch` **v4.0.43**（数据库 `SCHEMA_VERSION = 28`），上游二进制的应用枚举（`AppType`）仍为编译期硬编码，尚未内置独立的 `Claude Science`（`app_type = claude-science`）面板。

如果直接下载旧版第三方预构建补丁包（例如基于 3.16.x 构建、仅支持旧 schema 的应用包），在已安装过新版 CC Switch（`user_version = 27` 或 `28`）的机器上会触发数据库 schema 不兼容报错；强行降级或覆盖数据库则会破坏用户已有的 Claude Code / Codex / Gemini 等配置。

因此，本仓库遵循最小侵入原则：

1. **不复制、不镜像** `farion1231/cc-switch` 完整源码，也**不分发**来历不明的预构建补丁包。
2. 安装脚本先检测官方最新发行版二进制是否已原生支持 `claude-science`；一旦未来官方原生支持，将直接使用官方公证 DMG，跳过源码构建。
3. 当官方发行版暂未内置 `claude-science` 面板时，安装脚本仅下载对应官方 tag 归档包（`v4.0.43.tar.gz`，校验 SHA-256），套用本目录下的最小补丁并在本机编译 `CC Switch.app`。

## 补丁元信息

- **补丁文件**：`cc-switch-v4.0.43-claude-science.patch`
- **适用上游仓库**：`https://github.com/farion1231/cc-switch`
- **精确适用版本 / Tag**：`v4.0.43`
- **对应数据库 Schema**：`PRAGMA user_version = 28`（`SCHEMA_VERSION = 28`）
- **补丁 SHA-256**：`3d0b153d2b5b2d13c550d7326ef8cdf0bdfc14949fec13bd410c962bba9a3cec`

## 补丁行为边界

- 新增独立 `AppType::ClaudeScience`（`claude-science`），在侧边栏与应用列表显示 `Claude Science`。
- 切换 `Claude Science` 供应商时，仅更新 CC Switch 数据库中 `app_type = 'claude-science'` 的当前指针与 `currentProviderClaudeScience` 设置，并调用本地 API Bridge 的 `POST http://127.0.0.1:9876/api/ccswitch/apply-provider`。
- **绝不修改** Claude Code（`~/.claude/`）或 Claude Desktop 的配置文件，也不参与 MCP / Skills / Prompts 文件同步。
