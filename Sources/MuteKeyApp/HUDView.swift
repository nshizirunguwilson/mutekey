import SwiftUI

struct HUDView: View {
    let muted: Bool

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: muted ? "mic.slash.fill" : "mic.fill")
                .font(.system(size: 44, weight: .medium))
            Text(muted ? "Muted" : "Live")
                .font(.system(size: 15, weight: .semibold))
        }
        .foregroundStyle(.primary)
        .frame(width: 132, height: 132)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
    }
}
