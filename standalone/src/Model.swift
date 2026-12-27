import Cocoa
import CryptoKit

enum SpeechModel {
    static let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Matr1X LiveCaption/WhisperTurbo-8bit-v1")
    static let weights = root.appendingPathComponent("weights.safetensors")
    static let config = root.appendingPathComponent("config.json")
    static let settings = Data(#"{"n_mels":128,"n_audio_ctx":1500,"n_audio_state":1280,"n_audio_head":20,"n_audio_layer":32,"n_vocab":51866,"n_text_ctx":448,"n_text_state":1280,"n_text_head":20,"n_text_layer":4,"model_type":"whisper","quantization":{"group_size":64,"bits":8}}"#.utf8)
    static let source = URL(string:"https://huggingface.co/mlx-community/whisper-large-v3-turbo-8bit/resolve/62103fc276a35fdc76e318f314d8ff47987fba89/model.safetensors")!
    static let digest = "1dffa280543756dcdd5324250c811c2a1ba8654c363d7d0b1a5da2b1563629df"
    static var ready: Bool {
        (try? weights.resourceValues(forKeys:[.fileSizeKey]).fileSize) == 863659156 && (try? Data(contentsOf:config)) == settings
    }
    static func install(_ url:URL) throws {
        let data = try Data(contentsOf:url,options:.mappedIfSafe)
        guard data.count == 863659156, SHA256.hash(data:data).map({String(format:"%02x",$0)}).joined() == digest else { throw CocoaError(.fileReadCorruptFile) }
        try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)
        try data.write(to:weights,options:.atomic)
        try settings.write(to:config,options:.atomic)
    }
}

extension App {
    func prepareModel() {
        guard modelTask == nil, !SpeechModel.ready else {return}
        let a=NSAlert(); a.messageText="准备离线语音模型"
        a.informativeText="Whisper Turbo · 8-bit，约 864 MB。首次从 Hugging Face 下载，完成后可离线识别。应用升级会保留模型。也可以导入同版本的 model.safetensors。"
        a.addButton(withTitle:"下载模型");a.addButton(withTitle:"稍后");a.addButton(withTitle:"从本地导入…")
        NSApp.activate(ignoringOtherApps:true)
        let choice = a.runModal()
        if choice == .alertThirdButtonReturn {
            let panel=NSOpenPanel(); panel.allowsMultipleSelection=false
            guard panel.runModal() == .OK, let file=panel.url else {return}
            do { try SpeechModel.install(file); modelFinished(nil) } catch { modelFinished(error) }
        } else if choice == .alertFirstButtonReturn {
            status="正在下载模型 · 864 MB"; show("",status)
            let task=URLSession.shared.downloadTask(with:SpeechModel.source){url,response,error in
                do {
                    if let error { throw error }
                    guard let url,(response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
                    try SpeechModel.install(url)
                    DispatchQueue.main.async { self.modelFinished(nil) }
                } catch { DispatchQueue.main.async { self.modelFinished(error) } }
            }
            modelTask=task;task.resume()
        } else { status="尚未安装模型 · 开始时重试" }
    }
    func modelFinished(_ error:Error?) {
        modelTask=nil
        if let error {
            status="模型未安装 · 开始时重试"
            let a=NSAlert();a.messageText="模型下载或校验失败";a.informativeText=error.localizedDescription+" 可重新开始字幕或导入正确的模型文件。";a.runModal()
        } else { status="模型就绪 · 按 ⌃⌥L 开始字幕";show("",status) }
    }
}

enum TranslationModel {
    static let root = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/Matr1X LiveCaption/Qwen2.5-1.5B-4bit")
    static let weights = root.appendingPathComponent("model.safetensors")
    static var ready: Bool { ((try? weights.resourceValues(forKeys:[.fileSizeKey]).fileSize) ?? 0) > 500_000_000 }
}
