// Run from repository root: swift tools/art/render_battle_fx_batch1.swift
// Renders the approved effect sheets and the tool variants of Lumié’s original attack cuts.
import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

let rgb = CGColorSpace(name: CGColorSpace.sRGB)!
func canvas(_ w: Int, _ h: Int) -> CGContext {
    let c = CGContext(data:nil,width:w,height:h,bitsPerComponent:8,bytesPerRow:0,space:rgb,bitmapInfo:CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.translateBy(x:0,y:CGFloat(h)); c.scaleBy(x:1,y:-1)
    c.setLineCap(.round); c.setLineJoin(.round)
    return c
}
func read(_ path: String) -> CGImage {
    CGImageSourceCreateImageAtIndex(CGImageSourceCreateWithURL(URL(fileURLWithPath:path) as CFURL,nil)!,0,nil)!
}
func save(_ c: CGContext,_ path: String) {
    let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath:path) as CFURL,UTType.png.identifier as CFString,1,nil)!
    CGImageDestinationAddImage(destination,c.makeImage()!,nil)
    precondition(CGImageDestinationFinalize(destination),path)
}
func color(_ hex:Int,_ a:CGFloat = 1) -> CGColor {
    CGColor(srgbRed:CGFloat(hex >> 16 & 255)/255,green:CGFloat(hex >> 8 & 255)/255,blue:CGFloat(hex & 255)/255,alpha:a)
}
func pt(_ x:CGFloat,_ y:CGFloat) -> CGPoint { CGPoint(x:x,y:y) }
struct Brush {
    let c: CGContext
    func layer(x:CGFloat = 0,y:CGFloat = 0,a:CGFloat = 1,angle:CGFloat = 0,_ body: () -> Void) {
        c.saveGState(); c.translateBy(x:x,y:y); c.rotate(by:angle)
        if a < 1 { c.setAlpha(a); c.beginTransparencyLayer(auxiliaryInfo:nil) }
        body()
        if a < 1 { c.endTransparencyLayer() }
        c.restoreGState()
    }
    func path(_ body: (CGMutablePath)->Void) -> CGPath { let path = CGMutablePath(); body(path); return path }
    func line(_ path:CGPath,_ hex:Int,_ width:CGFloat,_ a:CGFloat = 1) {
        c.addPath(path); c.setStrokeColor(color(hex,a)); c.setLineWidth(width); c.strokePath()
    }
    func fill(_ path:CGPath,_ hex:Int,_ a:CGFloat = 1) { c.addPath(path); c.setFillColor(color(hex,a)); c.fillPath() }
    func poly(_ points:[CGPoint]) -> CGPath { path { $0.addLines(between:points); $0.closeSubpath() } }
    func segment(_ x:CGFloat,_ y:CGFloat,_ u:CGFloat,_ v:CGFloat) -> CGPath { path { $0.move(to:pt(x,y)); $0.addLine(to:pt(u,v)) } }
    func ellipse(_ x:CGFloat,_ y:CGFloat,_ rx:CGFloat,_ ry:CGFloat) -> CGPath { CGPath(ellipseIn:CGRect(x:x-rx,y:y-ry,width:rx*2,height:ry*2),transform:nil) }
    func arc(_ rx:CGFloat,_ ry:CGFloat,_ start:CGFloat,_ end:CGFloat) -> CGPath {
        path { p in
            p.move(to:pt(cos(start)*rx,sin(start)*ry))
            for step in 1...32 {
                let t = start + CGFloat(step)/32 * (end-start)
                p.addLine(to:pt(cos(t)*rx,sin(t)*ry))
            }
        }
    }
    func gradient(_ shape:CGPath,_ x:CGFloat,_ y:CGFloat,_ u:CGFloat,_ v:CGFloat,_ stops:[(CGFloat,CGColor)]) {
        c.saveGState(); c.addPath(shape); c.clip()
        let grad = CGGradient(colorsSpace:rgb,colors:stops.map(\.1) as CFArray,locations:stops.map(\.0))!
        c.drawLinearGradient(grad,start:pt(x,y),end:pt(u,v),options:[.drawsBeforeStartLocation,.drawsAfterEndLocation])
        c.restoreGState()
    }
    func glow(_ x:CGFloat,_ y:CGFloat,_ r:CGFloat,_ inner:Int,_ outer:Int,_ a:CGFloat) {
        let grad = CGGradient(colorsSpace:rgb,colors:[color(inner,a),color(outer,a*0.37),color(outer,0)] as CFArray,locations:[0,0.36,1])!
        c.drawRadialGradient(grad,startCenter:pt(x,y),startRadius:0,endCenter:pt(x,y),endRadius:r,options:[])
    }
    func fleck(_ x:CGFloat,_ y:CGFloat,_ angle:CGFloat,_ length:CGFloat,_ hex:Int) {
        layer(x:x,y:y,angle:angle) {
            let shape = poly([pt(-length*0.6,-1.25),pt(length,0),pt(-length*0.19,1.65)])
            line(shape,0x512d29,0.65,0.72); fill(shape,hex)
        }
    }
    func stamp(_ image: CGImage,_ x:CGFloat,_ y:CGFloat) {
        c.saveGState(); c.translateBy(x:x,y:y+CGFloat(image.height)); c.scaleBy(x:1,y:-1)
        c.draw(image,in:CGRect(x:0,y:0,width:image.width,height:image.height)); c.restoreGState()
    }
}

let brass = 0xdeb47e, ivory = 0xffe5b7, bronze = 0x965d3e, soot = 0x572f29
let thread = 0x729e91, pale = 0xd2dfbd, deep = 0x344039
let tau = CGFloat.pi*2

func key(_ b:Brush,_ scale:CGFloat = 1) {
    b.c.scaleBy(x:scale,y:scale)
    let bow = b.ellipse(0,0,6,5.5)
    let shaft = b.poly([pt(4,-2),pt(33,-2),pt(33,6),pt(29,6),pt(29,2),pt(25,2),pt(25,5.2),pt(21,5.2),pt(21,2),pt(4,2)])
    b.line(bow,soot,3.8); b.line(bow,bronze,2.3); b.line(b.arc(6,5.5,2.8,5.75),brass,1.45)
    b.line(shaft,soot,2.4)
    b.gradient(shaft,0,-2,0,5,[(0,color(brass)),(0.22,color(ivory)),(0.49,color(0xbb8248)),(1,color(0x743d26))]
    )
    b.line(b.segment(8,-0.7,19,-0.7),brass,0.52)
    b.line(b.segment(25,-0.6,30,-0.6),ivory,0.48)
}
func leaf(_ b:Brush,_ l:CGFloat,_ h:CGFloat) -> CGPath {
    b.path { p in
        p.move(to:pt(0,0))
        p.addCurve(to:pt(l,-h),control1:pt(l*0.26,-h*0.2),control2:pt(l*0.65,-h*0.48))
        p.addCurve(to:pt(0,0),control1:pt(l*0.77,h*0.57),control2:pt(l*0.28,h*0.27))
        p.closeSubpath()
    }
}
func burst(_ b:Brush,_ p:CGFloat,_ petals:Bool) {
    b.layer(a:1-0.88*p) {
        let spread = 0.65 + p*0.95
        b.c.scaleBy(x:spread,y:spread)
        b.glow(0,0,12,ivory,bronze,0.94-p*0.48)
        for i in 0..<(petals ? 4 : 3) {
            let angle = petals ? -0.7 + CGFloat(i)*tau/4 : -2.8 + CGFloat(i)*0.88
            b.layer(angle:angle) {
                if petals {
                    let petal = leaf(b,16+CGFloat(i%2)*2,2.8)
                    b.line(petal,soot,1.15,0.68)
                    b.gradient(petal,1,0,16,0,[(0,color(ivory)),(1,color(i%2 == 0 ? brass : bronze))])
                    b.line(b.segment(4,0,10,-0.7),ivory,0.62)
                } else {
                    let x = CGFloat(9+i%2*3)
                    let shape = b.poly([pt(x,-1),pt(x+3,-2),pt(x+5,0),pt(x+3,2.1),pt(x+2,1),pt(x,2.4)])
                    b.line(shape,soot,1.05); b.fill(shape,i%2 == 0 ? brass : bronze)
                    b.line(b.segment(x+1,-0.9,x+3,-1.1),ivory,0.7)
                }
            }
        }
    }
}
func sheet(_ name:String,_ w:Int,_ h:Int,_ draw:(Brush,CGFloat,Int)->Void) {
    for scale in [2,3] {
        let b = Brush(c:canvas(w*6*scale,h*scale))
        b.c.scaleBy(x:CGFloat(scale),y:CGFloat(scale))
        for i in 0..<6 {
            b.layer(x:CGFloat(w*i)) {
                b.c.clip(to:CGRect(x:1,y:1,width:w-2,height:h-2))
                draw(b,CGFloat(i)/5,i)
            }
        }
        save(b.c,"assets/fx/\(name)@\(scale)x.png")
    }
}
if !CommandLine.arguments.contains("--guests") {
    sheet("fx_keeper_key_sweep",96,80) { b,p,_ in
        b.layer(x:48,y:40,a:1-p*0.88,angle:-0.28) {
            let start = -0.12-2.18*min(1,p*1.7)
            let shape = b.path { path in
                // Join the two elliptical boundaries into a tapered ribbon.
                for step in 0...40 {
                    let outer = step <= 20
                    let angle = start + 1.4*CGFloat(outer ? step : 40-step)/20
                    let radius:CGFloat = outer ? 43 : 32
                    let point = pt(cos(angle)*radius,sin(angle)*(radius-9))
                    if step == 0 { path.move(to:point) } else { path.addLine(to:point) }
                }
                path.closeSubpath()
            }
            b.gradient(shape,-32,-27,34,19,[(0,color(ivory)),(0.33,color(brass)),(0.65,color(bronze,0.84)),(1,color(soot,0.36))])
            for (r,from,to,c,w) in [(42.0,0.03,0.45,ivory,1.25),(39,0.39,1.04,brass,0.85),(36,0.19,0.89,soot,1.20),(42,0.8,1.22,bronze,0.74)] {
                b.line(b.arc(r,r-9,start+from,start+to),c,w)
            }
        }
    }
    sheet("fx_keeper_key_hit",48,48) { b,p,_ in b.layer(x:24,y:24) { burst(b,p,false) } }
    sheet("fx_keeper_lantern_charge",48,48) { b,p,_ in
        b.layer(x:24,y:24,a:0.47+0.53*p) {
            b.glow(0,0,9+9*p,ivory,0xbc7446,0.86)
            b.fill(b.ellipse(0,0,1.5+p,2.3+p),ivory,0.94)
            for i in 0..<3 {
                let a = CGFloat(i)*tau/3+p
                let r = 15-10*p
                b.fleck(cos(a)*r,sin(a)*r,a,2.1,brass)
            }
        }
    }
    sheet("fx_keeper_lantern_bolt",48,24) { b,p,_ in
        b.glow(39,12,7 + sin(p*tau)*0.7,ivory,0xcd8a52,0.9)
        let trail = b.path { c in
            c.move(to:pt(3,15))
            c.addQuadCurve(to:pt(40,12),control:pt(26,5+sin(p*tau)))
            c.addQuadCurve(to:pt(3,15),control:pt(31,16))
            c.closeSubpath()
        }
        b.gradient(trail,3,13,40,12,[(0,color(bronze,0)),(0.52,color(bronze,0.5)),(0.84,color(brass,0.93)),(1,color(ivory))])
        b.fill(b.ellipse(39,12,3.25,1.6),ivory)
    }
    sheet("fx_keeper_lantern_hit",56,56) { b,p,_ in b.layer(x:28,y:28) { burst(b,p,true) } }
    sheet("fx_tailor_thread",96,32) { b,p,_ in
        b.layer(a:1-max(0,p-0.72)*2.6) {
            let start = max(0,p-0.68)*3.1
            let end = min(1,0.22+p*1.35)
            let strand = b.path { c in
                for i in 0...36 {
                    let t = start + (end-start)*CGFloat(i)/36
                    let point = pt(3+t*90,16+sin(t*tau)*(8-p*3))
                    if i == 0 { c.move(to:point) } else { c.addLine(to:point) }
                }
            }
            b.line(strand,deep,3.5); b.line(strand,thread,2.05)
            b.c.setLineDash(phase:p*14,lengths:[5,3,2,4]); b.line(strand,pale,0.85); b.c.setLineDash(phase:0,lengths:[])
        }
    }
    sheet("fx_tailor_ward",80,32) { b,p,_ in
        b.layer(x:40,y:16,a:1-max(0,p-0.56)*1.85) {
            let extent = min(1,0.19+p*2.4)
            let curve = b.arc(34,11,-0.22,-0.22+extent*tau)
            b.line(curve,deep,3.5); b.line(curve,thread,1.45)
            for i in 0..<Int(15*extent) {
                let angle = CGFloat(i)*tau/15-0.22
                let x = cos(angle)*34, y = sin(angle)*11
                let stitch = b.path { c in c.move(to:pt(x-1.5,y-2.3)); c.addQuadCurve(to:pt(x+1.55,y+2.3),control:pt(x+1.4,y-1)) }
                b.line(stitch,i%3 == 0 ? pale : thread,1.32)
            }
        }
    }
    sheet("fx_tailor_ward_break",48,48) { b,p,_ in
        b.layer(x:24,y:24,a:1-p*0.92) {
            for i in 0..<3 {
                let angle = CGFloat(i)*tau/3-0.6
                b.layer(angle:angle) {
                    let x = 2+p*10
                    let loose = b.path { c in
                        c.move(to:pt(x,0)); c.addQuadCurve(to:pt(x+6,-3),control:pt(x+3,-8))
                        c.addQuadCurve(to:pt(x+10,2),control:pt(x+5,4))
                    }
                    b.line(loose,deep,3.0); b.line(loose,thread,1.7)
                    b.fleck(x+9,1,0.3,2,pale)
                }
            }
        }
    }
    sheet("fx_dragon_breath",160,48) { b,p,_ in
        let reach = min(1,0.22+p*1.7)
        let fade = max(0,(p-0.49)/0.51)
        let length = 150*reach*(1-0.65*fade)
        b.layer(x:5+150*reach*fade*0.65,y:31.7,a:1-fade*0.89) {
            let strokes:[(CGFloat,CGFloat,CGFloat,Int,CGFloat)] = [
                (0.08,0.67,15,0x593438,0.8),(0.35,0.65,23,0x643b37,0.83),
                (0,0.96,18,0xc27b49,1),(0.27,0.63,21,0xa35537,0.92),
                (0.51,0.43,15,0x864734,0.82),(0.025,0.62,9,0xefc48d,0.94),
                (0.39,0.38,7,0xd69a60,0.91),(0.07,0.35,4,0xffd697,0.91)]
            for (offset,span,height,hex,a) in strokes {
                b.layer(x:length*offset) {
                    let fire = leaf(b,length*span,height*(0.84+0.16*sin(p*tau+offset*15)))
                    b.gradient(fire,0,0,length*span,-5,[(0,color(hex,a)),(0.61,color(hex,a)),(1,color(hex,a*0.11))])
                }
            }
            for i in 0..<4 {
                b.fleck(length*(0.28+CGFloat(i)*0.17),-6-CGFloat(i)*3-sin(p*tau+CGFloat(i))*3,-0.22,2.1+CGFloat(i%2),i%2 == 0 ? brass : 0xb96540)
            }
        }
    }
    sheet("fx_dragon_embers",48,40) { b,p,_ in
        b.layer(x:24,y:31.2) {
            b.glow(0,-4,15-p*4,0xebbd84,0xa6573d,0.63-p*0.26)
            for i in 0..<3 {
                let rise = 4+p*(12+CGFloat(i)*2)+CGFloat(i)*2.8
                b.fleck(CGFloat(i-1)*8,-rise,-1.32-CGFloat(i)*0.17,4.5-p*2,i%2 == 0 ? 0xd99660 : 0xa65a3c)
            }
        }
    }

    let frames = "assets/characters/innkeeper/cuts"
    let keys = [
        (pt(91,134),2.48,[pt(74,132),pt(83,133),pt(90,135),pt(86,143),pt(89,149),pt(86,153),pt(83,160),pt(78,174),pt(71,190),pt(70,201),pt(36,202),pt(31,163),pt(43,148),pt(45,132)]),
        (pt(91,87),-2.91,[pt(82,78),pt(89,82),pt(93,89),pt(97,98),pt(104,105),pt(103,111),pt(100,120),pt(98,128),pt(94,135),pt(88,144),pt(82,151),pt(55,154),pt(41,141),pt(43,106),pt(56,92),pt(73,88)]),
        (pt(245,90),-0.74,[pt(243,91),pt(249,94),pt(256,94),pt(259,90),pt(267,96),pt(274,111),pt(280,130),pt(276,152),pt(262,170),pt(240,169),pt(225,152),pt(222,132),pt(226,110),pt(236,102)]),
        (pt(207,162),1.2,[pt(204,164),pt(211,169),pt(216,166),pt(222,166),pt(232,178),pt(239,192),pt(232,215),pt(218,233),pt(200,231),pt(186,217),pt(189,194),pt(196,179)])
    ]
    for (i, spec) in keys.enumerated() {
        let img = read("\(frames)/attack_\(i).png")
        let b = Brush(c:canvas(img.width,img.height))
        b.stamp(img,0,0)
        b.c.setBlendMode(.clear)
        b.fill(b.poly(spec.2),0)
        if i == 1 {
            b.fill(b.poly([pt(91,147),pt(86,151),pt(81,149),pt(86,141)]),0)
        }
        b.c.setBlendMode(.normal)
        // Start the bow just outside the fingers so the original pixel-painted hand stays readable.
        b.layer(x:spec.0.x+cos(spec.1)*4,y:spec.0.y+sin(spec.1)*4,angle:spec.1) { key(b,1.6) }
        save(b.c,"\(frames)/attack_key_\(i).png")
        let src = URL(fileURLWithPath:"\(frames)/attack_\(i).png")
        let dst = URL(fileURLWithPath:"\(frames)/attack_lantern_\(i).png")
        try Data(contentsOf:src).write(to:dst)
    }

    // Remove the baked-in orange strokes only from the special release frames.
    // The ordinary attack files remain available to the existing player.
    func specialRelease(_ character: String, _ name: String, removing marks: [[CGPoint]]) {
        let cuts = "assets/characters/\(character)/cuts"
        let original = read("\(cuts)/attack_2.png")
        let b = Brush(c:canvas(original.width,original.height))
        b.stamp(original,0,0)
        b.c.setBlendMode(.clear)
        for mark in marks { b.fill(b.poly(mark),0) }
        save(b.c,"\(cuts)/\(name)_2.png")
    }
    specialRelease("tailor","ward",removing:[
        [pt(176,79),pt(183,69),pt(215,47),pt(249,49),pt(278,69),pt(292,93),pt(285,94),pt(268,81),pt(246,75),pt(220,72),pt(191,79)],
        [pt(162,147),pt(172,147),pt(188,148),pt(205,141),pt(220,121),pt(229,121),pt(224,143),pt(206,154),pt(192,163),pt(173,161),pt(161,153)]
    ])
    specialRelease("dragon","breath",removing:[
        [pt(295,76),pt(327,47),pt(366,44),pt(396,50),pt(414,54),pt(470,57),pt(470,192),pt(371,192),pt(377,172),pt(384,165),pt(393,134),pt(378,109),pt(348,105),pt(324,113),pt(296,112)]
    ])
    exit(0)
}

// Guest effects use original character frames and sounds. Draw the new FX on separate sheets.
func brushLine(_ b: Brush, _ path: CGPath, _ base: Int, _ light: Int, _ width: CGFloat) {
    b.line(path, 0x38282d, width + 2.2, 0.83)
    b.line(path, base, width)
    b.line(path, light, max(0.7, width * 0.32), 0.86)
}

func diamond(_ b: Brush, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
    b.poly([pt(x, y - ry), pt(x + rx, y), pt(x, y + ry), pt(x - rx, y)])
}

// 2차 · 사냥꾼, 마녀, 시계공, 음유시인
sheet("fx_hunter_arrow", 48, 24) { b, p, _ in
    let lift = sin(p * tau) * 1.2
    b.layer(x: 2, y: 13 + lift) {
        let feathers = b.poly([pt(7,0),pt(0,-4),pt(9,-4),pt(16,0),pt(9,4),pt(0,4)])
        b.line(feathers, 0x3e302c, 1.8)
        b.fill(feathers, 0xb5a488)
        brushLine(b, b.segment(7, 0, 38, 0), 0x9c7753, 0xffe2b1, 2)
        let head = b.poly([pt(35,-4),pt(44,0),pt(35,4),pt(37,0)])
        b.line(head, 0x413332, 1.6)
        b.fill(head, 0xe0dac4)
        b.line(b.segment(37, 0, 43, 0), 0xffefcd, 0.7)
    }
}
sheet("fx_hunter_ignite", 40, 40) { b, p, _ in
    b.layer(x: 20, y: 26, a: 1 - 0.7 * p) {
        b.glow(0, -4, 14, 0xf6ba6d, 0x9d5036, 0.6)
        for i in 0..<3 {
            let x = CGFloat(i - 1) * (4 + 6 * p)
            b.fleck(x, -4 - CGFloat(i) * 3 - p * 10, -1.22 + CGFloat(i) * 0.22, 4 - p, i == 1 ? 0xffd691 : 0xc87a4a)
        }
    }
}
sheet("fx_witch_rune", 32, 32) { b, p, _ in
    b.layer(x: 16, y: 16, angle: sin(p * tau) * 0.22) {
        b.glow(0, 0, 13, 0xd29cce, 0x754867, 0.57)
        brushLine(b, diamond(b, 0, 0, 6, 10), 0xa669a2, 0xf0c8df, 2.2)
        b.line(b.segment(0, -5, 0, 5), 0xf2d4e6, 1.15)
        b.fill(diamond(b, 0, 0, 2.5, 3.2), 0xf9dddf)
    }
}
sheet("fx_witch_rift", 56, 56) { b, p, _ in
    b.layer(x: 28, y: 30, a: 1 - 0.78 * p) {
        b.glow(0, 0, 20, 0xd09ebe, 0x764e7a, 0.55)
        for i in 0..<4 {
            b.layer(angle: CGFloat(i) * tau / 4 + 0.32) {
                let span = 9 + p * 15
                let split = b.path { $0.addLines(between: [pt(2,0),pt(span * 0.45,-4),pt(span * 0.57,0),pt(span,2)]) }
                brushLine(b, split, 0xa56b9e, 0xfad0dd, 2.8 - p)
            }
        }
    }
}
sheet("fx_clockmaker_gear", 56, 32) { b, p, _ in
    b.layer(x: 28, y: 16, a: 1 - 0.55 * p) {
        b.glow(0, 1, 14, brass, bronze, 0.48)
        for (x, radius) in [(-15.0, 5.0), (0.0, 9.0), (15.0, 5.0)] {
            b.layer(x: x, y: x == 0 ? 0 : 3, angle: p * (x == 0 ? 0.8 : -0.8)) {
                let teeth = (0..<32).map { i in
                    let angle = CGFloat(i) * tau / 32
                    let r = i % 4 < 2 ? radius + 1.8 : radius
                    return pt(r * cos(angle), r * sin(angle))
                }
                brushLine(b, b.poly(teeth), bronze, brass, 1.7)
                brushLine(b, b.segment(0, 0, radius * 0.4, -radius * 0.56), brass, ivory, 1.45)
            }
        }
    }
}
sheet("fx_bard_note", 48, 48) { b, p, _ in
    b.layer(x: 24, y: 31 - p * 11, a: 1 - 0.75 * p) {
        b.glow(0, -5, 15, 0xe0a6b1, 0xa0617b, 0.55)
        let wave = b.path {
            $0.move(to: pt(-18, 5))
            $0.addCurve(to: pt(18, -1), control1: pt(-3, -14), control2: pt(1, 10))
        }
        brushLine(b, wave, 0xad6a88, 0xf0bfb6, 2.4)
        b.fill(b.ellipse(1, -4, 3, 2), 0xffd8ba)
        brushLine(b, b.segment(4, -4, 4, -13), 0xbd7d91, 0xf2c1bb, 1.45)
    }
}

// 3차 · 요리사, 검사, 사서, 도공
sheet("fx_cook_meal", 48, 48) { b, p, _ in
    b.layer(x: 24, y: 33, a: 1 - 0.58 * p) {
        b.glow(0, -6, 17, 0xecb576, 0x995d43, 0.5)
        let bowl = b.path {
            $0.move(to: pt(-12, 0))
            $0.addQuadCurve(to: pt(12, 0), control: pt(0, 18))
            $0.closeSubpath()
        }
        b.line(bowl, 0x56352c, 2.1)
        b.fill(bowl, 0xbb8153)
        brushLine(b, b.ellipse(0, -1, 12, 3.1), 0xbe865b, 0xffd9a2, 1.6)
        for i in -1...1 {
            b.layer(x: CGFloat(i) * 6, y: -7 - p * 7) {
                let steam = b.path {
                    $0.move(to: pt(0, 0))
                    $0.addCurve(to: pt(0, -12), control1: pt(-7,-5), control2: pt(6,-7))
                }
                b.line(steam, 0xf2d6b2, 1.5, 0.8 - p * 0.45)
            }
        }
    }
}
sheet("fx_swordsman_edge", 56, 48) { b, p, _ in
    b.layer(x: 28, y: 24, a: 1 - 0.83 * p, angle: -0.63) {
        let span = 13 + p * 11
        let blade = b.poly([pt(-span,3),pt(-span * 0.36,-2),pt(span,-3),pt(span * 0.45,0)])
        b.line(blade, 0x775949, 1.65)
        b.fill(blade, 0xe2cfb1)
        b.line(b.segment(-span * 0.4, 0, span, -3), 0xffedd2, 1.3)
        b.fill(diamond(b, span * 0.75, -2, 2.4, 4.5), 0xf5c58a)
    }
}
sheet("fx_librarian_bookmark", 32, 40) { b, p, _ in
    b.layer(x: 16, y: 18 + min(p * 3, 1) * 3) {
        b.glow(0, 0, 12, 0xabbbd1, 0x484967, 0.48)
        let ribbon = b.poly([pt(-5,-10),pt(5,-10),pt(5,10),pt(0,6),pt(-5,10)])
        b.line(ribbon, 0x39304b, 2)
        b.fill(ribbon, 0x616a91)
        b.line(b.segment(-2, -7, -2, 4), 0xb6afd0, 1)
        b.fill(diamond(b, 1.2, -2, 1.8, 2.7), 0xd7c7ab)
        b.fill(diamond(b, 8 + p * 4, 3 + p * 5, 2, 3), 0x8d92b2, 0.7 * (1 - p))
    }
}
sheet("fx_potter_clay", 56, 32) { b, p, _ in
    b.layer(x: 28, y: 22, a: 1 - 0.64 * p) {
        b.glow(0, 0, 15, 0xdbac79, 0x956145, 0.47)
        for i in -1...1 {
            b.layer(x: CGFloat(i) * (16 - 7 * p), y: -5 * (1 - p), angle: CGFloat(i) * (0.48 - p * 0.4)) {
                let shard = b.poly([pt(-5,1),pt(-4,-7),pt(4,-9),pt(6,-2),pt(2,4)])
                b.line(shard, 0x624135, 1.9)
                b.fill(shard, i == 0 ? 0xc69163 : 0xae704e)
                b.line(b.segment(-3, -6, 3, -8), 0xe7ba87, 1.15)
            }
        }
    }
}

// 4차 · 배달부, 뱃사공, 거인, 목욕탕지기
sheet("fx_courier_seal", 48, 32) { b, p, _ in
    b.layer(x: 27, y: 15, a: 1 - 0.8 * p) {
        let tail = b.path {
            $0.move(to: pt(0, 0))
            $0.addCurve(to: pt(-12 - p * 11, 4), control1: pt(-8,-7), control2: pt(-11,7))
        }
        brushLine(b, tail, 0xb89470, 0xf0d7a7, 3.2)
        b.line(b.ellipse(2, 0, 7, 6.2), 0x673638, 2.5)
        b.fill(b.ellipse(2, 0, 7, 6.2), 0xa6584d)
        brushLine(b, diamond(b, 2, 0, 3.4, 2.6), 0xcf8071, 0xeeb095, 1.2)
    }
}
sheet("fx_ferryman_ripple", 64, 32) { b, p, _ in
    b.layer(x: 32, y: 22, a: 1 - 0.8 * p) {
        let span = 13 + p * 16
        for i in 0..<2 {
            b.layer(y: CGFloat(i) * 4) {
                let ripple = b.path {
                    $0.move(to: pt(-span, -2))
                    $0.addQuadCurve(to: pt(span, -4), control: pt(0, 9 - p * 3))
                }
                brushLine(b, ripple, 0x69919e, 0xbfd4c9, 2.2 - CGFloat(i) * 0.5)
            }
        }
        b.fleck(span * 0.5, -6 - p * 7, -1.15, 3, 0xc8d8ca)
        b.fleck(-span * 0.55, -4 - p * 4, -2.1, 2, 0x97b9bd)
    }
}
sheet("fx_giant_stone", 48, 40) { b, p, _ in
    b.layer(x: 24, y: 27, a: 1 - 0.79 * p) {
        let crack = b.path { $0.addLines(between: [pt(-16,4),pt(-6,1),pt(-2,4),pt(3,0),pt(15,-2)]) }
        b.line(crack, 0x4e505b, 2.2, 0.9 * p)
        b.line(crack, 0xc0b6a4, 0.85, 0.75 * p)
        for i in [-1.0, 1.0] {
            b.layer(x: i * (4 + p * 12), y: -5 - sin(p * .pi) * 12, angle: i * p * 1.25) {
                let chip = b.poly([pt(-4,-1),pt(-2,-5),pt(3,-4),pt(5,0),pt(1,4)])
                b.line(chip, 0x46414b, 2)
                b.fill(chip, 0x81818b)
                b.line(b.segment(-2, -4, 2, -3), 0xcdc4b2, 1.1)
            }
        }
    }
}
sheet("fx_bathkeeper_steam", 48, 48) { b, p, _ in
    b.layer(x: 24, y: 33, a: 1 - 0.75 * p) {
        b.glow(0, -6, 16, 0xb3cebc, 0x668e89, 0.5)
        for i in [-1.0, 1.0] {
            b.layer(x: i * 7, y: -p * 10) {
                let steam = b.path {
                    $0.move(to: pt(0, -3))
                    $0.addCurve(to: pt(i * 4, -20), control1: pt(i * 10,-9), control2: pt(-i * 6,-13))
                }
                brushLine(b, steam, 0x89aea4, 0xcee0ce, 1.65)
            }
        }
        let drop = b.path {
            $0.move(to: pt(0, -8))
            $0.addQuadCurve(to: pt(0, 4), control: pt(10, 2))
            $0.addQuadCurve(to: pt(0, -8), control: pt(-10, 2))
        }
        b.line(drop, 0x42615e, 1.6)
        b.fill(drop, 0xa0c1b1)
        b.line(b.segment(-2, -1, 0, -4), 0xe3e9d1, 0.95)
    }
}

// 5차 · 안내인, 토끼
sheet("fx_guide_waymark", 48, 32) { b, p, _ in
    b.layer(x: 24, y: 18, a: 1 - 0.73 * p) {
        b.glow(0, 0, 14, 0xd8cf9a, 0x739083, 0.52)
        for i in 0..<2 {
            let x = CGFloat(i) * 10 - 5 + p * 6
            let marker = b.path { $0.addLines(between: [pt(x - 4,-5),pt(x + 2,0),pt(x - 4,5)]) }
            brushLine(b, marker, 0x819d86, 0xe7d6a0, 2.4)
        }
    }
}
sheet("fx_rabbit_step", 48, 40) { b, p, i in
    if i == 0 {
        brushLine(b, b.ellipse(24, 32, 9, 3), 0x988ba3, 0xe7dfd2, 1.25)
    } else {
        b.layer(x: 24, y: 26, a: 1 - p * 0.79) {
            b.glow(0, -3, 15, 0xf0e0d4, 0x9d889f, 0.5)
            for side in [-1.0, 1.0] {
                b.layer(x: side * (4 + p * 5), y: -5 - p * 7, angle: side * 0.36) {
                    let ear = b.ellipse(0, -2, 2.7, 7.6)
                    b.line(ear, 0x74667e, 1.7)
                    b.fill(ear, 0xefe0d6)
                    b.line(b.segment(0, -6, 0, 0), 0xc6a3b0, 0.85)
                }
                b.fill(b.ellipse(side * (5 + p * 7), 5, 2.7, 1.4), 0xd8c4c8)
            }
        }
    }
}
