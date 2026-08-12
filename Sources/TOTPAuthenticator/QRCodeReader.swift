import AppKit
import Foundation
import Vision

enum QRCodeReader {
    static func read(from url: URL) throws -> String {
        guard let image = NSImage(contentsOf: url),
              let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            throw TOTPError.unreadableImage
        }

        var payload: String?
        var requestError: Error?
        let request = VNDetectBarcodesRequest { request, error in
            requestError = error
            payload = (request.results as? [VNBarcodeObservation])?
                .first(where: { $0.symbology == .qr })?
                .payloadStringValue
        }
        request.symbologies = [.qr]
        try VNImageRequestHandler(cgImage: cgImage, options: [:]).perform([request])
        if let requestError { throw requestError }
        guard let payload, !payload.isEmpty else { throw TOTPError.qrNotFound }
        return payload
    }
}
