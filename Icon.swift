import AppKit
let dir = CommandLine.arguments[1]
for size in [16,32,128,256,512] {
    for scale in [1,2] {
        let n = size * scale
        let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:n,pixelsHigh:n,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)
        let ctx = NSGraphicsContext.current!.cgContext
        ctx.scaleBy(x:CGFloat(n)/1024,y:CGFloat(n)/1024)
        let tile = NSBezierPath(roundedRect:NSRect(x:76,y:76,width:872,height:872),xRadius:198,yRadius:198)
        NSGradient(starting:NSColor(srgbRed:0.06,green:0.1,blue:0.19,alpha:1), ending:NSColor(srgbRed:0.11,green:0.32,blue:0.35,alpha:1))!.draw(in:tile,angle:90)
        func bar(_ x:Int,_ y:Int,_ w:Int,_ h:Int) {
            NSBezierPath(roundedRect:NSRect(x:x,y:y,width:w,height:h),xRadius:30,yRadius:30).fill()
        }
        NSColor.white.setFill()
        bar(218,645,240,62); bar(307,556,62,240); bar(566,645,240,62)
        ctx.saveGState()
        ctx.translateBy(x:338,y:348); ctx.rotate(by:.pi/4)
        bar(-128,-31,256,62); bar(-31,-128,62,256)
        ctx.restoreGState()
        NSColor(srgbRed:0.38,green:0.91,blue:0.76,alpha:1).setFill()
        bar(566,382,240,62); bar(566,252,240,62)
        let suffix = scale == 1 ? "" : "@2x"
        try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:"\(dir)/icon_\(size)x\(size)\(suffix).png"))
    }
}
func chunk(_ id:String, _ data:Data) -> Data {
    var length = UInt32(data.count+8).bigEndian
    return Data(id.utf8) + Data(bytes:&length,count:4) + data
}
var body = Data()
for (code,size) in [("icp4",16),("icp5",32),("icp6",64),("ic07",128),("ic08",256),("ic09",512),("ic10",1024)] {
    let double = size == 64 || size == 1024
    let base = double ? size/2 : size
    let suffix = double ? "@2x" : ""
    let url = URL(fileURLWithPath:"\(dir)/icon_\(base)x\(base)\(suffix).png")
    body.append(chunk(code,try Data(contentsOf:url)))
}
try chunk("icns",body).write(to:URL(fileURLWithPath:CommandLine.arguments[2]))
