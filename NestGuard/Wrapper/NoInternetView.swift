import SwiftUI

/// Экран «Нет интернета» по предоставленному макету.
struct NoInternetView: View {
    var body: some View {
        GeometryReader { geo in
            ZStack {
                Image("bgLoading")
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .overlay(Color.black.opacity(0.08))
                    .ignoresSafeArea()

                VStack(spacing: 14) {
                    Text("Error")
                        .font(.custom("Inter", size: 30).weight(.bold))
                        .foregroundStyle(.black)
                    Text("Please, check your internet\nconnection and restart")
                        .font(.custom("Inter", size: 20).weight(.regular))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.black)
                }
                .frame(width: min(328, geo.size.width - 32), height: 177)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            }
        }
        .ignoresSafeArea()
    }
}
