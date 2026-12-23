import AppKit

let options = LaunchOptions.parse(CommandLine.arguments)

if options.selftest {
    let directory = options.dataDirectory ?? URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("MargiloSelfTest", isDirectory: true)
    let passed = SelfTest.run(dataDir: directory)
    exit(passed ? 0 : 1)
}

let app = NSApplication.shared
let delegate = AppDelegate(options: options)
app.delegate = delegate
app.run()
