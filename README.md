# Matr1X LiveCaption

> **Mac 上正在播放什么，字幕就实时落在屏幕底部。** Apple Silicon 原生菜单栏应用，本机离线识别，可选翻译成简体中文。

![macOS 26+ · Apple Silicon](https://img.shields.io/badge/macOS%2026%2B-Arm64-000000?style=flat-square&logo=apple&logoColor=white)
[![Version 2.3.4](https://img.shields.io/badge/version-2.3.4-EAC88D?style=flat-square)](https://github.com/Matr111X/Matr1X-LiveCaption/releases/tag/v2.3.4)
![Whisper large-v3-turbo 8-bit](https://img.shields.io/badge/ASR-Whisper%20Turbo%208--bit-4B5CC4?style=flat-square)
![Audio stays on-device](https://img.shields.io/badge/audio-on--device-2E8540?style=flat-square)
![Personal build](https://img.shields.io/badge/build-local--signed%20%C2%B7%20not%20notarized-555555?style=flat-square)

**⚡ 流式草稿** · **🌍 自动语种识别** · **🔒 默认离线** · **💬 本地 / 混合 / 模型三种翻译**

---

## ✨ 功能特性

| 功能 | 说明 |
|---|---|
| 🎙 **实时字幕** | 捕获 Mac 正在播放的系统音频（不录麦克风），菜单栏白色 M1X 图标或 `⌃⌥L` 起停；屏幕底部悬浮字幕层 |
| ⚡ **极速流式** | 默认开启：预热解码器，短上下文先出草稿（可能修订），停顿后定稿恢复完整编码窗口；草稿不进入计数与缓存 |
| 🌍 **17 种源语言** | 自动检测或手动指定 `en ja ru ko de fr it es pt nl pl sv tr uk ar hi zh` |
| 🎬 **本地视频** | 从菜单导入本地视频，ffmpeg 抽取音轨，以常规精度生成字幕 |
| 🌐 **五种翻译方式** | 本地翻译（内置 Qwen2.5-1.5B，离线零成本）· 混合翻译（本地先出译文，DeepSeek 再校正）· 模型翻译（六家模型，OpenAI 兼容，SSE 流式）· Apple 离线 · 仅原文 |
| 🔑 **每模型独立密钥** | 右上角钥匙图标打开面板，`⌘V` 或「粘贴」保存；存于本机钥匙串，不随安装包迁移；已设置时菜单图标显示金色实心钥匙 + 绿点 |
| 🪟 **字幕外观** | 双语开关、字号 21–37 pt、背景 0–100%、拖动定位（位置持久化）、预览字幕 |
| 🛡 **数据边界** | 音频全程留在本机；联网翻译只在确认弹窗后发送字幕草稿、定稿与上句文本，不发送音频 |
| 🔄 **检查更新** | 面板底部显示版本号 +「检查更新」，用本机 `gh` CLI 读取最新 release tag |

## 🖼️ 效果演示

![Matr1X LiveCaption 菜单面板：翻译方式、源语言、极速实时字幕、双语字幕、字幕样式、本地视频、检查更新](docs/menu-panel.png)

**菜单面板**（v2.3.4）：翻译方式、源语言、极速开关、双语字幕与字幕样式；右上角是密钥图标（金色实心 + 绿点表示当前模型已设置密钥）和退出按钮，底部为版本号与「检查更新」。截图由 `--check` 模式直接渲染，可用同一条命令重新生成。

**悬浮字幕层**示意（实际为屏幕底部的半透明浮动面板）：

```text
┌──────────────────────────────────────────────┐
│  世界の言葉を、あなたの言葉に。              ← 原文（较小，白色）
│  用中文，看懂世界。                          ← 译文（金色，较大）
└──────────────────────────────────────────────┘
   默认位于主屏底部 · 未启用拖动时 5 秒后自动隐藏
```

> 📷 悬浮字幕演示 GIF 待补；可先用「字幕样式 → 预览字幕」查看实际排版效果。重新生成面板图：`"out/Matr1X LiveCaption.app/Contents/MacOS/LiveCaption" --check`，输出到 `$TMPDIR/M1X-menu-test.png`。

## 📦 安装

### 环境要求

| 项目 | 要求 |
|---|---|
| 芯片 | Apple Silicon（arm64） |
| 系统 | macOS 26 或更高 |
| 空间 | 约 2 GB（DMG 约 147 MB + 语音模型 864 MB + 本地翻译模型 840 MB，后两者按需下载） |
| 网络 | 仅首次下载模型与使用联网翻译时需要 |

### 安装步骤

1. 从 [Releases v2.3.4](https://github.com/Matr111X/Matr1X-LiveCaption/releases/tag/v2.3.4) 下载 [`Matr1X-LiveCaption-2.3.4-arm64.dmg`](https://github.com/Matr111X/Matr1X-LiveCaption/releases/download/v2.3.4/Matr1X-LiveCaption-2.3.4-arm64.dmg)（源码包为同名 `-source.zip`）。
2. 打开 DMG，把 `Matr1X LiveCaption.app` 拖进 `Applications`，替换旧版后推出映像。
3. 从「应用程序」启动，点击菜单栏白色 M1X 图标；按提示在「系统设置 → 隐私与安全性 → 录屏与系统录音」授权，必要时退出重开。受保护的视频可能没有音频。
4. 首次开始字幕时下载 864 MB 语音模型——也可在弹窗里选「从本地导入…」，或命令行导入：

   ```bash
   "/Applications/Matr1X LiveCaption.app/Contents/MacOS/LiveCaption" --install-model /path/to/model.safetensors
   ```

   权重下载自 [Hugging Face](https://huggingface.co/mlx-community/whisper-large-v3-turbo-8bit/resolve/62103fc276a35fdc76e318f314d8ff47987fba89/model.safetensors)，经 SHA-256 校验后保存到 `~/Library/Application Support/Matr1X LiveCaption/WhisperTurbo-8bit-v1`，升级应用无需重新下载。
5. 需要联网翻译（模型翻译 / 混合翻译）时，在钥匙面板填入对应模型的 API Key。

6. 本地翻译 / 混合翻译需要内置翻译模型（约 840 MB），首次选择时按提示下载到 `~/Library/Application Support/Matr1X LiveCaption/Qwen2.5-1.5B-4bit`，下载自 `mlx-community/Qwen2.5-1.5B-Instruct-4bit`。

> ⚠️ 安装包是本地签名、未经 Apple 公证的个人构建。在别的 Mac 上可能被 Gatekeeper 拦截——请先核对来源与 SHA-256，不要关闭系统安全保护。

## 🚀 快速开始

**开始 / 停止**：菜单栏图标 →「开始实时字幕」，或按 `⌃⌥L`；再按一次即停止。运行中不能切换翻译方式、源语言和极速开关（重启后保留选择）。

### 翻译方式

| 方式 | 面板选项 | 联网 | 说明 |
|---|---|---|---|
| 本地翻译 | 本地翻译 | 否 | 内置 Qwen2.5-1.5B（4-bit，约 840 MB），完全离线、零成本、无需密钥 |
| 混合翻译 | 混合翻译 | 是 | 本地 Qwen 先出译文（快），DeepSeek Flash 再校正成更地道的终稿 |
| 模型翻译 | 模型翻译 ▸（子菜单选具体模型） | 是 | OpenAI 兼容接口，经确认后发送字幕文本，按量计费，需自备密钥 |
| Apple 离线 | Apple 离线 | 否 | 需在「系统设置 → 语言与地区」下载源语言与简体中文语言包 |
| 仅原文 | 仅原文 | 否 | 自动识别语言，语音与文字都留在本机（新用户默认） |

| 提供方 | 面板名 | 模型 ID | 接口主机 |
|---|---|---|---|
| DeepSeek | DeepSeek Flash（默认） | `deepseek-v4-flash` | `api.deepseek.com` |
| DeepSeek | DeepSeek Pro | `deepseek-v4-pro` | `api.deepseek.com` |
| OpenAI | GPT-4o mini | `gpt-4o-mini` | `api.openai.com` |
| Moonshot | Kimi (Moonshot) | `moonshot-v1-8k` | `api.moonshot.cn` |
| 智谱 | GLM-4-Flash (智谱) | `glm-4-flash` | `open.bigmodel.cn` |
| 通义 | Qwen Turbo (通义) | `qwen-turbo` | `dashscope.aliyuncs.com` |

> 提供方清单在 [`standalone/src/Provider.swift`](standalone/src/Provider.swift)，全部走 OpenAI 兼容的 `/v1/chat/completions`。API 报 unknown model 时改这里的模型 ID，不用动请求代码。

### 配置 API Key

1. 翻译方式选一个联网模型，点面板右上角钥匙图标。
2. 顶部选择提供方，点「粘贴」或按 `⌘V` 保存——应用不会自动读取剪贴板。
3. 状态胶囊显示 已设置 / 未设置 与模型 ID；密钥按模型分别存入登录钥匙串。旧的 `deepseek` 条目在首次加载时迁移为 `deepseek-flash`。

### 字幕样式

展开「字幕样式」可调 字号 / 背景不透明度，开关「拖动字幕位置」，或点「预览字幕」；「双语字幕」控制是否同时显示原文。拖动后的位置持久化，且拖动模式不会自动隐藏。

### 检查更新

面板左下角显示 `v2.3.4`（读自 `CFBundleShortVersionString`）。「检查更新」依赖本机已安装并登录的 `gh`，未安装时会提示「无法检查更新」。

## 🛠️ 技术栈与架构

| 层 | 选型 |
|---|---|
| 界面 | Swift 5 · SwiftUI + AppKit（`LSUIElement` 菜单栏应用，`NSPanel` 悬浮字幕层） |
| 音频采集 | ScreenCaptureKit（`capturesAudio`，48 kHz 单声道，排除本应用音频，不录麦克风） |
| 解码 | FFmpeg 9.0（arm64 独立可执行，经 `imageio-ffmpeg` 获取） |
| 语音识别 | Whisper large-v3-turbo · 8-bit（`mlx-community/whisper-large-v3-turbo-8bit`，MLX / `mlx-whisper` 0.4.3） |
| 模型校验 | 固定 863,659,156 字节 + SHA-256 `1dffa280…3629df` + 8-bit 配置 |
| VAD | Silero VAD ONNX · ONNX Runtime 1.32（单线程 CPU） |
| 翻译 | 本地 Qwen2.5-1.5B 4-bit（MLX / `mlx-lm`）· Apple Translation 框架 · OpenAI 兼容 `/v1/chat/completions`（SSE 流式） |
| 运行时 | 自包含 arm64 CPython 3.12.16（`python-build-standalone`，`-I -B` 启动） |
| 密钥 | macOS 钥匙串 |
| 打包 | `swiftc` + `codesign` + `dmgbuild`（Pillow 生成安装窗口背景） |

```mermaid
flowchart LR
    A["系统音频 / 视频文件"] --> B["ScreenCaptureKit / ffmpeg"]
    B -->|"16 kHz f32 PCM"| C["engine.py · Silero VAD 分段"]
    C --> D["MLX Whisper Turbo 8-bit"]
    D -->|"草稿 draft / 定稿"| E{"翻译方式"}
    E -->|"仅原文"| F["字幕行 JSON"]
    E -->|"Apple 离线"| G["TranslationSession"]
    E -->|"本地 / 混合草稿"| J["Qwen2.5-1.5B · MLX"]
    E -->|"模型翻译 / 混合终稿"| H["OpenAI 兼容 API"]
    G --> F
    J --> F
    H --> F
    F -->|"stdout 每行一条"| I["Swift 悬浮字幕层"]
```

**设计要点**

- **进程隔离**：菜单宿主（Swift）、识别引擎（Python）、解码（ffmpeg）三进程；密钥经 stdin 首行传入，不出现在命令行参数或环境变量里（接口 URL 与模型 ID 走环境变量）。
- **草稿与定稿**：草稿把 `n_audio_ctx` 收到 550、采样窗口缩到 3–12 秒以压低首稿延迟，定稿恢复完整窗口；只有定稿进入行计数与翻译缓存。待处理草稿积压时直接丢弃过期草稿，不阻塞音频管道。
- **翻译缓存**：极速模式下定稿文本若已在前一草稿中翻译过，直接复用译文，省一次联网请求（最多保留 8 条）。
- **模型与 App 分离**：权重不在包内（包体 < 500 MB），升级不触发重下；启动前校验大小、SHA-256 与 8-bit 配置。
- **非模态面板**：密钥面板用 `NSPanel` + `makeKeyAndOrderFront`，不用 `runModal`——否则菜单栏应用会整体卡死。

## 🧪 源码构建与测试

本仓库是源码快照：**不含**模型、Python 运行时、签名材料和测试音频。

### 仓库结构

| 路径 | 内容 |
|---|---|
| `standalone/src/` | Swift 应用（菜单、钥匙串、密钥面板、模型、提供方）、Python 识别引擎 `engine.py`、图标与第三方授权文件 |
| `standalone/dmg.py` · `Labels.swift` | 安装窗口排版与 DMG 构建；`icon.py` 使用根目录 `M1X-5-final.svg` 生成图标 |
| `standalone/build-full.sh` · `prepare.py` · `test.py` · `verify-full.sh` | 本地构建、依赖整理、签名与检查 |
| `docs/menu-panel.png` | 菜单面板截图（`--check` 渲染，随界面改动重生成） |

### 准备本地依赖

1. 在仓库根目录创建 `.pack` 虚拟环境，安装 `Pillow`、`imageio-ffmpeg`、`dmgbuild`。
2. `standalone/runtime` 放入可迁移的 arm64 CPython 3.12.16（含 `bin/` 与 `lib/`），安装 `mlx==0.33.0`、`onnxruntime==1.32.0`、`tiktoken`、`numba`、`scipy`、`huggingface_hub`、`more-itertools`、`certifi`，以及 `mlx-whisper==0.4.3`（`--no-deps`）。
3. `prepare.py` 会从 `~/.hermes/matr1xvoice/silero_vad.onnx` 复制 VAD 模型（可改路径），并裁剪运行时（去掉 pip、numba/llvmlite、scipy 与字级对齐依赖）；运行时不需要 Hermes。
4. 把代码签名身份的 SHA-1 指纹写入根目录 `signer.sha1`（40 位大写十六进制 + 末尾换行）。
5. 在 `standalone` 下准备 `$TMPDIR/m1{ja,ru,de}.aiff`（日、俄、德语短句）与 `m1stream.aiff`（翻译链路测试用）。
6. 发布前核对第三方授权文件（[`standalone/src/ThirdParty.txt`](standalone/src/ThirdParty.txt)）。

### 构建

```bash
cd standalone
bash build-full.sh      # 组装 out/Matr1X LiveCaption.app，签名并运行 test.py
```

首次因未导入模型退出时：

```bash
"out/Matr1X LiveCaption.app/Contents/MacOS/LiveCaption" --install-model /path/to/model.safetensors
bash build-full.sh
```

生成 DMG：

```bash
../.pack/bin/python dmg.py
```

### 测试与验证

```bash
# 便携运行时、离线推理、多语言输入
python3 test.py "out/Matr1X LiveCaption.app"

# 流式首稿回放（本地识别，不联网）
python3 latency.py "out/Matr1X LiveCaption.app" fast

# 翻译链路与缓存复用（本地 SSE 假服务器，不产生费用）
python3 test_translate.py "out/Matr1X LiveCaption.app" src/engine.py m1stream

# 检查模型就绪与认证身份
"out/Matr1X LiveCaption.app/Contents/MacOS/LiveCaption" --check

# DMG 校验（依赖本机已安装的参考应用与 ~/Downloads 中的镜像）
bash verify-full.sh
```

> `latency.py` 只测本地首稿时间，不含网络翻译；不要把 PCM 回放数字当成端到端翻译延迟。

## 🗺️ Roadmap

- [x] 独立 8-bit 语音模型，升级保留、不重下
- [x] 极速流式字幕（草稿 / 定稿双窗口）
- [x] 多翻译提供方与每模型独立密钥（6 家，OpenAI 兼容）
- [x] 非模态密钥面板、状态胶囊、检查更新
- [x] 菜单面板截图（`docs/menu-panel.png`）
- [ ] 悬浮字幕演示 GIF
- [ ] 字幕历史与导出（当前版本不保存字幕文件）
- [ ] Developer ID 签名与 Apple 公证分发
- [x] 本地翻译模型（Qwen2.5-1.5B 4-bit）

欢迎在 Issue 里提想法。

## 🤝 贡献

个人项目，仓库目前私有、未做公开分发。欢迎通过 Issue 反馈问题或提交 PR：

1. Fork 并从 `main` 切分支：`git checkout -b fix/xxx`
2. 改动后跑 `bash build-full.sh` 与「测试与验证」里的命令
3. 发起 PR，说明动机、影响范围与验证方式

- 改翻译提供方 → [`standalone/src/Provider.swift`](standalone/src/Provider.swift)
- 改流式与延迟策略 → 先用 `latency.py` 建立基线
- 改菜单与界面 → 保持非模态规则，并检查面板截图

## 📄 许可与致谢

项目本身**未声明开源许可证**（仓库无 `LICENSE` 文件），保留所有权利；安装包面向个人安装与备份，不用于公开分发。

第三方组件（完整清单见 [`standalone/src/ThirdParty.txt`](standalone/src/ThirdParty.txt)）：

- Whisper（OpenAI，MIT）与 MLX 8-bit 权重 `mlx-community/whisper-large-v3-turbo-8bit`
- MLX / MLX Whisper（Apple，MIT）
- Silero VAD（MIT）与 ONNX Runtime（Microsoft，MIT）
- CPython 3.12.16（PSF，`python-build-standalone`）
- FFmpeg 9.0（GPL，经 `imageio-ffmpeg` 分发）

图标与视觉素材：`M1X-5-final.svg`、[`standalone/src/LiveCaption.icns`](standalone/src/LiveCaption.icns)。
