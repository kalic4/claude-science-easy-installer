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

> **提示**：
> - 脚本会**优先安装并启动核心的 Claude Science + API Bridge（`http://127.0.0.1:9876/dashboard`）**；若本机安装了编译环境，随后会自动构建可选的兼容版 `CC Switch.app`（首次编译约需 4～7 分钟；若本机未装 Homebrew/Rust 则自动跳过，不影响正常使用）。
> - 如果打不开 `http://127.0.0.1:9876/dashboard`（提示 `127.0.0.1 拒绝了连接请求`），直接在终端运行一键修复命令即可拉起服务：
>   ```bash
>   curl -fsSL https://raw.githubusercontent.com/kalic4/claude-science-easy-installer/main/install-macos.sh | bash -s -- --repair-bridge
>   ```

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

1. 在控制台左侧或顶部的 **Providers** 区域点击添加供应商，填入你自己的 **API Key** 与 **Base URL** 并点击 **「保存并切换」**。
2. 点击工具栏上的 **「⚡ 一键生成三套推荐配置」** 按钮：Bridge 会自动扫描该渠道的模型列表，为你一键生成 **「原版 Claude 家族 / 跨家族全能均衡 / 极致性价比」** 三套现成配置卡片，并自动同步到 **CC Switch** 的独立 `Claude Science` 面板！
3. 平时无论是在 Bridge 控制台点击卡片，还是在 **CC Switch → `Claude Science` 面板**点一下切换按钮，即可随时在这三套阵容之间一键切换（点击「⟳ 重启 Claude Science」即可立即刷新客户端模型下拉菜单）。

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

### 5.3 直接抄作业：按「原版 Claude 家族 / 跨代全能均衡 / 极致性价比」三套最新模型推荐

结合当前最新一代主力模型（**Claude 5.5 与 Fable 5.2、GPT-6.2 Astra/Sol、Gemini 4 Carbon/Argon/Neon、DeepSeek V4 Pro/V4.1-Flash、Kimi K3.1 Pro、Qwen4-Max**），你可以根据手头的 API 渠道按下面三套方案直接对号入座：

#### 路线一：【原版 Claude 家族流】（工具契合度天花板，科研最省心）
- **适用人群**：接入了包含最新 Claude 5.5 / Fable 系列的聚合或原生渠道，希望获得与 Claude Science 官方设计 100% 契合的工具编排、自适应思考（Adaptive Thinking）与 1M 上下文体验。（若上游支持 `/v1/messages`，建议协议选 **Anthropic 原生透传**）。

| 菜单槽位 | 推荐模型 | 分工定位与选型依据 |
| --- | --- | --- |
| **顶层 1（默认主力）** | `claude-sonnet-5-5` | **85% 日常科研首选工作马**：1M 上下文 + 128K 输出 + 原生视觉，代码与连续工具调用接近 Opus 5.5，但响应更快、价格减半 |
| **顶层 2（重度攻坚）** | `claude-opus-5-5` | **复杂工程与长程分析主力**：跨多脚本重构、复杂统计/生信流水线搭建、长篇文献综述架构 |
| **顶层 3（轻量快刷）** | `claude-haiku-5-5` | **极速低价助手**：同样支持 1M 上下文与读图，单价仅约 Sonnet 的 1/20，专门跑数据清洗、格式转换、摘要提取 |
| **更多 4（理论王牌）** | `claude-fable-5-2` | **极限科学推理与高阶数学**：遇到复杂公式推导、实验假设设计或审稿人硬核质疑时切出来攻坚 |
| **更多 5（同系灾备）** | `claude-opus-5` / `claude-sonnet-5` | 高峰期 `5.5` 并发拥堵时一键无缝回退续跑 |

---

#### 路线二：【跨家族全能均衡流】（取各家最新王牌之长 + 跨厂商容灾）
- **适用人群**：使用多模型聚合服务，希望编码、高阶数理、超长多模态文献各自调用当下最强家族，且单一上游波动时秒切不中断。

| 菜单槽位 | 推荐模型 | 分工定位与选型依据 |
| --- | --- | --- |
| **顶层 1（稳健中枢）** | `claude-sonnet-5-5`（或编码偏爱速度选 `gemini-4-neon`） | Claude Science 的系统提示词与工具协议天然适配 Claude，放在一号位日常跑 Python/R 最稳 |
| **顶层 2（数理/工程双核）** | `gpt-6.2-astra` 或 `claude-fable-5-2` | `GPT-6.2 Astra` 强于高阶数学证明与自治软件工程，`Fable 5.2` 强于长链路科学推演，专啃硬骨头 |
| **顶层 3（多模态文献）** | `gemini-4-carbon`（或 `gemini-4-argon` / `gemini-4-neon`） | Gemini 4 代原生全模态与百万级 PDF / 密集实验组图对比能力极强，`Neon` 则兼具编码高速度 |
| **更多 4～8（专项与备选）** | `claude-opus-5-5`、`gpt-6.2-sol`、`deepseek-v4.1-flash`、`kimi-k3.1-pro` / `qwen4-max` / `grok-4.7` | `GPT-6.2 Sol` 作高性价比均衡备选；`DeepSeek-V4.1-Flash` 跑高频批处理；`Kimi K3.1 Pro` / `Qwen4-Max` 识别中文图表；`Grok 4.7` 做独立视角交叉验证 |

---

#### 路线三：【极致性价比流】（好钢用在刀刃上，高频跑批不心疼）
- **适用人群**：日常需要大量跑数据脚本、批量文献初筛的研究生与高频用户（兼顾国内直连与聚合渠道）。

| 菜单槽位 | 推荐模型 | 分工定位与选型依据 |
| --- | --- | --- |
| **顶层 1（省钱全能主力）** | `deepseek-v4.1-flash`（或 `gpt-6.2-sol` / `gemini-4-neon`） | `DeepSeek-V4.1-Flash` 具备 1M 上下文、KV 稀疏压缩高吞吐与原生多模态，成本仅为欧美顶配零头，可扛下 80% 日常代码与分析 |
| **顶层 2（性价比进阶推理）** | `deepseek-v4-pro`（国内直连）或 `claude-sonnet-5-5`（聚合按需） | 平时不烧昂贵顶配，仅在需要严谨多步工具编排或深度逻辑验证时切过来 |
| **顶层 3（毫秒级杂活档）** | `claude-haiku-5-5` 或 `gemini-4-hydrogen` | 写正则表达式、修 BibTeX 文献格式、段落润色翻译，秒回且几乎不花钱 |
| **更多 4（中文图表专项）** | `kimi-k3.1-pro` 或 `qwen4-max` | 3T / 2.4T MoE 新一代国产多模态旗舰，识别中文论文排版、三线表与实验截图准确且直连友好 |
| **更多 5（压箱底急救包）** | `claude-opus-5-5` 或 `gpt-6.2-astra` | 平时不动用；当低价主力连续两次没解出疑难 Bug 时切出来一锤定音 |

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
