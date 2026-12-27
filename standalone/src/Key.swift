import Cocoa
import Security

final class KeyInput: NSSecureTextField {
    var clipboard: NSPasteboard { testBoard ?? .general }
    var testBoard: NSPasteboard?
    lazy var pasteButton: NSButton = {
        let b = NSButton(title:"粘贴",target:self,action:#selector(insertKey))
        b.frame = NSRect(x:248,y:0,width:65,height:30)
        b.keyEquivalent = "v"; b.keyEquivalentModifierMask = .command
        return b
    }()
    @objc func insertKey() {
        guard let text = clipboard.string(forType:.string)?.trimmingCharacters(in:.whitespacesAndNewlines), !text.isEmpty else { NSSound.beep(); return }
        window?.makeFirstResponder(self)
        stringValue = text
        if let editor = currentEditor() { editor.string = text; editor.selectedRange = NSRange(location:text.utf16.count,length:0) }
    }
    static func check() {
        let board = NSPasteboard.withUniqueName(); defer { board.releaseGlobally() }
        let f = KeyInput(frame:NSRect(x:0,y:0,width:240,height:26)); f.testBoard = board
        let window=NSWindow(contentRect:NSRect(x:0,y:0,width:320,height:40),styleMask:.titled,backing:.buffered,defer:false)
        window.contentView!.addSubview(f); window.contentView!.addSubview(f.pasteButton)
        precondition(window.makeFirstResponder(f))
        board.setString("  example-test-only\n",forType:.string)
        f.pasteButton.performClick(nil); precondition(f.stringValue == "example-test-only")
        f.stringValue = ""
        let event = NSEvent.keyEvent(with:.keyDown,location:.zero,modifierFlags:.command,timestamp:0,windowNumber:0,context:nil,characters:"v",charactersIgnoringModifiers:"v",isARepeat:false,keyCode:9)!
        precondition(window.performKeyEquivalent(with:event) && f.stringValue == "example-test-only")
    }
}

enum Credential {
    static let match:[String:Any]=[kSecClass as String:kSecClassGenericPassword,kSecAttrService as String:"com.matr1x.livecaption.deepseek",kSecAttrAccount as String:"DeepSeek"]
    static func load()->String? {
        var q=match;q[kSecReturnData as String]=true
        var result:CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary,&result)==errSecSuccess,let d=result as? Data else{return nil}
        return String(data:d,encoding:.utf8)
    }
    static func edit(){
        let a=NSAlert();a.messageText="DeepSeek API 密钥";a.informativeText="仅保存在本机登录钥匙串中。使用联网翻译时，字幕文本将发送至 DeepSeek 并按量计费。"
        let field=KeyInput(frame:NSRect(x:0,y:2,width:244,height:26));field.placeholderString="输入 API Key 或按 ⌘V"
        let box=NSView(frame:NSRect(x:0,y:0,width:314,height:30))
        box.addSubview(field);box.addSubview(field.pasteButton);a.accessoryView=box;a.window.initialFirstResponder=field
        a.addButton(withTitle:"保存");a.addButton(withTitle:"取消");a.addButton(withTitle:"移除密钥")
        NSApp.activate(ignoringOtherApps:true);let choice=a.runModal();var status:OSStatus
        if choice == .alertThirdButtonReturn {
            status=SecItemDelete(match as CFDictionary);if status==errSecItemNotFound{return}
        }else if choice == .alertFirstButtonReturn {
            let text=field.stringValue.trimmingCharacters(in:.whitespacesAndNewlines)
            guard (10...512).contains(text.utf8.count),text.utf8.allSatisfy({33...126 ~= $0}) else {let m=NSAlert();m.messageText="密钥为空或格式无效，未保存。";m.runModal();return}
            let data=[kSecValueData as String:Data(text.utf8)]
            status=SecItemUpdate(match as CFDictionary,data as CFDictionary)
            if status==errSecItemNotFound {var q=match;q[kSecValueData as String]=Data(text.utf8);q[kSecAttrAccessible as String]=kSecAttrAccessibleWhenUnlockedThisDeviceOnly;status=SecItemAdd(q as CFDictionary,nil)}
        }else{return}
        if status != errSecSuccess {NSApp.presentError(NSError(domain:NSOSStatusErrorDomain,code:Int(status)))}
    }
}
