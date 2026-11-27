# 版本化兼容补丁说明

本目录仅存放针对特定上游发行版 tag 的**小型增量补丁（Unified Diff）**，遵循「不复制、不镜像完整上游仓库，不分发未知第三方构建产物」的原则。所有补丁均在 `versions/manifest.json` 与 `tests/run-tests.sh` 中锁定 SHA-256。

---

## 1. CC Switch 独立 `Claude Science` 面板补丁

### 为什么需要？
截至官方 `farion1231/cc-switch` **v4.0.43**（数据库 `SCHEMA_VERSION = 28`），上游二进制的应用枚举（`AppType`）仍为编译期硬编码，尚未内置独立的 `Claude Science`（`app_type = claude-science`）面板。若使用旧版第三方预构建补丁包，会在已安装新版 CC Switch 的电脑上触发数据库 schema 不兼容报错。

安装脚本会先检测官方最新发行版是否已原生支持 `claude-science`；仅当官方尚未内置时，才下载对应官方 tag 归档包（`v4.0.43.tar.gz`，校验 SHA-256）并套用此补丁在本地编译。

### 元信息与边界
- **补丁文件**：`cc-switch-v4.0.43-claude-science.patch`
- **适用上游仓库与版本**：`https://github.com/farion1231/cc-switch` @ `v4.0.43`（`SCHEMA_VERSION = 28`）
- **补丁 SHA-256**：`3d0b153d2b5b2d13c550d7326ef8cdf0bdfc14949fec13bd410c962bba9a3cec`
- **行为边界**：仅新增独立 `AppType::ClaudeScience`（`claude-science`）并与本地 Bridge 联动，**绝不修改** Claude Code（`~/.claude/`）或 Claude Desktop 的配置文件。

---

## 2. API Bridge 10 槽位模型菜单与名称兼容补丁

### 为什么需要？
上游 `Jyx0208/claude-science-api-bridge` **v0.3.1** 默认将模型菜单硬编码限制为 3 个槽位（且使用了 1 个 `opus` + 2 个 `sonnet` ID，导致第 3 个槽位折叠），同时保留了全小写连字符形式的模型 `display_name`（如 `gemini-4-argon`），容易被 Claude Science `0.1.75` 客户端的 `gV / w0o` 菜单过滤器剔除。

### 元信息与边界
- **补丁文件**：`api-bridge-v0.3.1-multi-slots.patch`
- **适用上游仓库与版本**：`https://github.com/Jyx0208/claude-science-api-bridge` @ `v0.3.1`
- **补丁 SHA-256**：`43b427c2888ee9ea171ad8db7d5770442dbe18275d248e1e19e0e761d5c2a04a`
- **增强内容**：
  1. 将 `/v1/models` 动态菜单槽位从 3 个扩展到 **10 个**（前 3 个使用 `opus / sonnet / haiku` 三家族最高版本 ID 实现一级菜单完整平铺直显，第 4～10 个自动进入「更多模型」下拉列表）。
  2. 自动将全小写连字符形式的裸模型 ID 转换为人类可读名称（如 `Gemini 4 Argon`、`Claude Opus 5.5`），避免被客户端过滤，并支持在控制台调整槽位顺序与自定义显示名。
  3. 同步 CC Switch 时完整保留多槽位模型列表，重启 Claude Science 时自动清理客户端旧模型缓存。
