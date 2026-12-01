import AppKit
import CoreText
import ImageIO

// A sheet of painted paper opens on thirty triangular bamboo-backed faces.
let hinge = CGPoint(x: 500, y: 568)
let openingTime = 4.2
let faceCount = 30
let spread = 1.36

func ray(_ u: Double, radius: Double, opening: Double) -> CGPoint {
    let angle = spread * (2*u - 1) * (0.025 + 0.975*opening)
    let depth = cos(u * Double(faceCount) * .pi) * (20 - 13*opening) * radius/430
    let yaw = -0.25 + 0.09*opening
    let x = radius*sin(angle)
    return CGPoint(x: hinge.x + x*cos(yaw) + depth*sin(yaw),
                   y: hinge.y - radius*cos(angle)*cos(0.21) - depth*sin(0.21) + x*0.035)
}

func ink(_ red: Int, _ green: Int, _ blue: Int) -> CGColor {
    CGColor(srgbRed: CGFloat(red)/255, green: CGFloat(green)/255, blue: CGFloat(blue)/255, alpha: 1)
}

final class FanView: NSView {
    private let printImage: CGImage
    private let columns = 172, rows = 78
    private let grid: CGContext
    private let font = CTFontCreateWithName("Menlo" as CFString, 9.6, nil)
    private var glyphs = [Character: CGGlyph]()
    private var timer: Timer?
    private var opening = 0.0
    private var time = 0.0
    private let background = ink(16, 15, 22)

    init(printImage: CGImage) {
        self.printImage = printImage
        grid = CGContext(data: nil, width: columns, height: rows, bitsPerComponent: 8,
                         bytesPerRow: columns*4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                         bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        super.init(frame: NSRect(x: 0, y: 0, width: 1000, height: 720))
        grid.translateBy(x: 0, y: CGFloat(rows))
        grid.scaleBy(x: CGFloat(columns)/1000, y: -CGFloat(rows)/720)
        for code in UInt16(32)...126 {
            var scalar = code, glyph: CGGlyph = 0
            CTFontGetGlyphsForCharacters(font, &scalar, &glyph, 1)
            glyphs[Character(UnicodeScalar(code)!)] = glyph
        }
    }
    required init?(coder: NSCoder) { nil }
    override var acceptsFirstResponder: Bool { true }

    func unfold() {
        timer?.invalidate()
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        time = reduced ? 1 : 0
        opening = time
        needsDisplay = true
        guard !reduced else { return }
        let start = ProcessInfo.processInfo.systemUptime
        let clock = Timer(timeInterval: 1/30, repeats: true) { [weak self] clock in
            guard let self = self else { clock.invalidate(); return }
            self.time = min(1, (ProcessInfo.processInfo.systemUptime-start)/openingTime)
            self.opening = self.time*self.time*(3-2*self.time)
            self.needsDisplay = true
            if self.time == 1 { clock.invalidate(); self.timer = nil }
        }
        timer = clock
        RunLoop.main.add(clock, forMode: .common)
    }

    override func keyDown(with event: NSEvent) {
        switch event.keyCode {
        case 49: if !event.isARepeat { unfold() }
        case 53: window?.performClose(nil)
        default: super.keyDown(with: event)
        }
    }

    private func line(_ a: CGPoint, _ b: CGPoint, color: CGColor, width: CGFloat) {
        grid.setStrokeColor(color); grid.setLineWidth(width)
        grid.beginPath(); grid.move(to: a); grid.addLine(to: b); grid.strokePath()
    }
    private func polygon(_ points: [CGPoint]) {
        grid.beginPath(); grid.addLines(between: points); grid.closePath()
    }

    private func paintPaper() {
        // Each sector is a linear map about the hinge. The painted sheet follows its folds.
        for face in 0..<faceCount {
            let u = Double(face)/Double(faceCount), v = Double(face+1)/Double(faceCount)
            let a = ray(u, radius: 430, opening: opening), b = ray(v, radius: 430, opening: opening)
            let corners = [ray(u,radius:207,opening:opening), ray(v,radius:207,opening:opening), b, a]
            let p = spread*(2*u-1), q = spread*(2*v-1)
            let sx = 430*sin(p), sy = -430*cos(p), tx = 430*sin(q), ty = -430*cos(q)
            let det = sx*ty-sy*tx
            let ax = a.x-hinge.x, ay = a.y-hinge.y, bx = b.x-hinge.x, by = b.y-hinge.y
            let m = CGAffineTransform(a:(ax*ty-bx*sy)/det, b:(ay*ty-by*sy)/det,
                                      c:(bx*sx-ax*tx)/det, d:(by*sx-ay*tx)/det, tx:0, ty:0)
            grid.saveGState()
            polygon(corners); grid.clip()
            grid.setFillColor(ink(76,99,120)); grid.fill(CGRect(x:0,y:0,width:1000,height:720))
            grid.saveGState()
            grid.translateBy(x:hinge.x,y:hinge.y); grid.concatenate(m)
            grid.translateBy(x:-hinge.x,y:720-hinge.y); grid.scaleBy(x:1,y:-1)
            grid.draw(printImage,in:CGRect(x:0,y:0,width:1000,height:720))
            grid.restoreGState()
            let shade = face.isMultiple(of: 2)
            let end = shade ? CGColor(gray:0.08,alpha:0.18+0.2*(1-opening)) : CGColor(gray:1,alpha:0.17)
            let gradient = CGGradient(colorsSpace:nil,colors:[CGColor(gray:0,alpha:0.03),end] as CFArray,locations:[0,1])!
            grid.drawLinearGradient(gradient,start:a,end:b,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
            grid.restoreGState()
            line(a,b,color:ink(171,171,169),width:1.5)
        }
    }

    private func paintFan() {
        grid.clear(CGRect(x:0,y:0,width:1000,height:720))
        let bamboo = ink(215,173,117)
        for i in stride(from:0,through:faceCount,by:2) {
            let u = Double(i)/Double(faceCount)
            polygon([ray(u,radius:8,opening:opening),ray(max(0,u-0.007),radius:206,opening:opening),
                     ray(u,radius:213,opening:opening),ray(min(1,u+0.007),radius:206,opening:opening)])
            grid.setFillColor(bamboo); grid.fillPath()
        }
        paintPaper()
        grid.setLineCap(.round)
        for u in [0.0,1.0] { line(hinge,ray(u,radius:434,opening:opening),color:bamboo,width:8) }
        grid.setFillColor(bamboo); grid.fillEllipse(in:CGRect(x:hinge.x-20,y:hinge.y-4,width:40,height:21))
        let knot = CGPoint(x:hinge.x+2+5*sin(time*2.1),y:hinge.y+45)
        let loop = CGPoint(x:knot.x+5,y:hinge.y+19)
        let silk = ink(218,131,153)
        line(hinge,loop,color:silk,width:3); line(loop,knot,color:silk,width:3)
        grid.setFillColor(silk); grid.fillEllipse(in:CGRect(x:knot.x-4,y:knot.y-5,width:8,height:11))
        for i in 0..<16 {
            line(knot,CGPoint(x:knot.x-9+Double(i)*1.2,y:knot.y+53+Double(i%3)),color:silk,width:1.1)
        }
    }

    override func draw(_ dirtyRect: NSRect) {
        guard let out = NSGraphicsContext.current?.cgContext else { return }
        out.setFillColor(background); out.fill(bounds)
        paintFan()
        let pixels = grid.data!.assumingMemoryBound(to: UInt8.self)
        let zoom = min(bounds.width/1000,bounds.height/720)
        out.saveGState()
        defer { out.restoreGState() }
        out.translateBy(x:(bounds.width-1000*zoom)/2,y:(bounds.height-720*zoom)/2)
        out.scaleBy(x:zoom,y:zoom)
        // A faint highlight on each raised edge keeps the pleats visible between characters.
        out.saveGState()
        out.translateBy(x:0,y:720); out.scaleBy(x:1,y:-1)
        for face in 0..<faceCount {
            let u=Double(face)/Double(faceCount), v=Double(face+1)/Double(faceCount)
            let a=ray(u,radius:430,opening:opening), b=ray(v,radius:430,opening:opening)
            out.saveGState()
            out.beginPath()
            out.addLines(between:[ray(u,radius:207,opening:opening),ray(v,radius:207,opening:opening),b,a])
            out.closePath(); out.clip()
            let crest = CGColor(srgbRed:0.54,green:0.65,blue:0.70,alpha:0.06+0.03*(1-opening))
            let valley = CGColor(srgbRed:0.14,green:0.20,blue:0.26,alpha:0.025)
            let tones = face.isMultiple(of:2) ? [crest,valley] : [valley,crest]
            let light = CGGradient(colorsSpace:nil,colors:tones as CFArray,locations:[0,1])!
            out.drawLinearGradient(light,start:a,end:b,options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
            out.restoreGState()
        }
        out.restoreGState()
        let cw = 1000/Double(columns), ch = 720/Double(rows)
        func signal(_ i: Int) -> Double {
            38*Double(pixels[i+3])/255 + 0.46*Double(pixels[i]) + 0.40*Double(pixels[i+1]) + 0.14*Double(pixels[i+2])
        }
        for row in 1..<rows-1 {
            for col in 1..<columns-1 {
                let i = 4*(row*columns+col), alpha = Double(pixels[i+3])/255
                if alpha < 0.24 { continue }
                var r = Double(pixels[i])/alpha, g = Double(pixels[i+1])/alpha, b = Double(pixels[i+2])/alpha
                let dx = signal(i+4)-signal(i-4), dy = (signal(i+4*columns)-signal(i-4*columns))/1.6
                let edge = hypot(dx,dy)>46
                let x = (Double(col)+0.5)*cw, y = (Double(row)+0.5)*ch
                var alphabet: String, light = 1.0
                if edge {
                    if abs(dx)>2.1*abs(dy) { alphabet = dx>0 ? "([" : ")]" }
                    else if abs(dy)>1.8*abs(dx) { alphabet = dy>0 ? "-=" : "_-" }
                    else { alphabet = dx*dy>0 ? "/" : "\\" }
                    light = 1.15
                } else if r>g*1.7 && r>b*1.65 { alphabet="086%89" }
                else if r>g*1.2 && b>g*0.9 { alphabet="8%{*}3" }
                else if r>197 && g>188 && b>143 && r-g<46 { alphabet="087%#" }
                else if r>g*1.08 && g>b*1.14 { alphabet=":|1!" }
                else if b>r*1.9 && g>r*1.52 { alphabet="234=7" }
                else {
                    let fold = min(1,signal(i)/200)
                    alphabet = fold>0.72 ? " .:/|:,-" : "   .:,'~"
                    let u = min(1,max(0,0.5+atan2(x-hinge.x,hinge.y-y)/(2*spread*(0.025+0.975*opening))))
                    r=142+55*u; g=188-13*u; b=221+8*sin(.pi*u)
                    light=0.16+0.75*fold*fold
                }
                let index = (col+col/7*3+row*3+row/3)%alphabet.utf8.count
                let char = alphabet[alphabet.index(alphabet.startIndex,offsetBy:index)]
                if char==" " { continue }
                guard var glyph = glyphs[char] else { continue }
                out.setFillColor(red:min(1,r*light/255),green:min(1,g*light/255),blue:min(1,b*light/255),alpha:1)
                var position = CGPoint(x:x-cw/2,y:720-y-3.2)
                CTFontDrawGlyphs(font,&glyph,&position,1,out)
            }
        }
    }
}

final class FanApp: NSObject, NSApplicationDelegate, NSWindowDelegate {
    let view: FanView
    var window: NSWindow?
    init(image: CGImage) { view = FanView(printImage:image) }
    func applicationDidFinishLaunching(_ notification: Notification) {
        let window = NSWindow(contentRect:NSRect(x:0,y:0,width:900,height:648),
                              styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
        self.window=window
        window.title="Moonlit Fan — ASCII Art"
        window.contentView=view; window.delegate=self
        window.contentMinSize=NSSize(width:360,height:260)
        window.center(); window.makeKeyAndOrderFront(nil); window.makeFirstResponder(view)
        NSApp.activate(ignoringOtherApps:true)
        view.unfold()
        print("Moonlit Fan is open. Space to replay, Esc to close.")
        fflush(stdout)
    }
    func windowWillClose(_ notification: Notification) { NSApp.terminate(nil) }
}

let art = URL(fileURLWithPath:#filePath).deletingLastPathComponent().appendingPathComponent("assets/moon-print.png")
guard let source = CGImageSourceCreateWithURL(art as CFURL,nil),
      let image = CGImageSourceCreateImageAtIndex(source,0,nil) else {
    fputs("Could not load fan artwork: "+art.path+"\n",stderr); exit(1)
}
let app = NSApplication.shared
let delegate = FanApp(image:image)
app.setActivationPolicy(.regular)
app.delegate=delegate
app.run()
