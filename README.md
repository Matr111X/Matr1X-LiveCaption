# Matr1X LiveCaption 2.2.4 · 8-bit

Apple Silicon · macOS 26+。菜单栏实时字幕、双语翻译、本地视频转字幕和 SRT / TXT 导出。

[独立安装包及说明](https://github.com/Matr111X/Matr1X-LiveCaption/releases/tag/v2.2.4) · [应用源码](standalone/src)

使用预编译版请下载 DMG。应用为本地签名，未经 Apple 公证。首次采集系统音频需要在系统设置中授权。语音识别在本机运行；Apple 翻译需要语言包，DeepSeek 翻译会发送字幕文本，需自行配置密钥，密钥保存在本机钥匙串。

实时字幕默认启用极速模式，可在开始前关闭。预热解码器、提前显示短草稿，定稿恢复完整编码窗口；草稿可能修订，不写入导出文件。用 `python3 latency.py "out/Matr1X LiveCaption.app" fast` 回放俄、日、德测试音频，测量本地首稿，不含网络翻译。

极速模式还会复用相同文本的翻译结果：定稿文本若已在前一草稿翻译过，直接复用，省去定稿的一次联网请求。用 `python3 test_translate.py "out/Matr1X LiveCaption.app" src/engine.py m1stream`（本地 SSE 服务器，不产生费用）验证缓存复用。

## 源码与构建

首次启动从 [Hugging Face](https://huggingface.co/mlx-community/whisper-large-v3-turbo-8bit/resolve/62103fc276a35fdc76e318f314d8ff47987fba89/model.safetensors) 下载或导入 864 MB 的模型。校验 SHA-256 后存放在 `~/Library/Application Support/Matr1X LiveCaption/WhisperTurbo-8bit-v1`，更新应用不需要重复下载。DeepSeek 密钥框支持 ⌘V 或「粘贴」，不会自动读取剪贴板。

- `standalone/src/`：Swift 应用、菜单、钥匙串、Python 识别引擎及资源。
- `standalone/dmg.py`、`Labels.swift`：安装窗口和系统字体排版。`icon.py` 使用主目录下的 `M1X-5-final.svg`；仓库也附有图标成品。
- `standalone/build-full.sh`、`prepare.py`、`test.py` 及验证脚本：本地构建、签名和检查。

这是源码快照，不含模型、Python 运行时或签名材料。构建需要 macOS 26 SDK 和 Swift 工具链，并按以下约定准备本地依赖：

1. 根目录 `.pack` 建立 Python 环境，安装 Pillow、imageio-ffmpeg、dmgbuild。`standalone/runtime` 放置可迁移的 arm64 CPython 3.12.16（含 bin 和 lib），安装 mlx==0.33.0、onnxruntime==1.32.0、tiktoken、numba、scipy、huggingface_hub、more-itertools、certifi，以及 mlx-whisper==0.4.3（--no-deps）。
2. `prepare.py` 复制 `~/.hermes/matr1xvoice/silero_vad.onnx`，不打包 Whisper 权重或字级对齐依赖。可调整 VAD 路径，运行时无需 Hermes。
3. 将钥匙串中自己的代码签名身份 SHA-1 指纹写入根目录 `signer.sha1`（40 位大写十六进制，末尾换行）。发布前核对第三方授权文件。
4. 在 `standalone` 下先准备 `$TMPDIR/m1{ja,ru,de}.aiff` 对应日、俄、德语短句。首次运行 `bash build-full.sh` 如因未导入模型退出，执行 `"out/Matr1X LiveCaption.app/Contents/MacOS/LiveCaption" --install-model /path/to/model.safetensors` 后重跑，验证通过再执行 `../.pack/bin/python dmg.py`。`verify-full.sh` 还依赖本机已安装的参考应用及下载目录中的镜像。
