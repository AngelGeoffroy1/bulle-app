import SwiftUI

struct TypewriterText: View {
    let words: [String]
    let typingSpeed: Double
    let pauseDuration: Double
    
    @State private var currentWordIndex = 0
    @State private var displayedText = ""
    @State private var charIndex = 0
    @State private var showCursor = true
    @State private var isWordComplete = false
    @State private var isActive = false
    
    // Timer references pour éviter les fuites
    @State private var typingTimer: Timer?
    @State private var cursorTimer: Timer?
    
    init(words: [String], typingSpeed: Double = 0.12, pauseDuration: Double = 2.0) {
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
            guard !isActive else { return }
            isActive = true
            startCursorBlink()
            startTyping()
        }
        .onDisappear {
            stopAllTimers()
            isActive = false
        }
    }
    
    private func stopAllTimers() {
        typingTimer?.invalidate()
        typingTimer = nil
        cursorTimer?.invalidate()
        cursorTimer = nil
    }
    
    private func startCursorBlink() {
        cursorTimer?.invalidate()
        cursorTimer = Timer.scheduledTimer(withTimeInterval: 0.6, repeats: true) { _ in
            showCursor.toggle()
        }
    }
    
    private func startTyping() {
        guard !words.isEmpty, isActive else { return }
        
        isWordComplete = false
        let currentWord = words[currentWordIndex]
        
        typingTimer?.invalidate()
        typingTimer = Timer.scheduledTimer(withTimeInterval: typingSpeed, repeats: true) { timer in
            guard isActive else {
                timer.invalidate()
                return
            }
            
            if charIndex < currentWord.count {
                let index = currentWord.index(currentWord.startIndex, offsetBy: charIndex)
                displayedText.append(currentWord[index])
                charIndex += 1
            } else {
                timer.invalidate()
                typingTimer = nil
                isWordComplete = true
                
                // Pause before erasing
                DispatchQueue.main.asyncAfter(deadline: .now() + pauseDuration) {
                    guard isActive else { return }
                    startErasing()
                }
            }
        }
    }
    
    private func startErasing() {
        guard isActive else { return }
        
        isWordComplete = false
        
        typingTimer?.invalidate()
        typingTimer = Timer.scheduledTimer(withTimeInterval: typingSpeed / 1.5, repeats: true) { timer in
            guard isActive else {
                timer.invalidate()
                return
            }
            
            if !displayedText.isEmpty {
                displayedText.removeLast()
            } else {
                timer.invalidate()
                typingTimer = nil
                charIndex = 0
                currentWordIndex = (currentWordIndex + 1) % words.count
                
                // Small pause before typing next word
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    guard isActive else { return }
                    startTyping()
                }
            }
        }
    }
}

#Preview {
    TypewriterText(words: ["Souvenirs", "Moments", "Partages", "Émotions"])
}
