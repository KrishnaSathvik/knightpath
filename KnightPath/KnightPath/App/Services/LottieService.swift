import SwiftUI
import Lottie

struct LottieView: UIViewRepresentable {
    let animationName: String
    let loopMode: LottieLoopMode
    let contentMode: UIView.ContentMode
    
    init(
        animationName: String,
        loopMode: LottieLoopMode = .playOnce,
        contentMode: UIView.ContentMode = .scaleAspectFit
    ) {
        self.animationName = animationName
        self.loopMode = loopMode
        self.contentMode = contentMode
    }
    
    func makeUIView(context: Context) -> LottieAnimationView {
        let animationView = LottieAnimationView()
        animationView.contentMode = contentMode
        animationView.loopMode = loopMode
        animationView.backgroundBehavior = .pauseAndRestore
        
        if let animation = LottieAnimation.named(animationName)
            ?? LottieAnimation.named(animationName, subdirectory: "Lottie") {
            animationView.animation = animation
            animationView.play()
        }
        
        return animationView
    }
    
    func updateUIView(_ uiView: LottieAnimationView, context: Context) {}
}

struct ConfettiBurstView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        if reduceMotion {
            Image(systemName: "sparkles")
                .font(.system(size: 64))
                .foregroundColor(KPColor.Accent.gold)
                .transition(.scale)
        } else {
            LottieView(animationName: "confetti-burst")
                .frame(width: 300, height: 300)
                .allowsHitTesting(false)
        }
    }
}

struct StarPopView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        if reduceMotion {
            Image(systemName: "star.fill")
                .font(.system(size: 50))
                .foregroundColor(KPColor.Accent.gold)
        } else {
            LottieView(animationName: "star-pop")
                .frame(width: 100, height: 100)
                .allowsHitTesting(false)
        }
    }
}

struct LevelUpRingView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        if reduceMotion {
            Circle()
                .stroke(KPColor.Brand.primary, lineWidth: 4)
                .frame(width: 100, height: 100)
        } else {
            LottieView(animationName: "level-up-ring")
                .frame(width: 150, height: 150)
                .allowsHitTesting(false)
        }
    }
}

struct CoinRainView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        if reduceMotion {
            Image(systemName: "bitcoinsign.circle.fill")
                .font(.system(size: 48))
                .foregroundColor(KPColor.Accent.gold)
        } else {
            LottieView(animationName: "coin-rain")
                .frame(width: 200, height: 200)
                .allowsHitTesting(false)
        }
    }
}

struct FlameAnimationView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    var body: some View {
        if reduceMotion {
            Image(systemName: "flame.fill")
                .font(.system(size: 40))
                .foregroundColor(KPColor.streak)
        } else {
            LottieView(animationName: "flame", loopMode: .loop)
                .frame(width: 80, height: 80)
                .allowsHitTesting(false)
        }
    }
}
