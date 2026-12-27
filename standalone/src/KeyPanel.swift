import SwiftUI
import AppKit

final class KeyModel: NSObject, ObservableObject {
    @Published var provider: Provider
    @Published var hasKey: Bool
    @Published var value: String = ""
    @Published var message: String? = nil
    @Published var failed: Bool = false
    init(provider: Provider, hasKey: Bool? = nil) {
        self.provider = provider
        self.hasKey = hasKey ?? (Credential.load(provider.id) != nil)
    }
    func switchProvider(_ p: Provider) {
        provider = p
        hasKey = Credential.load(p.id) != nil
        value = ""; message = nil; failed = false
    }
    @objc func pickProvider(_ item: NSMenuItem) {
        if let id = item.representedObject as? String, let p = Providers.find(id) { switchProvider(p) }
    }
    func save() {
        let t = value.trimmingCharacters(in:.whitespacesAndNewlines)
        if let err = Credential.validate(t) { message=err; failed=true; return }
        if Credential.set(provider.id, t) == errSecSuccess { hasKey=true; value=""; message="已保存到钥匙串。"; failed=false }
        else { message="保存失败，请重试。"; failed=true }
    }
    func remove() {
        if Credential.delete(provider.id) == errSecSuccess { hasKey=false; value=""; message="已移除密钥。"; failed=false }
        else { message="移除失败，请重试。"; failed=true }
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
    let good = Color(red:0.42,green:0.85,blue:0.5)
    let bad = Color(red:0.95,green:0.42,blue:0.42)
    var body: some View {
        VStack(alignment:.leading,spacing:13){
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
            KeyField(text:$model.value).frame(width:268,height:30)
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
