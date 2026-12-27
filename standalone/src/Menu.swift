import SwiftUI
import AppKit

struct CaptionMenu: View {
    @ObservedObject var app: App
    var expanded:Bool { app.expanded }
    let accent=Color(red:0.93,green:0.80,blue:0.57)
    let muted=Color(white:0.69)
    let good=Color(red:0.42,green:0.85,blue:0.5)
    var live:Bool {app.active}
    func icon(_ symbol:String)->some View {
        Image(systemName:symbol).font(.system(size:14,weight:.medium)).foregroundColor(accent).frame(width:20)
    }
    func row(_ symbol:String,_ title:String)->some View {
        HStack(spacing:10){icon(symbol);Text(title);Spacer(minLength:4)}
    }
    func run(_ id:String){app.performMenu(id)}
    func setting(_ title:String,_ symbol:String,_ id:String,_ value:Bool)->some View {
        HStack {row(symbol,title);Toggle(title,isOn:Binding(get:{value},set:{_ in run(id)})).labelsHidden().toggleStyle(.switch).controlSize(.small).tint(accent).focusable(false)}.frame(height:31)
    }
    func group<Content:View>(@ViewBuilder content:()->Content)->some View {
        VStack(spacing:2,content:content).padding(.vertical,7).padding(.horizontal,12)
            .background(RoundedRectangle(cornerRadius:13,style:.continuous).fill(Color.white.opacity(0.055)))
            .overlay(RoundedRectangle(cornerRadius:13,style:.continuous).stroke(Color.white.opacity(0.075),lineWidth:1))
    }
    func select(_ title:String,_ symbol:String,_ value:String,_ values:[(String,String)],_ prefix:String,_ lock:Bool=true)->some View {
        Button {
            let menu=NSMenu()
            for (key,text) in values {
                let option=menu.addItem(withTitle:text,action:#selector(App.pickOption(_:)),keyEquivalent:"")
                option.representedObject=prefix+key;option.target=app;option.state=key==value ? .on:.off
            }
            menu.popUp(positioning:nil,at:NSEvent.mouseLocation,in:nil)
        } label:{
            HStack(spacing:6){row(symbol,title);Text(values.first{$0.0==value}?.1 ?? value).foregroundColor(muted);Image(systemName:"chevron.up.chevron.down").font(.system(size:10)).foregroundColor(muted)}.frame(height:32).contentShape(Rectangle())
        }.focusable(false).disabled(lock && live).opacity(lock && live ? 0.55:1)
    }
    func selectTranslation()->some View {
        let current: String = {
            switch app.mode {
            case "qwen": return "本地翻译"
            case "hybrid": return "混合翻译"
            case "apple": return "Apple 离线"
            case "local": return "仅原文"
            default: return Providers.find(app.mode)?.name ?? app.mode
            }
        }()
        return Button {
            let menu = NSMenu()
            func add(_ text:String, _ key:String) {
                let it = menu.addItem(withTitle:text, action:#selector(App.pickOption(_:)), keyEquivalent:"")
                it.representedObject = "mode:"+key; it.target = app; it.state = (app.mode==key) ? .on : .off
            }
            add("本地翻译","qwen")
            add("混合翻译","hybrid")
            let modelItem = menu.addItem(withTitle:"模型翻译", action:nil, keyEquivalent:"")
            let sub = NSMenu()
            for p in Providers.list {
                let it = sub.addItem(withTitle:p.name, action:#selector(App.pickOption(_:)), keyEquivalent:"")
                it.representedObject = "mode:"+p.id; it.target = app; it.state = (app.mode==p.id) ? .on : .off
            }
            menu.setSubmenu(sub, for:modelItem)
            modelItem.state = (Providers.find(app.mode) != nil) ? .on : .off
            add("Apple 离线","apple")
            add("仅原文","local")
            menu.popUp(positioning:nil, at:NSEvent.mouseLocation, in:nil)
        } label: {
            HStack(spacing:6){ row("globe","翻译方式"); Text(current).foregroundColor(muted); Image(systemName:"chevron.up.chevron.down").font(.system(size:10)).foregroundColor(muted) }.frame(height:32).contentShape(Rectangle())
        }.focusable(false).disabled(live).opacity(live ? 0.55:1).help("本地翻译离线运行，混合翻译先本地出译文再由云端校正")
    }
    var header:some View {
        HStack(spacing:10){
            Image(nsImage:NSApp.applicationIconImage).resizable().frame(width:43,height:43).clipShape(RoundedRectangle(cornerRadius:10,style:.continuous))
            VStack(alignment:.leading,spacing:4){
                Text("Matr1X LiveCaption").font(.system(size:16,weight:.semibold))
                HStack(spacing:6){Circle().fill(live ? accent:muted).frame(width:6,height:6);Text(app.status).font(.system(size:11)).foregroundColor(muted).lineLimit(2).help(app.status)}
            }
            Spacer(minLength:0)
            Button {run("key")} label:{
                ZStack(alignment:.topTrailing){
                    Image(systemName: app.hasKey ? "key.fill":"key").font(.system(size:15,weight:.semibold)).foregroundColor(app.hasKey ? accent:muted)
                    Circle().fill(app.hasKey ? good:Color(white:0.4)).frame(width:5,height:5).offset(x:2,y:-3)
                }.frame(width:26,height:28).contentShape(Rectangle())
            }.focusable(false).help(app.currentProvider.map{ app.hasKey ? "已设置 \($0.name) 密钥":"未设置 \($0.name) 密钥" } ?? "管理各模型的 API 密钥").accessibilityLabel("管理 API 密钥").disabled(live)
            Button {run("quit")} label:{Image(systemName:"power").font(.system(size:14)).foregroundColor(muted).frame(width:25,height:28).contentShape(Rectangle())}.focusable(false).help("退出 Matr1X LiveCaption").accessibilityLabel("退出")
        }.padding(.horizontal,3).padding(.bottom,3)
    }
    var start:some View {
        Button {run("toggle")} label:{
            HStack(spacing:9){Image(systemName:live ? "stop.fill":"waveform").font(.system(size:16,weight:.semibold));Text(live ? (app.file ? "停止生成":"停止实时字幕"):"开始实时字幕").font(.system(size:14,weight:.semibold));Spacer();if app.hot != nil || app.testing {Text("⌃⌥L").font(.system(size:12,weight:.medium)).padding(.horizontal,7).padding(.vertical,3).background(Color.black.opacity(0.09),in:RoundedRectangle(cornerRadius:6))}}
            .padding(.horizontal,14).frame(height:44).foregroundColor(Color(white:0.12))
            .background(LinearGradient(colors:[Color(red:1,green:0.89,blue:0.69),accent],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:12,style:.continuous)).contentShape(Rectangle())
        }.focusable(false)
    }
    var style:some View {
        group {
            setting("双语字幕","captions.bubble","dual",app.bilingual)
            Button {app.expanded.toggle();app.refreshMenu()} label:{HStack(spacing:6){row("slider.horizontal.3","字幕样式");Text("\(Int(app.size)) pt").foregroundColor(muted);Image(systemName:expanded ? "chevron.up":"chevron.down").font(.system(size:10)).foregroundColor(muted)}.frame(height:32).contentShape(Rectangle())}.focusable(false)
            if expanded {
                Divider();slider("字号",Binding(get:{Double(app.size)},set:{app.size=$0;app.refreshMenu();app.preview()}),21...37,1,"\(Int(app.size)) pt")
                slider("背景",Binding(get:{Double(app.opacity)},set:{app.opacity=$0;app.refreshMenu();app.preview()}),0...1,0.01,"\(Int((app.opacity*100).rounded()))%")
                select("字幕颜色","paintpalette",app.color,[("gold","金色"),("white","白色"),("yellow","黄色"),("green","绿色")],"color:",false)
                select("字幕字体","textformat",app.font,[("system","系统"),("rounded","圆体"),("mono","等宽")],"font:",false)
                setting("拖动字幕位置","arrow.up.and.down.and.arrow.left.and.right","drag",app.drag)
                Button {run("preview")} label:{row("eye","预览字幕").frame(height:30).contentShape(Rectangle())}.focusable(false)
            }
        }
    }
    func slider(_ title:String,_ val:Binding<Double>,_ range:ClosedRange<Double>,_ step:Double,_ text:String)->some View {
        HStack{Text(title);Slider(value:val,in:range,step:step).controlSize(.small).tint(accent).accessibilityLabel(title).focusable(false);Text(text).monospacedDigit().frame(width:43,alignment:.trailing)}.font(.system(size:12)).foregroundColor(muted).frame(height:30)
    }
    var footer:some View {
        HStack(spacing:10){
            Button{run("file")}label:{Label("本地视频",systemImage:"film").frame(height:28)}.focusable(false).disabled(live).help("从本地视频生成字幕")
            Spacer()
        }.foregroundColor(muted).font(.system(size:12)).padding(.horizontal,5)
    }
    var body:some View {
        VStack(spacing:11){
            header;start
            group {
                selectTranslation()
                select("源语言","character.bubble",app.lang,"auto en ja ru ko de fr it es pt nl pl sv tr uk ar hi zh".split(separator:" ").map{(String($0),app.name(String($0)))},"lang:")
                Divider();setting("极速实时字幕","bolt","fast",app.fast).disabled(live)
            }
            style;footer
            HStack(spacing:8){Text("v\(app.version)").font(.system(size:10)).foregroundColor(Color(white:0.45));Spacer();Button("检查更新"){app.checkUpdate()}.font(.system(size:10)).foregroundColor(muted).focusable(false)}
        }.padding(.horizontal,15).padding(.top,16).padding(.bottom,10).frame(width:320).fixedSize(horizontal:false,vertical:true)
        .font(.system(size:13,weight:.medium)).buttonStyle(.plain).foregroundColor(Color(white:0.95)).background(Color(red:0.085,green:0.086,blue:0.097)).environment(\.colorScheme,.dark)
    }
}