import Cocoa
import Security

final class KeyInput: NSSecureTextField {
    var clipboard: NSPasteboard { testBoard ?? .general }
    var testBoard: NSPasteboard?
    var onText: ((String)->Void)?
    lazy var pasteButton: NSButton = {
        let b = NSButton(title:"粘贴",target:self,action:#selector(insertKey))
        b.keyEquivalent = "v"; b.keyEquivalentModifierMask = .command
        return b
    }()
    @objc func insertKey() {
        guard let text = clipboard.string(forType:.string)?.trimmingCharacters(in:.whitespacesAndNewlines), !text.isEmpty else { NSSound.beep(); return }
        window?.makeFirstResponder(self)
        stringValue = text
        if let editor = currentEditor() { editor.string = text; editor.selectedRange = NSRange(location:text.utf16.count,length:0) }
        onText?(text)
    }
    override func textDidChange(_ notification: Notification) {
        super.textDidChange(notification)
        onText?(stringValue)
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
    static func validate(_ text:String)->String? {
        if !(10...512).contains(text.utf8.count) { return "密钥长度需为 10–512 个字符。" }
        if !text.utf8.allSatisfy({33...126 ~= $0}) { return "密钥包含非法字符。" }
        return nil
    }
    static func set(_ text:String)->OSStatus {
        let data=[kSecValueData as String:Data(text.utf8)]
        var status=SecItemUpdate(match as CFDictionary,data as CFDictionary)
        if status==errSecItemNotFound {
            var q=match;q[kSecValueData as String]=Data(text.utf8);q[kSecAttrAccessible as String]=kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            status=SecItemAdd(q as CFDictionary,nil)
        }
        return status
    }
    static func delete()->OSStatus {
        let status=SecItemDelete(match as CFDictionary)
        return status==errSecItemNotFound ? errSecSuccess : status
    }
    static func check() {
        precondition(validate("short") != nil)
        precondition(validate("sk-"+String(repeating:"a",count:40)) == nil)
    }
}
