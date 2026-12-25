//
//  Transcriber.swift
//  whisperFree
//

import AVFoundation
import whisper

/// Turns a recorded WAV file into text with whisper.cpp.
///
/// It's an `actor`, so calls wait their turn (whisper.cpp can't run two
/// transcriptions at once on one model) and the work runs off the main
/// thread. The model is loaded on first use and kept until the app quits.
actor Transcriber {
    static let shared = Transcriber()

    /// Pointer to the loaded whisper model, or nil until first use.
    private var ctx: OpaquePointer?

    /// Set once the app is quitting, so nothing loads the model again.
    private var isShutDown = false

    /// Unloads the model. Call this before the app quits: whisper.cpp's GPU
    /// (Metal) code aborts the app on exit if a model is still loaded.
    /// Because this is an actor, it waits for any running transcription to
    /// finish first.
    func shutdown() {
        isShutDown = true
        if let ctx {
            whisper_free(ctx)
            self.ctx = nil
        }
    }

    /// Loads the bundled model the first time, then reuses it.
    private func loadModel() -> OpaquePointer? {
        if let ctx { return ctx }
        guard !isShutDown else { return nil }
        guard let path = Bundle.main.path(forResource: "ggml-base.en", ofType: "bin") else {
            print("❌ ggml-base.en.bin is not in the app bundle")
            return nil
        }
        ctx = whisper_init_from_file_with_params(path, whisper_context_default_params())
        return ctx
    }

    /// Reads a 16 kHz mono WAV file into samples (16,000 numbers per second).
    private func readSamples(_ url: URL) throws -> [Float] {
        let file = try AVAudioFile(forReading: url)
        guard file.length > 0, let buffer = AVAudioPCMBuffer(
            pcmFormat: file.processingFormat,
            frameCapacity: AVAudioFrameCount(file.length)
        ) else { return [] }
        try file.read(into: buffer)
        guard let data = buffer.floatChannelData else { return [] }
        return Array(UnsafeBufferPointer(start: data[0], count: Int(buffer.frameLength)))
    }

    /// Returns the spoken text, or nil if the recording was empty or failed.
    func transcribe(_ url: URL) -> String? {
        guard let ctx = loadModel(),
              let samples = try? readSamples(url), !samples.isEmpty else { return nil }

        var params = whisper_full_default_params(WHISPER_SAMPLING_GREEDY)
        params.print_progress = false
        guard whisper_full(ctx, params, samples, Int32(samples.count)) == 0 else { return nil }

        var text = ""
        for i in 0..<whisper_full_n_segments(ctx) {
            text += String(cString: whisper_full_get_segment_text(ctx, i))
        }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
