import AppKit

let arguments = CommandLine.arguments
if let flag = arguments.firstIndex(of: "--render-preview"), arguments.indices.contains(flag + 1) {
    do {
        try PreviewRenderer.render(to: URL(fileURLWithPath: arguments[flag + 1]))
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("Preview failed: \(error)\n".utf8))
        exit(1)
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
