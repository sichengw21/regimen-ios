import Foundation
import UIKit
import Vision
import RegimenCore

enum LabelOCRService {
    static func recognize(image: UIImage) async throws -> ParsedLabel {
        guard let cgImage = image.cgImage else {
            throw LookupFailure.decoding("Could not read that photo.")
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let observations = (request.results as? [VNRecognizedTextObservation]) ?? []
                let lines = observations.compactMap { $0.topCandidates(1).first?.string }
                let parsed = LabelOCRParser.parse(lines.joined(separator: "\n"))
                continuation.resume(returning: parsed)
            }
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }
}
