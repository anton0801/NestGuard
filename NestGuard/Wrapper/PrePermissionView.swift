import SwiftUI

/// Inter зарегистрирован в основном target через UIAppFonts.
private enum Inter {
    static func regular(_ size: CGFloat) -> Font { .custom("Inter", size: size) }
    static func semibold(_ size: CGFloat) -> Font { .custom("Inter", size: size).weight(.semibold) }
}

/// Сплошной текст с настраиваемым цветом.
private struct PermissionText: View {
    let text: String
    let font: Font
    var uppercase: Bool = true
    var alignment: TextAlignment = .center
    var textColor: Color = .white

    private var frameAlignment: Alignment {
        switch alignment {
        case .leading:  return .leading
        case .trailing: return .trailing
        default:        return .center
        }
    }

    var body: some View {
        base
            .foregroundStyle(textColor)
            .frame(maxWidth: .infinity, alignment: frameAlignment)
    }

    private var base: some View {
        Text(text)
            .font(font)
            .textCase(uppercase ? .uppercase : nil)
            .multilineTextAlignment(alignment)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

}

/// Кастомный pre-permission экран (только для режима WebView, п.4.1).
/// Адаптируется под портрет и альбом.
struct PrePermissionView: View {
    let onAccept: () -> Void
    let onSkip: () -> Void

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            ZStack {
                background
                VStack(spacing: 32) {
                    Spacer()
                    VStack(spacing: 24) {
                        texts(.center)
                        buttons(landscape: landscape)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, landscape ? 24 : 44)
                }
                .padding(.horizontal, 16)
            }
        }
    }

    private var background: some View {
        GeometryReader { geo in
            Image("bg")
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
        }
        .ignoresSafeArea()
    }

    private func texts(_ alignment: TextAlignment) -> some View {
        VStack(alignment: alignment == .leading ? .leading : .center, spacing: 12) {
            VStack(alignment: alignment == .leading ? .leading : .center) {
                PermissionText(text: "Allow Notifications About Bonuses and Promos",
                               font: Inter.semibold(24),
                               uppercase: false,
                               alignment: alignment,
                               textColor: Color(hex: "FFFFFF")
                )
            }
            PermissionText(text: "Stay tuned with best offers from our casino",
                           font: Inter.regular(18),
                           uppercase: false,
                           alignment: alignment,
                           textColor: Color(hex: "BABABA"))
        }
    }

    private func buttons(landscape: Bool) -> some View {
        VStack(spacing: 14) {
            Button(action: onAccept) {
                Text("Yes, I want bonuses")
                    .font(Inter.semibold(17))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 17)
                    .background(Color(hex: "FECD1D"))
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }
            Button(action: onSkip) {
                Text("Skip")
                    .font(Inter.regular(16))
                    .foregroundStyle(Color(hex: "BABABA"))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .padding(.horizontal, 24)
            }
        }
        .padding(.horizontal, landscape ? 19 : 12)
    }
}
