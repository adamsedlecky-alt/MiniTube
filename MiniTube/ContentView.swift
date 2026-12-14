import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "message.fill")
                .font(.system(size: 55))
                .foregroundColor(.blue)

            Text("Ahoj!")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Vítej v MiniTube.")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
