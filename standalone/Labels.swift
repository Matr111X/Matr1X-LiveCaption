import AppKit
import CoreText
for scale in [1,2] {
    let url=URL(fileURLWithPath:scale==1 ? "Install.png":"Install@2x.png")
    let rep=NSBitmapImageRep(data:try Data(contentsOf:url))!
    rep.size=NSSize(width:720,height:604)
    let ctx=NSGraphicsContext(bitmapImageRep:rep)!
    NSGraphicsContext.saveGraphicsState();NSGraphicsContext.current=ctx
    for (text,y,pt,weight,color) in [("拖动左侧应用到右侧文件夹",370.0,21.0,NSFont.Weight.semibold,0x242121),("首次启动下载一次语音模型，按 Control + Option + L 开始字幕。",410.0,14.0,NSFont.Weight.regular,0x564D40)] {
        let font=NSFont.systemFont(ofSize:pt,weight:weight)
        let face=CTFontCopyPostScriptName(CTFontCreateForString(font,text as CFString,CFRangeMake(0,1))) as String
        print(scale,face);precondition(face.contains("PingFang") && face.contains("SC"))
        let ink=NSColor(srgbRed:CGFloat(color>>16)/255,green:CGFloat(color>>8 & 255)/255,blue:CGFloat(color & 255)/255,alpha:1)
        let label=NSAttributedString(string:text,attributes:[.font:font,.foregroundColor:ink])
        precondition(label.size().width<490)
        label.draw(at:NSPoint(x:42,y:604-y-label.size().height/2))
    }
    NSGraphicsContext.restoreGraphicsState();try rep.representation(using:.png,properties:[:])!.write(to:url)
}
