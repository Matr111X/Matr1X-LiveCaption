import Cocoa
import Security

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
        let field=NSSecureTextField(frame:NSRect(x:0,y:0,width:310,height:26));field.placeholderString="输入或粘贴新的 API Key";a.accessoryView=field;a.window.initialFirstResponder=field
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
