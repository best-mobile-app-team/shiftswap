
import SwiftUI

// MARK: - Color Palette

enum AppTheme {

    static let burgundy = Color(
        red: 89/255, green: 29/255, blue: 53/255
    )

    static let cream = Color(
        red: 242/255, green: 229/255, blue: 204/255
    )

    static let background = Color(
        red: 250/255, green: 247/255, blue: 242/255
    )

    static let wine = Color(
        red: 128/255, green: 59/255, blue: 80/255
    )

    static let dustyRose = Color(
        red: 234/255, green: 214/255, blue: 218/255
    )

    static let sand = Color(
        red: 216/255, green: 196/255, blue: 163/255
    )

    static let secondary = Color(
        red: 118/255, green: 99/255, blue: 106/255
    )

    static let card = Color.white
    static let text = burgundy
    static let cornerRadius: CGFloat = 20

    // Compatibility with previous theme
    static let forest = burgundy
    static let mutedGreen = wine
    static let softGreen = dustyRose
    static let pink = cream
    static let softPink = dustyRose
}

// MARK: - App Logo

struct SwapLogo: View {
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "arrow.left.arrow.right")
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(AppTheme.cream)

            (
                Text("shift")
                    .foregroundColor(.white)
                +
                Text("swap.")
                    .foregroundColor(AppTheme.cream)
            )
            .font(.system(
                size: 32,
                weight: .heavy,
                design: .rounded
            ))
        }
        .accessibilityLabel("ShiftSwap")
    }
}

// MARK: - Cream Button

struct SwapPrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(AppTheme.burgundy)
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(
                AppTheme.cream,
                in: RoundedRectangle(cornerRadius: 16)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(
                .easeInOut(duration: 0.15),
                value: configuration.isPressed
            )
    }
}

// MARK: - Burgundy Button

struct SwapSecondaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(16)
            .background(
                AppTheme.burgundy,
                in: RoundedRectangle(cornerRadius: 16)
            )
            .opacity(configuration.isPressed ? 0.8 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(
                .easeInOut(duration: 0.15),
                value: configuration.isPressed
            )
    }
}

// MARK: - Reusable Card

extension View {
    func swapCard() -> some View {
        self
            .padding(16)
            .background(
                AppTheme.card,
                in: RoundedRectangle(
                    cornerRadius: AppTheme.cornerRadius
                )
            )
            .shadow(
                color: AppTheme.burgundy.opacity(0.06),
                radius: 8,
                x: 0,
                y: 4
            )
    }
}
