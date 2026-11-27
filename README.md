# Claude Science Easy Installer（macOS 初学者一键安装与配置指南）

这是一个**完全独立**的面向 macOS 初学者的一键安装与配置引导项目，帮助你在零基础的情况下安全安装并打通：

1. **Claude Science**（Anthropic 官方桌面科研客户端）
2. **Claude Science API Bridge**（本地第三方 API 桥接服务，让你使用 DeepSeek、硅基流动 Kimi、OpenAI 等兼容接口）
3. **兼容版 CC Switch**（带独立 `Claude Science` 面板的多供应商切换工具，不干扰 Claude Code 或 Claude Desktop）

> **项目声明**：本仓库仅提供安装脚本、校验清单、最小版本化兼容补丁与中文教程，**不是** Claude Science、API Bridge 或 CC Switch 的源码镜像或复制品。所有软件包均在运行时直接从各自的官方 / 上游发行渠道下载并校验签名或 SHA-256。

---

## 1. 支持的系统与硬件范围

| 项目 | 支持状态 | 说明 |
| --- | --- | --- |
| **操作系统** | **macOS 13.0 (Ventura) 及以上** | 已在 **macOS 15.8.1** 真机完整验证；macOS 12 及更早版本、Linux、Windows 会被脚本明确拒绝 |
| **CPU 架构** | **Apple Silicon (`arm64`, M1/M2/M3/M4)** | 唯一经过端到端真机验证的架构；若误在 Rosetta 2 (`x86_64`) 终端运行，脚本会自动提示切回原生 `arm64` |
| **Intel Mac (`x86_64`)** | **默认拒绝执行** | 虽然 Anthropic 提供 Intel 安装包，但本地 daemon 补丁与完整构建链路尚未在 Intel 真机验证，为保护用户环境不宣称支持 |

---

## 2. 安全边界承诺

- **默认绝不删数据**：默认安装模式保留你现有的配置文件、CC Switch 数据库以及全部科研工作区文件。
- **API Key 仅本机填写**：脚本**绝不**在终端询问、回显、记录或上传你的 API Key。Key 只由你在本机浏览器打开的控制台页面填写。
- **零网络劫持**：**绝不修改** Clash、VPN、TUN、DNS、系统代理、`/etc/hosts`、系统根证书或 443 端口。
- **配置严格隔离**：在 CC Switch 中仅使用独立的 `app_type = claude-science` 面板，**绝不写入** Claude Code（`~/.claude/`）或 Claude Desktop 配置。
- **数据库防降级保护**：自动检测 `~/.cc-switch/cc-switch.db` 的 `PRAGMA user_version`；若本机数据库版本高于目标版本支持上限，立即安全停止，绝不降级覆盖用户数据库。

---

## 3. 一键安装命令（推荐初学者直接使用）

打开 macOS 自带的 **「终端」(Terminal)** 应用，粘贴下面这一行命令并按回车：

```bash
curl -fsSL https://raw.githubusercontent.com/kalic4/claude-science-easy-installer/main/install-macos.sh | bash
```

如果你想在真正安装前先做一次**只读检查**（不下载大文件、不改动任何本机文件），可以运行：

```bash
curl -fsSL https://raw.githubusercontent.com/kalic4/claude-science-easy-installer/main/install-macos.sh | bash -s -- --dry-run
```

> **提示**：若本机此前未安装过兼容版 `CC Switch.app`，脚本会从官方 `v4.0.43` tag 源码套用本仓库维护的小型兼容补丁在本地编译（首次编译约需 4～7 分钟，请耐心等待终端提示完成）。

### 需要彻底清理旧环境并从零重装？

只有当你明确希望清除旧的 Claude Science / Bridge / CC Switch 配置重新开始时，才使用 `--fresh` 模式。脚本会**先列出将要清理的精确路径和占用大小**，并要求你手动输入大写的 `FRESH` 二次确认后才会执行（默认仍保留你的科研工作区 `workspaces` 与 `artifacts`）：

```bash
curl -fsSL https://raw.githubusercontent.com/kalic4/claude-science-easy-installer/main/install-macos.sh | bash -s -- --fresh
```

---

## 4. 在本机填写 API Key（关键步骤）

安装完成后，脚本会自动在你的浏览器打开本地控制台（你也可以随时手动访问）：

- **本机控制台地址**：`http://127.0.0.1:9876/dashboard`

请按以下 4 步在本机完成配置（**请勿把 API Key 发给任何人或粘贴进命令行**）：

1. 在控制台左侧或顶部的 **Providers** 区域点击添加或编辑供应商（如 DeepSeek、硅基流动 SiliconFlow Kimi、OpenAI 或自定义中转/聚合接口）。
2. 在网页密码框中填入你自己的 **API Key** 与 **Base URL**。
3. 点击 **「拉取模型列表」**，按喜好勾选 **1～10 个模型**（可用 `↑ / ↓` 调整槽位顺序），点击 **「保存并切换」**（或在「模型菜单」页点击「应用并补丁菜单」后再点「重启 Claude Science」）。
4. 打开 **CC Switch** 应用，切换到左侧独立的 **`Claude Science`** 面板，即可看到已同步的供应商卡片并随时一键切换。

---

## 5. 模型选择与 10 槽位配置指南（初学者必读）

### 5.1 菜单槽位是怎么工作的？（3 个顶层直显 + 7 个「更多模型」）

原版桥接器默认只开放 3 个模型槽位，而本安装器已为你解锁 **最多 10 个并发模型槽位**，并针对 Claude Science 客户端的菜单分级规则做了对齐：

- **槽位 1～3（一级菜单常驻直显）**：打开 Claude Science 左下角/输入框旁的模型菜单时，**无需展开即可直接点选的 3 个黄金位置**（内部映射为 `claude-opus-5-9`、`claude-sonnet-5`、`claude-haiku-4-10`）。建议放你每天最高频使用的 3 个模型。
- **槽位 4～10（「更多模型 / More models」展开列表）**：自动收纳在同一个菜单的「更多模型」子列表里，点一下就能随时切换。适合放备用线路、特定领域模型或对比验证模型。
- **名称自由**：通过本地 Bridge 动态加载菜单时，**模型显示名没有长度上限**。你可以在控制台「模型菜单」页用 `↑ / ↓` 随时调整顺序，也可以把名字改成自己顺眼的备注（如 `Gemini 4 主力`、`DeepSeek 快刷`）；即使保持默认，Bridge 也会自动把 `gemini-4-argon` 这类裸代号美化成可读标题，防止被客户端隐藏。

---

### 5.2 给 Claude Science 选模型的 3 条硬标准

Claude Science 不是纯聊天窗口——它在做科研任务时会自动连续执行 **读写本地文件、运行 Python / R 数据分析内核、调用终端命令、读取图表截图**。因此在勾选模型时，请优先看这三点：

1. **工具调用（Tool Calling）必须稳**：这是第一优先级。模型需要连续输出严格的 JSON 工具参数来跑代码和改脚本；太弱的小参数模型容易出现“嘴上说改好了但没调工具”或工具参数报错。
2. **主力槽位尽量带读图能力（Vision）**：科研过程经常要分析报错截图、训练 Loss / ROC 曲线、论文公式截图或显微镜图。**顶层槽位 1 强烈建议放支持多模态读图的模型**，这样随时拖图片进去都不会报 `400` 错误。
3. **上下文窗口建议 ≥ 128K**：读整篇英文 PDF 文献、长脚本与多轮实验输出非常吃上下文；尽量避开仅支持 8K～32K 的早期旧模型。

---

### 5.3 直接抄作业：两套常见槽位排布方案

#### 方案 A：聚合 API / 多模型服务商用户（推荐勾选 5～8 个槽位）
如果你使用的服务商同时提供 Claude、Gemini、GPT、DeepSeek 等多个模型，可以一次性把常用阵容全挂上，不用反复进后台改配置：

| 槽位位置 | 建议分工 | 选型思路与代表模型 | 什么时候切到它？ |
| --- | --- | --- | --- |
| **顶层 1（默认主力）** | 全能多模态均衡旗舰 | 支持看图 + 工具调用极稳的主力（如 `Claude Sonnet` 最新代、`Gemini` 旗舰、`GPT` 旗舰） | **90% 的日常工作默认用它**：写分析代码、看实验配图、整理文献笔记 |
| **顶层 2（重度攻坚）** | 顶配深度推理旗舰 | 你账号里推理上限最高的模型（如 `Claude Opus` 最新代、`o3` 等） | 遇到复杂统计建模、数学公式推导、跨文件疑难 Bug 排查时切过来 |
| **顶层 3（高频省钱）** | 高速低成本模型 | 速度快、单价低的模型（如 `DeepSeek` Chat/Flash、`Gemini Flash`、`GPT mini`） | 批量清洗 CSV 格式、润色简单段落、文献初筛时切过来省额度 |
| **更多 4～10（专项/灾备）** | 跨家族备选与视觉专项 | 例如专门识别中文图表的 `Kimi-K2.6` / `Qwen-VL`、另一家上游的同级旗舰等 | 某条上游模型偶发拥堵限流（`429`/`502`）或想交叉验证结论时，在菜单里秒切 |

#### 方案 B：国内直连高性价比组合（硅基流动 / DeepSeek / 阿里云百炼）
如果你主要使用国内直连平台，推荐经典的「1 视觉 + 1 推理 + 1 快刷」核心三件套（有需要可继续往第 4～10 槽位加备选）：

1. **顶层 1（带看图主力）**：`Pro/moonshotai/Kimi-K2.6` 或 `Qwen3-VL` / `qwen-vl-max` —— 负责日常对话与所有包含图片、公式截图、论文三线表的任务。
2. **顶层 2（深度推理）**：`deepseek-reasoner` —— 负责实验方案设计、算法逻辑推导。
3. **顶层 3（日常代码快刷）**：`deepseek-chat` —— 极低成本跑常规 Python / R 数据处理脚本。

---

### 5.4 三个最容易踩坑的细节（配好一次省心半年）

- **纯文本模型遇到图片报错怎么办？**  
  如果你当前选中的是 `deepseek-chat` 等不支持看图的纯文本模型，而对话历史里刚好有图片，Bridge 默认开启了**视觉自动兜底（`image_fallback_mode = auto`）**：只要你的槽位列表里至少配了 1 个视觉模型（如 Gemini / GPT-4o / Kimi-K2.6 / Qwen-VL），带图的那一轮请求会自动借用视觉模型完成，不报错不断流；如果你完全没有配置任何视觉模型，请在 Provider 编辑页把「图片输入」设为 **`忽略图片 (omit)`**。
- **「OpenAI 兼容翻译」还是「Anthropic 原生透传」？**  
  - 标准 DeepSeek 官方、硅基流动、OpenAI 官方及绝大多数 `/v1/chat/completions` 聚合站：选 **`OpenAI 兼容翻译`**。
  - 如果服务商明确支持 Anthropic 原生 `/v1/messages` 接口：优先选 **`Anthropic 原生透传`**，工具调用与流式响应最原生。
- **改完模型槽位后怎么让 Claude Science 菜单立刻刷新？**  
  在 `http://127.0.0.1:9876/dashboard` 保存修改后，直接点击控制台顶部的 **「⟳ 重启 Claude Science」** 按钮即可——脚本会自动清除客户端缓存并加载你最新的 1～10 号槽位。

---

## 6. 如何验证安装与真实推理是否成功

### 6.1 运行自动健康检查

如果你克隆了本仓库，可随时运行只读验证模式：

```bash
./install-macos.sh --verify-only
```

或者在终端执行以下两条只读检查命令：

```bash
curl -fsS http://127.0.0.1:9876/health
curl -fsS http://127.0.0.1:9876/v1/models
```

### 6.2 验证真实第三方模型调用（填好 API Key 后）

填好 API Key 后，不仅要看本地 `/health` 返回 `ok`，还要确认真实模型推理能跑通：

1. 在 `http://127.0.0.1:9876/dashboard` 点击 **「一键测试」**，或在终端发送一条最小测试消息：
   ```bash
   curl -fsS http://127.0.0.1:9876/v1/messages \
     -H 'Content-Type: application/json' \
     -d '{"model":"claude-opus-5-9","max_tokens":32,"messages":[{"role":"user","content":"请只回复 OK"}]}'
   ```
2. 查看最近请求日志，确认请求已命中外部模型并返回 `200`（日志不会暴露你的 API Key）：
   ```bash
   curl -fsS http://127.0.0.1:9876/api/recent-requests
   ```

---

## 7. 如何卸载

如果不再需要本地桥接服务，运行卸载脚本即可停止后台 LaunchAgent 并清理本项目创建的桥接配置，**默认完整保留你的科研项目文件（`~/.claude-science/workspaces` 与 `artifacts`）以及 CC Switch 数据库**：

```bash
./uninstall.sh
```

若希望先预览将删除哪些路径：

```bash
./uninstall.sh --dry-run
```

详细卸载与完全移除说明请见 [docs/uninstall.md](docs/uninstall.md)。

---

## 8. 官方与上游软件下载来源清单

本安装器严格限制仅访问以下官方与上游地址（详见 `versions/manifest.json`）：

- **Claude Science 官方页面**：`https://claude.com/product/claude-science`
- **Claude Science Apple Silicon 安装包**：`https://downloads.claude.ai/claude-science/latest/mac-arm64.dmg`（校验 Anthropic Apple 公证签名 `TeamIdentifier=Q6L2SF6YDW`）
- **Claude Science Intel 安装包（参考）**：`https://downloads.claude.ai/claude-science/latest/mac-x64.dmg`
- **API Bridge 上游发行页**：`https://github.com/Jyx0208/claude-science-api-bridge/releases`（校验 GitHub Release 提供的 SHA-256 Digest）
- **CC Switch 官方发行页**：`https://github.com/farion1231/cc-switch/releases`（校验 GitHub Release SHA-256 Digest 及对应官方 tag 归档 SHA-256）

---

## 9. 文档与自动化测试

- [故障排查指南](docs/troubleshooting.md)
- [环境恢复指南](docs/recovery.md)
- [版本升级指南](docs/upgrade.md)
- [卸载与清理说明](docs/uninstall.md)
- [CC Switch 兼容补丁说明](patches/README.md)
- [测试过的版本与 Schema 清单](versions/manifest.json)

运行本项目自带的静态检查与安全保护测试套件：

```bash
./tests/run-tests.sh
```

## 许可证

MIT License，详见 [LICENSE](LICENSE)。
