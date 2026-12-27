import SwiftUI
import Combine
import Cocoa
import ScreenCaptureKit
import Translation
import Carbon

struct Cue: Codable {
    var start,end:Double
    var src,lang,zh:String
    var error:String?
    var draft:Bool?
}
final class Sink:NSObject,SCStreamOutput,SCStreamDelegate {
    let handle:FileHandle
    let fail:(String)->Void
    init(_ h:FileHandle,_ f:@escaping(String)->Void){handle=h;fail=f}
    func stream(_ stream:SCStream,didStopWithError error:Error){fail(error.localizedDescription)}
    func stream(_ stream:SCStream,didOutputSampleBuffer b:CMSampleBuffer,of type:SCStreamOutputType){
        guard type == .audio,b.isValid,let fmt=b.formatDescription?.audioStreamBasicDescription,let block=b.dataBuffer else{return}
        guard fmt.mSampleRate==48000,fmt.mChannelsPerFrame==1,fmt.mFormatFlags & kAudioFormatFlagIsFloat != 0 else {fail("音频格式不支持");return}
        let n=CMBlockBufferGetDataLength(block);guard n>0 else{return}
        var d=Data(count:n)
        let ok=d.withUnsafeMutableBytes{CMBlockBufferCopyDataBytes(block,atOffset:0,dataLength:n,destination:$0.baseAddress!)}
        if ok==0 {try? handle.write(contentsOf:d)}
    }
}
final class App:NSObject,NSApplicationDelegate,ObservableObject {
    let popover=NSPopover()
    let objectWillChange=ObservableObjectPublisher()
    func refreshMenu(){objectWillChange.send()}
    let item=NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
    let panel=NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
    let label=NSTextField(wrappingLabelWithString:"")
    let gold=NSColor(srgbRed:0.94,green:0.81,blue:0.55,alpha:1)
    let defaults=UserDefaults.standard
    var mode="apple",lang="auto",expanded=false
    var status="就绪 · 未采集音频" {didSet{refreshMenu()}}
    var active=false,file=false,fast=false,bilingual=true,drag=false
    var size:CGFloat=29,opacity:CGFloat=0.78,color="gold",font="system"
    var stream:SCStream?,sink:Sink?,decoder:Process?,worker:Process?,hide:Timer?,hot:EventHotKeyRef?
    var rows=[Cue](),generation=0,waiting=0,finished=false,latest = -1.0
    var sourceEnd = -1.0, translationEnd = -1.0, currentSource="", currentChinese="", sealed=false
    var keyWindow:NSWindow?
    var modelTask:URLSessionDownloadTask?
    var version:String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?" }
    var currentProvider: Provider? { Providers.find(mode) }
    var cloudProvider: Provider? { mode=="hybrid" ? Providers.find("deepseek-flash") : currentProvider }
    var hasKey:Bool { if let p=cloudProvider{return Credential.load(p.id) != nil}; return false }
    var testing=CommandLine.arguments.contains("--check")
    func applicationDidFinishLaunching(_ notification:Notification){
        fast=defaults.object(forKey:"fastLive") as? Bool ?? true
        mode=defaults.string(forKey:"mode") ?? "local";if mode=="cloud"{mode="deepseek-flash";defaults.set(mode,forKey:"mode")};lang=defaults.string(forKey:"lang") ?? "auto"
        color=defaults.string(forKey:"color") ?? "gold";font=defaults.string(forKey:"font") ?? "system"
        panel.level = .screenSaver;panel.collectionBehavior=[.canJoinAllSpaces,.fullScreenAuxiliary,.stationary,.ignoresCycle]
        panel.isOpaque=false;panel.backgroundColor = .clear;panel.hasShadow=false;panel.hidesOnDeactivate=false;panel.ignoresMouseEvents=true;panel.isMovableByWindowBackground=true
        panel.contentView?.wantsLayer=true;panel.contentView?.layer?.cornerRadius=16
        label.isSelectable=false;label.isEditable=false;panel.contentView?.addSubview(label)
        updateIcon()
        let host=NSHostingController(rootView:CaptionMenu(app:self))
        host.sizingOptions=[.preferredContentSize,.intrinsicContentSize]
        popover.contentViewController=host;popover.behavior = .transient;popover.appearance=NSAppearance(named:.darkAqua)
        item.button?.target=self;item.button?.action=#selector(openMenu)
        if testing {
            precondition(app.version.split(separator:".").count >= 2)
            KeyInput.check();Credential.check()
            let km=KeyModel(provider:Providers.list[1],hasKey:false);km.value="bad";km.save();precondition(km.failed && km.message != nil)
            let kh=NSHostingController(rootView:KeyPanel(model:KeyModel(provider:Providers.list[0],hasKey:true),close:{}));kh.view.setFrameSize(NSSize(width:340,height:400));kh.view.layoutSubtreeIfNeeded();precondition(kh.view.fittingSize.height>200 && kh.view.fittingSize.width>300)
            let v=host.view;v.setFrameSize(v.fittingSize);v.layoutSubtreeIfNeeded()
            let rep=v.bitmapImageRepForCachingDisplay(in:v.bounds)!;v.cacheDisplay(in:v.bounds,to:rep)
            try! rep.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:NSTemporaryDirectory()).appendingPathComponent("M1X-menu-test.png"))
            precondition(v.bounds.width==320 && v.bounds.height<460 && v.bounds.height>260)
        }
        if testing {
            for running in [false,true,false] {
                active=running;updateIcon()
                precondition(item.button?.title=="" && item.button?.image?.isTemplate==false)
                let bitmap=NSBitmapImageRep(data:item.button!.image!.tiffRepresentation!)!
                var solid=0,clear=0
                for y in 0..<bitmap.pixelsHigh {for x in 0..<bitmap.pixelsWide {
                    let c=bitmap.colorAt(x:x,y:y)!.usingColorSpace(.sRGB)!
                    if c.alphaComponent<0.01 {clear+=1}
                    if c.alphaComponent>0.8 {solid+=1;precondition(min(c.redComponent,c.greenComponent,c.blueComponent)>0.95)}
                }}
                precondition(solid>10 && clear>10)
            }
            mode=CommandLine.arguments.contains("--apple") ? "apple":"local";lang="auto"
            let t=Cue(start:1.25,end:4,src:"テスト",lang:"ja",zh:"测试")
            var d=t;d.draft=true;d.zh="测";publish(d);precondition(rows.isEmpty && label.stringValue.contains("测"));publish(t);publish(d);precondition(rows.count==1 && label.stringValue.contains("测试"));rows=[]
            show(t.src,t.zh);precondition(panel.isVisible && label.stringValue.contains("测试"));begin(URL(fileURLWithPath:NSTemporaryDirectory()).appendingPathComponent("m1ja.aiff"));return
        }
        var spec=EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(),{_,_,_ in DispatchQueue.main.async{app.toggle()};return noErr},1,&spec,nil,nil)
        RegisterEventHotKey(UInt32(kVK_ANSI_L),UInt32(controlKey|optionKey),EventHotKeyID(signature:0x4d315843,id:1),GetApplicationEventTarget(),0,&hot)
        if !SpeechModel.ready { prepareModel();return }
        show("M1X   /   LIVE CAPTION", "点菜单栏白色 M1X 图标选择翻译方式，按 ⌃⌥L 开始")
    }
    func updateIcon(){
        let running=active
        let icon=NSImage(size:NSSize(width:21,height:19),flipped:false){ _ in
            NSColor.white.set()
            let mark=NSBezierPath()
            mark.lineWidth=1.45;mark.lineJoinStyle = .bevel
            for points in [[[3.6,6.4],[4.6,17.3],[9.0,13.0]],[[17.4,6.4],[16.4,17.3],[12.1,13.0]],[[12.1,10.7],[16.2,6.4]],[[8.9,10.7],[4.8,6.4]]] {
                mark.move(to:NSPoint(x:points[0][0],y:points[0][1]))
                for p in points.dropFirst(){mark.line(to:NSPoint(x:p[0],y:p[1]))}
            }
            mark.stroke()
            let one=NSBezierPath();one.move(to:NSPoint(x:7.9,y:15.9))
            for p in [[10.0,18.0],[11.4,18.0],[11.4,7.0],[10.4,6.0],[9.6,6.0],[9.6,15.5],[8.5,14.5],[7.9,14.5]] {one.line(to:NSPoint(x:p[0],y:p[1]))}
            one.close();one.fill()
            for bar in [[2.0,3.5,6.5],[10,3.5,9],[5,1,7],[13.5,1,2.5]] {
                NSBezierPath(roundedRect:NSRect(x:bar[0],y:bar[1],width:bar[2],height:1.4),xRadius:0.7,yRadius:0.7).fill()
            }
            if running {NSBezierPath(ovalIn:NSRect(x:18,y:16,width:3,height:3)).fill()}
            return true
        }
        // Keep the requested white even when macOS would tint a template black.
        icon.isTemplate=false
        item.button?.title="";item.button?.image=icon
        item.button?.imagePosition = .imageOnly
        let title="Matr1X LiveCaption"+(running ? " · 字幕已开启":"")
        item.button?.toolTip=title;item.button?.setAccessibilityLabel(title)
    }
    @objc func openMenu(){
        if popover.isShown {popover.performClose(nil);return}
        guard let b=item.button else{return}
        refreshMenu();popover.show(relativeTo:b.bounds,of:b,preferredEdge:.minY)
        popover.contentViewController?.view.window?.makeKey()
    }
    func showKeyPanel() {
        let p=cloudProvider ?? Providers.list[0]
        popover.performClose(nil)
        if let w=keyWindow, w.isVisible { w.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps:true); return }
        let model = KeyModel(provider:p)
        let host = NSHostingController(rootView: KeyPanel(model:model, close:{ [weak self] in self?.keyWindow?.close(); self?.refreshMenu() }))
        host.view.setFrameSize(NSSize(width:340,height:400));host.view.layoutSubtreeIfNeeded()
        let panel = NSPanel(contentRect:NSRect(origin:.zero,size:NSSize(width:340,height:host.view.fittingSize.height)),styleMask:[.titled,.closable],backing:.buffered,defer:false)
        panel.title = "Matr1X LiveCaption"; panel.appearance = NSAppearance(named:.darkAqua)
        panel.isReleasedWhenClosed = false
        panel.contentViewController = host
        keyWindow = panel
        panel.center(); panel.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
    }
    var updater:Process?
    func checkUpdate(){
        let proc=Process()
        let out=Pipe()
        proc.executableURL=URL(fileURLWithPath:"/bin/zsh")
        proc.arguments=["-lc","gh api repos/Matr111X/Matr1X-LiveCaption/releases/latest --jq .tag_name"]
        proc.standardOutput=out;proc.standardError=Pipe()
        proc.terminationHandler={ [weak self] _ in
            let tag=String(data:out.fileHandleForReading.readDataToEndOfFile(),encoding:.utf8)?.trimmingCharacters(in:.whitespacesAndNewlines) ?? ""
            DispatchQueue.main.async{ self?.finishUpdateCheck(tag) }
        }
        updater=proc
        do{try proc.run()}catch{ DispatchQueue.main.async{ [weak self] in self?.finishUpdateCheck("") } }
    }
    func finishUpdateCheck(_ tag:String){
        let latest=tag.hasPrefix("v") ? String(tag.dropFirst()) : ""
        let a=NSAlert()
        guard latest.contains(".") else {
            a.messageText="无法检查更新";a.informativeText="需要本机已安装并登录 gh 命令行工具。";a.addButton(withTitle:"好");NSApp.activate(ignoringOtherApps:true);a.runModal();return
        }
        if latest == version {
            a.messageText="已是最新版本";a.informativeText="Matr1X LiveCaption v\(version)";a.addButton(withTitle:"好")
        } else {
            a.messageText="发现新版本 v\(latest)";a.informativeText="当前 v\(version)。前往 GitHub 下载。"
            a.addButton(withTitle:"前往下载");a.addButton(withTitle:"取消")
        }
        NSApp.activate(ignoringOtherApps:true)
        if a.runModal() == .alertFirstButtonReturn && latest != version, let u=URL(string:"https://github.com/Matr111X/Matr1X-LiveCaption/releases/tag/v\(latest)") {
            NSWorkspace.shared.open(u)
        }
    }
    func name(_ k:String)->String{k=="auto" ? "自动检测":Locale(identifier:"zh_CN").localizedString(forLanguageCode:k) ?? k}
    @objc func pickOption(_ option:NSMenuItem){if let id=option.representedObject as? String {performMenu(id)}}
    func performMenu(_ id:String){
        if ["file","toggle","quit"].contains(id){popover.performClose(nil)}
        defer{refreshMenu()}
        if id.hasPrefix("mode:"),!active{mode=String(id.dropFirst(5));defaults.set(mode,forKey:"mode");return}
        if id.hasPrefix("lang:"),!active{lang=String(id.dropFirst(5));defaults.set(lang,forKey:"lang");return}
        if id.hasPrefix("color:"),!active{color=String(id.dropFirst(6));defaults.set(color,forKey:"color");preview();return}
        if id.hasPrefix("font:"),!active{font=String(id.dropFirst(5));defaults.set(font,forKey:"font");preview();return}
        switch id {
        case "key":if !active{showKeyPanel()}
        case "toggle":toggle()
        case "file":let p=NSOpenPanel();NSApp.activate(ignoringOtherApps:true);if p.runModal() == .OK,let u=p.url{begin(u)}
        case "fast":fast.toggle();defaults.set(fast,forKey:"fastLive")
        case "dual":bilingual.toggle();preview()
        case "drag":drag.toggle();panel.ignoresMouseEvents = !drag;preview()
        case "preview":preview()
        case "quit":NSApp.terminate(nil)
        default:break
        }
    }
    func preview(){show("世界の言葉を、あなたの言葉に。","用中文，看懂世界。")}
    func show(_ src:String,_ zh:String){
        let text=NSMutableAttributedString()
        if bilingual && !zh.isEmpty && !src.isEmpty{text.append(NSAttributedString(string:src+"\n",attributes:[.font:subtitleFont(size*0.72,.regular),.foregroundColor:NSColor.white]))}
        text.append(NSAttributedString(string:zh.isEmpty ? src:zh,attributes:[.font:subtitleFont(size,.semibold),.foregroundColor:textColor]))
        label.attributedStringValue=text;label.alignment = .center
        let screen=(panel.screen ?? NSScreen.main)!.visibleFrame,w=min(screen.width*0.84,1100)
        let h=ceil(label.cell!.cellSize(forBounds:NSRect(x:0,y:0,width:w-44,height:5000)).height)+32
        let point=defaults.string(forKey:"position").map(NSPointFromString) ?? NSPoint(x:screen.midX-w/2,y:screen.minY+82)
        let origin=panel.frame.width>10 ? panel.frame.origin:point
        panel.setFrame(NSRect(origin:origin,size:NSSize(width:w,height:h)),display:true)
        if !NSScreen.screens.contains(where:{$0.frame.intersects(panel.frame)}) {panel.setFrameOrigin(NSPoint(x:screen.midX-w/2,y:screen.minY+82))}
        label.frame=NSRect(x:22,y:15,width:w-44,height:h-30);panel.contentView?.layer?.backgroundColor=NSColor(white:0.055,alpha:min(1,opacity)).cgColor
        panel.orderFrontRegardless();hide?.invalidate();if !drag{hide=Timer.scheduledTimer(withTimeInterval:5,repeats:false){_ in self.panel.orderOut(nil)}}
    }
    var textColor:NSColor{
        switch color{
        case "white":return .white
        case "yellow":return NSColor(srgbRed:1,green:0.88,blue:0.36,alpha:1)
        case "green":return NSColor(srgbRed:0.44,green:0.85,blue:0.5,alpha:1)
        default:return gold
        }
    }
    func subtitleFont(_ s:CGFloat,_ w:NSFont.Weight)->NSFont{
        if font=="mono"{return NSFont.monospacedSystemFont(ofSize:s,weight:w)}
        if font=="rounded", let d=NSFont.systemFont(ofSize:s,weight:w).fontDescriptor.withDesign(.rounded), let f=NSFont(descriptor:d,size:s){return f}
        return NSFont.systemFont(ofSize:s,weight:w)
    }
    func toggle(){popover.performClose(nil);if active{stop("已停止")}else{begin(nil)}}
    func begin(_ url:URL?){
        guard !active else{return}
        guard SpeechModel.ready else { if testing {exit(2)}; prepareModel(); return }
        if (mode=="qwen" || mode=="hybrid") && !TranslationModel.ready {
            let a=NSAlert();a.messageText="本地翻译模型未安装";a.informativeText="需要 Qwen2.5-1.5B（约 840 MB）。安装后即可离线翻译。";a.addButton(withTitle:"好");NSApp.activate(ignoringOtherApps:true);a.runModal();return
        }
        let provider=cloudProvider
        var secret=""
        var env=["M1X_MODEL":SpeechModel.root.path,"HF_HUB_OFFLINE":"1"]
        if mode=="qwen" || mode=="hybrid" { env["M1X_QWEN_MODEL"]=TranslationModel.root.path }
        if let p=provider {
            if let key=Credential.load(p.id){secret=key}else{
                showKeyPanel();return
            }
            env["M1X_TRANSLATE_URL"]=p.endpoint;env["M1X_TRANSLATE_MODEL"]=p.model
            if !testing {
                let a=NSAlert();a.messageText="开始新的字幕会话？";a.informativeText="本地识别。流式字幕会分次发送外语草稿、定稿及上句文本给 \(p.name)，可能增加用量，使用现有密钥，按量计费。请确保有权处理这些内容。"
                a.addButton(withTitle:"开始");a.addButton(withTitle:"取消");NSApp.activate(ignoringOtherApps:true);guard a.runModal() == .alertFirstButtonReturn else{return}
            }
        }
        generation+=1;let g=generation;active=true;file=url != nil;latest = -1;waiting=0;finished=false;rows=[];updateIcon();status=file ? "正在生成字幕…":"正在连接系统音频…";show("",status)
        let python=Process(),ff=Process(),audio=Pipe(),out=Pipe(),raw=Pipe()
        python.executableURL=Bundle.main.resourceURL!.appendingPathComponent("runtime/bin/python3.12")
        python.arguments=["-I","-B",Bundle.main.path(forResource:"engine",ofType:"py")!,lang,mode,(fast && !file) ? "fast":"normal",file ? "file":"live",file ? "batch":"stream"]
        python.environment=ProcessInfo.processInfo.environment.merging(env){_,v in v}
        python.standardInput=audio;python.standardOutput=out
        ff.executableURL=Bundle.main.resourceURL!.appendingPathComponent("ffmpeg")
        ff.arguments=["-nostdin","-v","error","-protocol_whitelist","file,pipe"]+(url.map{["-i",$0.path]} ?? ["-probesize","32","-analyzeduration","1","-f","f32le","-ar","48000","-ac","1","-i","pipe:0"])+["-vn","-ac","1","-ar","16000","-f","f32le","pipe:1"]
        ff.standardOutput=audio.fileHandleForWriting;if !file{ff.standardInput=raw}
        worker=python;decoder=ff
        do{try python.run();if provider != nil{try audio.fileHandleForWriting.write(contentsOf:Data((secret+"\n").utf8))};try ff.run();audio.fileHandleForWriting.closeFile()}catch{stop(error.localizedDescription);return}
        DispatchQueue.global().async{
            var buf=Data()
            while true{let d=out.fileHandleForReading.availableData;if d.isEmpty{break};buf.append(d)
                while let i=buf.firstIndex(of:10){if let r=try? JSONDecoder().decode(Cue.self,from:buf[..<i]){DispatchQueue.main.async{self.receive(r,g)}};buf.removeSubrange(...i)}
            }
            python.waitUntilExit();if python.terminationStatus != 0 && ff.isRunning{ff.terminate()};ff.waitUntilExit()
            DispatchQueue.main.async{guard self.generation==g else{return};if self.file && python.terminationStatus==0 && ff.terminationStatus==0{self.finished=true;self.complete()}else{self.stop("音频或识别引擎异常，请检查文件和运行环境")}}
        }
        if file{return}
        Task { @MainActor in
            do{
                let content=try await SCShareableContent.excludingDesktopWindows(true,onScreenWindowsOnly:true)
                guard generation==g,let display=content.displays.first else{if generation==g{stop("找不到显示器")};return}
                let cfg=SCStreamConfiguration();cfg.capturesAudio=true;cfg.excludesCurrentProcessAudio=true;cfg.sampleRate=48000;cfg.channelCount=1;cfg.width=16;cfg.height=16;cfg.minimumFrameInterval=CMTime(value:1,timescale:1)
                let sink=Sink(raw.fileHandleForWriting){msg in DispatchQueue.main.async{if app.generation==g{app.stop(msg)}}}
                let capture=SCStream(filter:SCContentFilter(display:display,excludingWindows:[]),configuration:cfg,delegate:sink)
                try capture.addStreamOutput(sink,type:.audio,sampleHandlerQueue:DispatchQueue(label:"m1x.audio"));self.sink=sink;stream=capture
                try await capture.startCapture();guard generation==g else{try? await capture.stopCapture();return};status="流式识别中 · "+name(lang);show("",status)
            }catch{if generation==g{stop("请允许屏幕与系统音频录制后重试："+error.localizedDescription)}}
        }
    }
    func receive(_ r:Cue,_ g:Int){
        guard generation==g else{return}
        if mode != "apple" || ["zh","yue"].contains(r.lang){publish(r);return}
        waiting+=1
        Task { @MainActor in
            var t=r
            do{let session=TranslationSession(installedSource:Locale.Language(identifier:r.lang),target:Locale.Language(identifier:"zh-Hans"));t.zh=try await session.translate(r.src).targetText}
            catch{t.error="离线翻译不可用，请下载语言包或改用 DeepSeek"}
            guard generation==g else{return};waiting-=1;publish(t);complete()
        }
    }
    func publish(_ r:Cue){
        let draft=r.draft == true
        if !draft {rows.append(r)}
        guard r.start>=latest else{return}
        if r.start>latest {
            latest=r.start;sourceEnd = -1;translationEnd = -1;sealed=false
            currentSource="";currentChinese=""
        }
        guard !sealed else{return}
        if !draft || r.end>=sourceEnd {sourceEnd=r.end;currentSource=r.src}
        if !draft {sealed=true;currentChinese=r.zh}
        else if !r.zh.isEmpty && r.end>=translationEnd && r.zh.count>=currentChinese.count {
            currentChinese=r.zh;translationEnd=r.end
        }
        status=r.error ?? "\(draft ? "流式 · " : "")\(name(r.lang)) · \(rows.count) 条"
        if let err=r.error{show(r.src,err);return}
        if draft && !bilingual && currentChinese.isEmpty && mode != "local" && !["zh","yue"].contains(r.lang){return}
        let suffix=draft ? " …":""
        if currentChinese.isEmpty {show(currentSource+suffix,"")}
        else {show(currentSource,currentChinese+suffix)}
    }
    func complete(){if finished && waiting==0{stop(rows.isEmpty ? "未检测到人声":"已完成 · \(rows.count) 条")}}
    func stop(_ message:String){
        generation+=1;active=false;stream?.stopCapture(completionHandler:nil);stream=nil;try? sink?.handle.close();sink=nil
        for p in [decoder,worker].compactMap({$0}) where p.isRunning{p.terminate()};decoder=nil;worker=nil;updateIcon();status=message;show("",message)
        if testing{print(message,rows.map{[$0.src,$0.zh,$0.error ?? ""]});exit(rows.first?.lang=="ja" ? 0:1)}
    }
    func applicationWillTerminate(_ notification:Notification){if active{stop("停止")};defaults.set(NSStringFromPoint(panel.frame.origin),forKey:"position")}
}
if CommandLine.arguments.count == 3 && CommandLine.arguments[1] == "--install-model" {
    do { try SpeechModel.install(URL(fileURLWithPath:CommandLine.arguments[2])); exit(SpeechModel.ready ? 0:1) }
    catch { print(error.localizedDescription);exit(1) }
}
signal(SIGPIPE,SIG_IGN)
let application=NSApplication.shared
let app=App();application.delegate=app;application.setActivationPolicy(.accessory);application.run()