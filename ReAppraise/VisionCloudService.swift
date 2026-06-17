import Foundation
import UIKit
import FirebaseFunctions

struct VisionHints {
    let ocrText: String
    let logos: [String]
    let labels: [String]
    let webEntities: [String]
    let bestGuessLabels: [String]
}

enum VisionCloudService {
    static func fetchHints(image: UIImage) async throws -> VisionHints {
        let resized = image.resized(maxSide: 1024) ?? image
        guard let jpeg = resized.jpegData(compressionQuality: 0.7) else {
            throw NSError(domain: "VisionCloudService", code: 1,
                          userInfo: [NSLocalizedDescriptionKey: "JPEG encode failed"])
        }

        let b64 = jpeg.base64EncodedString()

        let callable = Functions.functions().httpsCallable("getVisionHints")
        let result = try await callable.call(["imageBase64": b64])

        guard let data = result.data as? [String: Any] else {
            return VisionHints(ocrText: "", logos: [], labels: [], webEntities: [], bestGuessLabels: [])
        }

        return VisionHints(
            ocrText: (data["ocrText"] as? String) ?? "",
            logos: (data["logos"] as? [String] ?? []).filter { !$0.isEmpty },
            labels: (data["labels"] as? [String] ?? []).filter { !$0.isEmpty },
            webEntities: (data["webEntities"] as? [String] ?? []).filter { !$0.isEmpty },
            bestGuessLabels: (data["bestGuessLabels"] as? [String] ?? []).filter { !$0.isEmpty }
        )
    }
}

private extension UIImage {
    func resized(maxSide: CGFloat) -> UIImage? {
        let w = size.width, h = size.height
        let maxCurrent = max(w, h)
        guard maxCurrent > maxSide else { return self }

        let scale = maxSide / maxCurrent
        let newSize = CGSize(width: w * scale, height: h * scale)

        UIGraphicsBeginImageContextWithOptions(newSize, true, 1.0)
        defer { UIGraphicsEndImageContext() }
        draw(in: CGRect(origin: .zero, size: newSize))
        return UIGraphicsGetImageFromCurrentImageContext()
    }
}
