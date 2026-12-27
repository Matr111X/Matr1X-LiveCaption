# Matr1X LiveCaption 2.0 · R5

Apple Silicon · macOS 26+。菜单栏实时字幕、双语翻译、本地视频转字幕和 SRT / TXT 导出。

[独立安装包及说明](https://github.com/Matr111X/Matr1X-LiveCaption/releases/tag/v2.0-r5) · [应用源码](standalone/src)

使用预编译版请下载 DMG。应用为本地签名，未经 Apple 公证。首次采集系统音频需要在系统设置中授权。语音识别在本机运行；Apple 翻译需要语言包，DeepSeek 翻译会发送字幕文本，需自行配置密钥，密钥保存在本机钥匙串。

## 源码与构建

R5 标签创建早于源码入库。请使用 main 分支或 Release 中的 `Matr1X-LiveCaption-2.0-R5-source.zip`，不要使用 GitHub 自动生成的标签归档。

- `standalone/src/`：Swift 应用、菜单、钥匙串、Python 识别引擎及资源。
- `standalone/dmg.py`、`Labels.swift`：安装窗口和系统字体排版。`icon.py` 使用主目录下的 `M1X-5-final.svg`；仓库也附有图标成品。
- `standalone/build-full.sh`、`prepare.py`、`test.py` 及验证脚本：本地构建、签名和检查。

这是源码快照，不含模型、Python 运行时或签名材料。构建需要 macOS 26 SDK 和 Swift 工具链，并按以下约定准备本地依赖：

1. 根目录 `.pack` 建立 Python 环境，安装 Pillow、imageio-ffmpeg、dmgbuild。`standalone/runtime` 放置可迁移的 arm64 CPython 3.12.16（含 bin 和 lib），安装 mlx==0.33.0、onnxruntime==1.32.0、tiktoken、numba、scipy、huggingface_hub、more-itertools、certifi，以及 mlx-whisper==0.4.3（--no-deps）。
2. `prepare.py` 从 `~/.hermes/matr1xvoice/model.path` 读取 MLX Whisper 模型目录（config.json、weights.safetensors、README.md），并从同级目录复制 silero_vad.onnx。可修改脚本中的资源路径；打包后无需 Hermes。
3. 将钥匙串中自己的代码签名身份 SHA-1 指纹写入根目录 `signer.sha1`（40 位大写十六进制，末尾换行）。发布前核对第三方授权文件。
4. 在 `standalone` 下执行 `bash build-full.sh`，再执行 `../.pack/bin/python dmg.py`。`verify-full.sh` 还依赖本机已安装的参考应用及下载目录中的镜像。
