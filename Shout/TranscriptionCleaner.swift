//
//  TranscriptionCleaner.swift
//  Shout
//
//  Created by Claude on 1/12/26.
//

import Foundation
import FoundationModels

/// Cleans up transcribed speech using Apple's on-device Foundation Models.
/// Removes filler words (um, uh, like, you know, etc.) while preserving meaning.
@available(macOS 26.0, *)
@MainActor
class TranscriptionCleaner {

    // MARK: - Properties

    /// Whether Foundation Models are available on this device
    private(set) var isAvailable: Bool = false

    /// Reason for unavailability (if any)
    private(set) var unavailabilityReason: String?

    // MARK: - Initialization

    init() {
        checkAvailability()
    }

    // MARK: - Availability

    /// Check if Foundation Models are available
    private func checkAvailability() {
        switch SystemLanguageModel.default.availability {
        case .available:
            isAvailable = true
            unavailabilityReason = nil
        case .unavailable(let reason):
            isAvailable = false
            unavailabilityReason = switch reason {
            case .appleIntelligenceNotEnabled:
                "Apple Intelligence is not enabled. Enable it in System Settings."
            case .deviceNotEligible:
                "This device does not support Apple Intelligence."
            case .modelNotReady:
                "The language model is not ready yet. Please try again later."
            @unknown default:
                "The language model is unavailable."
            }
        }
    }

    // MARK: - Text Cleanup

    /// Clean up transcribed text by removing filler words.
    /// - Parameter text: The raw transcription text
    /// - Returns: Cleaned text with filler words removed
    func clean(_ text: String) async throws -> String {
        guard isAvailable else {
            // Return original text if Foundation Models unavailable
            return text
        }

        // Skip processing for very short text
        guard text.count > 10 else {
            return text
        }

        let session = LanguageModelSession {
            """
            You are a transcription cleanup assistant. Your only job is to remove filler words \
            and speech disfluencies from transcribed text while preserving the exact meaning \
            and intent.

            Remove these filler words/sounds: um, uh, ah, er, eh, like (when used as filler), \
            you know, I mean, basically, actually, literally, so (at start of sentences), \
            well (at start of sentences), right, okay/ok (when used as fillers).

            Rules:
            - Keep "like" when it means "similar to" or "enjoy" (e.g., "I like pizza")
            - Keep the original punctuation and capitalization style
            - Do not add, change, or rephrase any content
            - Do not add any commentary or explanation
            - Return ONLY the cleaned text, nothing else
            - If there are no filler words, return the text unchanged
            """
        }

        let response = try await session.respond(to: text)

        // Extract the text content from the response
        let cleanedText = response.content.trimmingCharacters(in: .whitespacesAndNewlines)

        // If the model returned empty or significantly different length, return original
        guard !cleanedText.isEmpty,
              cleanedText.count >= text.count / 2 else {
            return text
        }

        return cleanedText
    }
}
