//
//  ConfettiView.swift
//  ADHD_Project
//
//  Created by PETER KIMOTHO on 24/03/2026.
//

import SwiftUI

struct ConfettiParticle: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var color: Color
    var scale: CGFloat
    var rotation: Double
    var xVelocity: CGFloat
    var yVelocity: CGFloat
}

struct ConfettiView: View {
    @Binding var isTriggered: Bool
    @State private var particles: [ConfettiParticle] = []
    
    let colors: [Color] = [.brand, .brandGreen, .brandBlue, Color(hex: "#FF2D55"), Color(hex: "#AF52DE")]
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                ForEach(particles) { particle in
                    RoundedRectangle(cornerRadius: 3)
                        .fill(particle.color)
                        .frame(width: 8, height: 16)
                        .scaleEffect(particle.scale)
                        .rotationEffect(.degrees(particle.rotation))
                        .position(x: particle.x, y: particle.y)
                        .opacity(particle.y > geo.size.height ? 0 : 1.0) // Fade out as it falls
                }
            }
            .onChange(of: isTriggered) { oldValue, newValue in
                if newValue {
                    fireConfetti(in: geo.size)
                }
            }
        }
        .allowsHitTesting(false) // Don't block taps underneath
    }
    
    private func fireConfetti(in size: CGSize) {
        // Create 60 particles originating from the center
        particles = (0..<60).map { _ in
            let randomAngle = Double.random(in: -Double.pi...Double.pi)
            let randomSpeed = CGFloat.random(in: 100...350)
            
            return ConfettiParticle(
                x: size.width / 2,
                y: size.height / 2,
                color: colors.randomElement()!,
                scale: CGFloat.random(in: 0.5...1.5),
                rotation: Double.random(in: 0...360),
                xVelocity: cos(randomAngle) * randomSpeed,
                yVelocity: sin(randomAngle) * randomSpeed - 400 // Initial upwards burst
            )
        }
        
        // Physics loop
        let duration = 2.5
        let frames = Int(duration * 60)
        let interval = duration / Double(frames)
        
        for i in 0..<frames {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * interval) {
                for j in particles.indices {
                    // Apply gravity
                    particles[j].yVelocity += 15 // Gravity pull
                    
                    // Add wind resistance (horizontal slowing)
                    particles[j].xVelocity *= 0.98
                    
                    // Update positions
                    particles[j].x += particles[j].xVelocity * CGFloat(interval)
                    particles[j].y += particles[j].yVelocity * CGFloat(interval)
                    
                    // Spin
                    particles[j].rotation += particles[j].xVelocity * 0.1
                }
            }
        }
        
        // Reset trigger after animation finishes
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
            isTriggered = false
            particles.removeAll()
        }
    }
}
