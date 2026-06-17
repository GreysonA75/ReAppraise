import UIKit

enum ExternalLinkOpener {
    static func open(_ url: URL) {
        UIApplication.shared.open(url)
    }
}
