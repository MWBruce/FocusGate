import SwiftUI

struct FocusGatePrimaryButtonStyle: ButtonStyle {
    @Environment(\.colorScheme) private var colorScheme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(colorScheme == .dark ? Color.black : Color.white)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(colorScheme == .dark ? Color.white : Color.black, in: Capsule())
            .opacity(configuration.isPressed ? 0.78 : 1)
    }
}
