// 대화 캡처 읽기(맥 Vision, 2026-12-11): chat_ocr <그림 파일> [언어 코드,…] → JSON 줄 목록 [{t, x0, x1, y}] (좌표 0~1, y 는 위에서부터).
// 빌드: swiftc -O chat_ocr.swift -o ~/chatlish-data/ocr/chat_ocr
import Foundation
import Vision
import AppKit

let args = CommandLine.arguments
guard args.count >= 2, let img = NSImage(contentsOfFile: args[1]), let cg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
    print("[]"); exit(1)
}
let req = VNRecognizeTextRequest()
req.recognitionLevel = .accurate
req.usesLanguageCorrection = true
if #available(macOS 13.0, *) { req.automaticallyDetectsLanguage = true }
if args.count >= 3 {
    let want = args[2].split(separator: ",").map(String.init)
    let ok = (try? req.supportedRecognitionLanguages()) ?? []
    let use = want.compactMap { w in ok.first { $0 == w || $0.hasPrefix(w + "-") } }
    if !use.isEmpty { req.recognitionLanguages = use }
}
try? VNImageRequestHandler(cgImage: cg, options: [:]).perform([req])
var out: [[String: Any]] = []
for o in req.results ?? [] {
    guard let c = o.topCandidates(1).first else { continue }
    let b = o.boundingBox
    out.append(["t": c.string, "x0": Double(b.minX), "x1": Double(b.maxX), "y": Double(1 - b.maxY), "h": Double(b.height)])
}
out.sort { ($0["y"] as! Double) < ($1["y"] as! Double) }
let data = try! JSONSerialization.data(withJSONObject: out, options: [])
print(String(data: data, encoding: .utf8)!)
