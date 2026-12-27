import SwiftUI
import AppKit

final class KeyModel: NSObject, ObservableObject {
    @Published var provider: Provider
    @Published var hasKey: Bool
    @Published var key: String = ""
    @Published var value: String = ""
    @Published var message: String? = nil
    @Published var failed: Bool = false
    @Published var revealed: Bool = false
    @Published var copied: Bool = false
    @Published var testing: Bool = false
    @Published var testResult: (ok: Bool, text: String)? = nil
    init(provider: Provider, hasKey: Bool? = nil) {
        self.provider = provider
        let k = Credential.load(provider.id)
        self.hasKey = hasKey ?? (k != nil)
        self.key = k ?? ""
    }
    var maskedKey: String {
        let k = key.trimmingCharacters(in:.whitespacesAndNewlines)
        guard !k.isEmpty else { return "" }
        if k.count <= 8 { return String(repeating:"•", count: 8) }
        return String(k.prefix(3)) + String(repeating:"•", count: 8) + String(k.suffix(4))
    }
    func switchProvider(_ p: Provider) {
        provider = p
        let k = Credential.load(p.id)
        hasKey = k != nil; key = k ?? ""
        value = ""; message = nil; failed = false; revealed = false; copied = false; testing = false; testResult = nil
    }
    @objc func pickProvider(_ item: NSMenuItem) {
        if let id = item.representedObject as? String, let p = Providers.find(id) { switchProvider(p) }
    }
    func save() {
        let t = value.trimmingCharacters(in:.whitespacesAndNewlines)
        if let err = Credential.validate(t) { message=err; failed=true; return }
        if Credential.set(provider.id, t) == errSecSuccess {
            hasKey=true; key=t; value=""; revealed=false; copied=false; testResult=nil; message="已保存到钥匙串。"; failed=false
        } else { message="保存失败，请重试。"; failed=true }
    }
    func remove() {
        if Credential.delete(provider.id) == errSecSuccess {
            hasKey=false; key=""; value=""; revealed=false; testResult=nil; message="已移除密钥。"; failed=false
        } else { message="移除失败，请重试。"; failed=true }
    }
    func toggleReveal() { revealed.toggle() }
    func copyKey() {
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(key, forType:.string)
        copied = true
    }
    func testConnection() {
        let t = value.trimmingCharacters(in:.whitespacesAndNewlines)
        let k = t.isEmpty ? key : t
        guard !k.isEmpty else { message="请先输入或保存密钥。"; failed=true; return }
        testing = true; testResult = nil; message = nil
        guard let u = URL(string: provider.endpoint) else { testing=false; testResult=(false,"接口地址无效"); return }
        var req = URLRequest(url: u)
        req.httpMethod = "POST"; req.timeoutInterval = 25
        req.setValue("application/json", forHTTPHeaderField:"Content-Type")
        req.setValue("Bearer \(k)", forHTTPHeaderField:"Authorization")
        let body: [String:Any] = ["model": provider.model, "messages":[["role":"user","content":"ping"]], "max_tokens":1, "stream":false]
        req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        URLSession.shared.dataTask(with: req) { [weak self] data, resp, err in
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.testing = false
                if let e = err { self.testResult = (false, "连接失败：\(e.localizedDescription)"); return }
                if let r = resp as? HTTPURLResponse {
                    if r.statusCode == 200 { self.testResult = (true, "连接正常") }
                    else {
                        var msg = (r.statusCode == 401 || r.statusCode == 403) ? "密钥无效" : "错误 \(r.statusCode)"
                        if let d = data, let j = try? JSONSerialization.jsonObject(with: d) as? [String:Any],
                           let er = j["error"] as? [String:Any], let m = er["message"] as? String { msg = m }
                        self.testResult = (false, msg)
                    }
                }
            }
        }.resume()
    }
}

struct KeyField: NSViewRepresentable {
    @Binding var text: String
    func makeNSView(context: Context) -> NSView {
        let box = NSView(frame: NSRect(x:0,y:0,width:268,height:30))
        let field = KeyInput(frame: NSRect(x:0,y:2,width:200,height:26))
        field.placeholderString = "输入 API Key"
        field.pasteButton.frame = NSRect(x:206,y:0,width:62,height:30)
        field.onText = { self.text = $0 }
        box.addSubview(field); box.addSubview(field.pasteButton)
        return box
    }
    func updateNSView(_ box: NSView, context: Context) {
        if let f = box.subviews.compactMap({$0 as? KeyInput}).first, f.stringValue != text { f.stringValue = text }
    }
}

struct KeyPanel: View {
    @ObservedObject var model: KeyModel
    let close: () -> Void
    let accent = Color(red:0.93,green:0.80,blue:0.57)
    let muted = Color(white:0.69)
    let dim = Color(white:0.48)
    let good = Color(red:0.42,green:0.85,blue:0.5)
    let bad = Color(red:0.95,green:0.42,blue:0.42)
    var body: some View {
        VStack(alignment:.leading,spacing:12){
            HStack(spacing:8){
                Image(systemName:"key.fill").font(.system(size:14)).foregroundColor(accent)
                Button {
                    let menu = NSMenu()
                    for p in Providers.list {
                        let it = menu.addItem(withTitle:p.name, action:#selector(KeyModel.pickProvider(_:)), keyEquivalent:"")
                        it.representedObject = p.id; it.target = model; it.state = p.id == model.provider.id ? .on : .off
                    }
                    menu.popUp(positioning:nil, at:NSEvent.mouseLocation, in:nil)
                } label: {
                    HStack(spacing:6){
                        Text(model.provider.name).font(.system(size:15,weight:.semibold))
                        Image(systemName:"chevron.up.chevron.down").font(.system(size:9)).foregroundColor(muted)
                    }.contentShape(Rectangle())
                }.focusable(false)
                Spacer()
            }
            HStack(spacing:7){
                Circle().fill(model.hasKey ? good : muted).frame(width:8,height:8)
                Text(model.hasKey ? "已设置密钥" : "未设置密钥")
                    .font(.system(size:11,weight:.medium))
                    .foregroundColor(model.hasKey ? good : muted)
                    .padding(.horizontal,9).padding(.vertical,3)
                    .background(model.hasKey ? good.opacity(0.14) : Color.white.opacity(0.07), in: Capsule())
                Spacer()
                Text(model.provider.model).font(.system(size:11,design:.monospaced)).foregroundColor(muted)
            }
            HStack(spacing:8){
                if model.hasKey {
                    Text(model.revealed ? model.key : (model.maskedKey.isEmpty ? " " : model.maskedKey))
                        .font(.system(size:12,design:.monospaced)).foregroundColor(muted).lineLimit(1).truncationMode(.middle)
                    Button{ model.toggleReveal() } label:{ Image(systemName: model.revealed ? "eye.slash" : "eye").font(.system(size:13)).foregroundColor(muted) }.focusable(false)
                    Button{ model.copyKey() } label:{ Image(systemName: model.copied ? "checkmark" : "doc.on.doc").font(.system(size:13)).foregroundColor(model.copied ? good : muted) }.focusable(false)
                } else {
                    Text("尚未保存密钥").font(.system(size:12)).foregroundColor(dim)
                    Spacer()
                }
            }.padding(8).frame(minHeight:34).background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius:9,style:.continuous))
            KeyField(text:$model.value).frame(width:268,height:30)
            HStack(spacing:8){
                Button { model.testConnection() } label: {
                    HStack(spacing:6){
                        if model.testing { ProgressView().controlSize(.small) } else { Image(systemName:"bolt.fill").font(.system(size:11)) }
                        Text(model.testing ? "测试中…" : "测试连接").font(.system(size:12))
                    }.padding(.horizontal,11).padding(.vertical,5).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius:7,style:.continuous))
                }.focusable(false).disabled(model.testing)
                if let r = model.testResult {
                    HStack(spacing:5){
                        Image(systemName: r.ok ? "checkmark.circle.fill" : "xmark.circle.fill").foregroundColor(r.ok ? good : bad)
                        Text(r.text).foregroundColor(r.ok ? good : bad).lineLimit(1).truncationMode(.middle)
                    }.font(.system(size:11))
                } else {
                    Text("测试密钥是否有效").font(.system(size:11)).foregroundColor(dim)
                }
                Spacer(minLength:0)
            }
            HStack(spacing:6){
                Image(systemName: model.failed ? "xmark.circle.fill":"checkmark.circle.fill").foregroundColor(model.failed ? bad : good)
                Text(model.message ?? " ").foregroundColor(model.failed ? bad : good)
            }.font(.system(size:12)).opacity(model.message == nil ? 0 : 1)
            HStack(spacing:10){
                Button("移除密钥"){ model.remove() }.buttonStyle(.bordered).disabled(!model.hasKey)
                Spacer()
                Button("取消"){ close() }.buttonStyle(.bordered)
                Button("保存"){ model.save() }.buttonStyle(.borderedProminent).tint(accent)
            }
            Text("密钥仅保存在本机钥匙串。联网翻译会发送字幕文本并按量计费。").font(.system(size:11)).foregroundColor(muted).fixedSize(horizontal:false,vertical:true)
        }
        .padding(16).frame(width:340)
        .background(Color(red:0.085,green:0.086,blue:0.097)).environment(\.colorScheme,.dark)
    }
}
