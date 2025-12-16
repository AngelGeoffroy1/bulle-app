import SwiftUI

struct TypewriterText: View {
    let words: [String]
    let typingSpeed: Double
    let pauseDuration: Double
    
    @State private var currentWordIndex = 0
    @State private var displayedText = ""
    @State private var isTyping = true
    @State private var charIndex = 0
    @State private var showCursor = true
    @State private var isWordComplete = false
    
    init(words: [String], typingSpeed: Double = 0.08, pauseDuration: Double = 2.0) {
        self.words = words
        self.typingSpeed = typingSpeed
        self.pauseDuration = pauseDuration
    }
    
    var body: some View {
        HStack(spacing: 0) {
            Text(displayedText)
                .font(.bubbleTitle2)
                .foregroundStyle(Color.bubbleAccent)
            
            // Ajouter "..." quand le mot est complet
            if isWordComplete {
                Text("...")
                    .font(.bubbleTitle2)
                    .foregroundStyle(Color.bubbleAccent)
            }
            
            // Curseur clignotant
            Text("|")
                .font(.bubbleTitle2)
                .foregroundStyle(Color.bubbleAccent)
                .opacity(showCursor ? 1 : 0)
        }
        .onAppear {
            startCursorBlink()
            startTyping()
        }
    }
    
    private func startCursorBlink() {
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            withAnimation(.easeInOut(duration: 0.1)) {
                showCursor.toggle()
            }
        }
    }
    
    private func startTyping() {
        guard !words.isEmpty else { return }
        
        isWordComplete = false
        let currentWord = words[currentWordIndex]
        
        // Typing animation
        Timer.scheduledTimer(withTimeInterval: typingSpeed, repeats: true) { timer in
            if charIndex < currentWord.count {
                let index = currentWord.index(currentWord.startIndex, offsetBy: charIndex)
                displayedText.append(currentWord[index])
                charIndex += 1
            } else {
                timer.invalidate()
                isWordComplete = true
                
                // Pause before erasing
                DispatchQueue.main.asyncAfter(deadline: .now() + pauseDuration) {
                    startErasing()
                }
            }
        }
    }
    
    private func startErasing() {
        isWordComplete = false
        
        // Erasing animation (faster than typing)
        Timer.scheduledTimer(withTimeInterval: typingSpeed / 2, repeats: true) { timer in
            if !displayedText.isEmpty {
                displayedText.removeLast()
            } else {
                timer.invalidate()
                charIndex = 0
                currentWordIndex = (currentWordIndex + 1) % words.count
                
                // Small pause before typing next word
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    startTyping()
                }
            }
        }
    }
}

#Preview {
    TypewriterText(words: ["Souvenirs", "Moments", "Partages", "Émotions"])
}
