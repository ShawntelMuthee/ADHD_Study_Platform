//
//  AudioSynthesizer.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import AVFoundation

final class FocusAudioEngine {
    static let shared = FocusAudioEngine()
    
    private let engine = AVAudioEngine()
    private let playerNode = AVAudioPlayerNode()
    private var buffer: AVAudioPCMBuffer?
    var isPlaying = false
    
    init() {
        setupBrownNoise()
    }
    
    // Synthesize mathematically perfect Brown Noise (1/f^2)
    private func setupBrownNoise() {
        let format = AVAudioFormat(standardFormatWithSampleRate: 44100, channels: 1)!
        engine.attach(playerNode)
        engine.connect(playerNode, to: engine.mainMixerNode, format: format)
        
        // 5 seconds looping buffer
        let length = AVAudioFrameCount(format.sampleRate * 5)
        buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: length)!
        buffer?.frameLength = length
        
        let channels = Int(format.channelCount)
        for ch in 0..<channels {
            var lastOut: Float = 0
            for i in 0..<Int(length) {
                // Generate White Noise
                let white = Float.random(in: -1...1)
                
                // Low-pass filter (integrator) turns White into Brown noise
                // Alpha of 0.02 creates a deep rumble
                let out = (lastOut + (0.02 * white)) / 1.02
                lastOut = out
                
                // Volume scaling
                buffer?.floatChannelData?[ch][i] = out * 3.5
            }
        }
        
        // Output volume reduction so it's background noise
        engine.mainMixerNode.outputVolume = 0.5
        
        do {
            try engine.start()
        } catch {
            print("Audio Engine failed to start: \(error)")
        }
    }
    
    func toggle() {
        guard let b = buffer else { return }
        
        if isPlaying {
            playerNode.pause()
            isPlaying = false
        } else {
            // Loop indefinitely
            playerNode.scheduleBuffer(b, at: nil, options: .loops, completionHandler: nil)
            playerNode.play()
            isPlaying = true
        }
    }
    
    func stop() {
        playerNode.stop()
        isPlaying = false
    }
}
