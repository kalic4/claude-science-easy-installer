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

1. 在控制台左侧或顶部的 **Providers** 区域点击添加或编辑供应商（如 DeepSeek、硅基流动 SiliconFlow Kimi、OpenAI 或自定义 OpenAI 兼容接口）。
2. 在网页密码框中填入你自己的 **API Key** 与 **Base URL**。
3. 点击 **「拉取模型列表」**，勾选你希望在 Claude Science 模型菜单中使用的模型，点击 **「应用并补丁菜单」**。
4. 打开 **CC Switch** 应用，切换到左侧独立的 **`Claude Science`** 面板，即可看到已同步的供应商卡片并随时一键切换。

---

## 5. 模型选择与科研场景搭配建议（初学者必读）

Claude Science 与普通聊天软件不同：它在科研工作流中会高频执行 **工具调用（Tool Calling，自动跑 Python/R、读写数据、终端命令）**、**超长上下文阅读（整篇 PDF 文献与实验日志）** 以及 **科研图表读图（Vision 多模态）**。选对模型能显著减少报错并大幅降低 API 开销。

### 5.1 按科研场景选模型

| 使用场景 | 推荐模型举例 | 读图能力 | Bridge 图片策略建议 | 适用原因 |
| --- | --- | --- | --- | --- |
| **全能科研主力（最省心）** | Claude Sonnet / Opus 系列、Gemini Pro / Argon 系列、`Pro/moonshotai/Kimi-K2.6`、`gpt-4o` / `gpt-4.1` | 支持 | `preserve`（保留图片） | 同时具备强工具调用、长上下文与看图能力，拖入实验曲线图、报错截图、显微镜图均可直接分析 |
| **高性价比代码与数据处理** | `deepseek-chat`、Gemini Flash、`gpt-4o-mini` | `deepseek-chat` 不支持看图；Flash / mini 支持 | 纯文本配 `auto`（设视觉兜底）或 `omit` | 价格极低、响应快，适合日常清洗 CSV/TSV、改写 Matplotlib/ggplot2 绘图脚本、段落翻译 |
| **复杂数学推导与实验设计** | `deepseek-reasoner`、`o3` / `o4-mini`、Claude Opus 系列 | 视具体模型而定 | 纯文本选 `omit`；多模态选 `preserve` | 适合统计检验方案设计、复杂公式推导、生信/物理/机器学习疑难 Bug 排查 |
| **中文图表 / 公式截图识别** | `Pro/moonshotai/Kimi-K2.6`、`Qwen3-VL` / `qwen-vl-max` | 支持 | `preserve`（保留图片） | 国内直连友好，对中文论文排版、复杂三线表与实验截图识别准确 |

### 5.2 推荐的「三槽位」菜单搭配法

Claude Science 的模型下拉菜单共有 **3 个槽位**（Bridge 会按顺序映射你勾选的前 3 个模型）。建议不要把 3 个槽位都填成同一个模型，而是按分工搭配：

1. **槽位 1（默认主力）**：放你最稳的**多模态旗舰模型**（如 Claude Sonnet/Opus、Gemini 旗舰或硅基流动 `Kimi-K2.6`）——日常对话、看科研配图、跑完整分析流程默认用它，不踩坑。
2. **槽位 2（深度攻坚）**：放**高阶推理或顶配模型**（如 Claude Opus、`deepseek-reasoner` 等）——遇到复杂建模、算法推导或长文综述结构设计时切过来。
3. **槽位 3（轻量快刷）**：放**便宜高速模型**（如 `deepseek-chat` 或 Flash 级模型）——批量处理文本格式、写简单小脚本、文献初筛时切过来省额度。

### 5.3 初学者避坑提示

- **纯文本模型防报错（重要）**：如果你用 `deepseek-chat` 等纯文本模型做主力，一旦对话里带了图片就会触发上游 `400` 报错。强烈建议在 Bridge 控制台开启 **`inline_image_policy = auto`** 并配置一个视觉模型作为 **视觉 Fallback**（平时走便宜的 DeepSeek，带图请求自动切到视觉模型处理）；若没有视觉模型，请将图片策略改为 **`omit`**。
- **优先选用原生 Anthropic 协议模式**：如果你的 API 服务商同时支持 Anthropic 原生接口（`/v1/messages`）和 OpenAI 兼容接口（`/v1/chat/completions`），在 Bridge 中优先将上游模式选为 **`anthropic`**，工具调用兼容性最佳；标准 DeepSeek / 硅基流动 / OpenAI 官方接口则选 **`openai`**。
- **保持思考链过滤开启**：部分推理模型会在正文里输出 `<think>...</think>` 标签，容易干扰代码提取；保持 Bridge 默认的隐藏 `reasoning_content` 策略即可。
- **多供应商一键切换**：可以在 Bridge 中分别保存「日常省钱（如 DeepSeek / 硅基流动）」与「攻坚主力」多套配置并同步到 **CC Switch 的 `Claude Science` 面板**，后续在 CC Switch 点一下就能切换，无需反复粘贴 Key。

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
     -d '{"model":"claude-opus-4-8","max_tokens":32,"messages":[{"role":"user","content":"请只回复 OK"}]}'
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
