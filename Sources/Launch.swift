import Foundation

struct LaunchOptions {
    var demo: String?
    var dataDirectory: URL?
    var selftest = false
    var windowIDFile: String?
    var screenshotPath: String?

    static func parse(_ arguments: [String]) -> LaunchOptions {
        var options = LaunchOptions()
        var index = 1
        while index < arguments.count {
            let arg = arguments[index]
            switch arg {
            case "--demo":
                if index + 1 < arguments.count {
                    options.demo = arguments[index + 1]
                    index += 1
                }
            case "--data-dir":
                if index + 1 < arguments.count {
                    options.dataDirectory = URL(fileURLWithPath: arguments[index + 1], isDirectory: true)
                    index += 1
                }
            case "--selftest":
                options.selftest = true
            case "--window-id-file":
                if index + 1 < arguments.count {
                    options.windowIDFile = arguments[index + 1]
                    index += 1
                }
            case "--screenshot":
                if index + 1 < arguments.count {
                    options.screenshotPath = arguments[index + 1]
                    index += 1
                }
            default:
                break
            }
            index += 1
        }
        return options
    }
}
