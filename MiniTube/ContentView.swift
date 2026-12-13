import SwiftUI

struct ContentView: View {
    var body: some View {
        ZStack {
            Color(red: 0.035, green: 0.055, blue: 0.10)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                Image(systemName: "play.rectangle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.red)

                Text("MiniTube")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)

                Text("Sdílej videa jednoduše přes iMessage.")
                    .font(.body)
                    .foregroundStyle(.white.opacity(0.7))
                    .multilineTextAlignment(.center)

                Text("Otevři Zprávy a vyber MiniTube v nabídce aplikací.")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.5))
                    .multilineTextAlignment(.center)
                    .padding(.top, 12)
            }
            .padding(30)
        }
    }
}

#Preview {
    ContentView()
}
