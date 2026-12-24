//
//  FnKeyCapView.swift
//  whisperFree
//

import SwiftUI

/// A small keyboard-key illustration of the fn (🌐) key that turns blue
/// while the key is held down.
struct FnKeyCapView: View {
    var isPressed: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("fn")
                .font(.system(size: 13, weight: .medium))
            Spacer(minLength: 0)
            Image(systemName: "globe")
                .font(.system(size: 13))
        }
        .padding(8)
        .frame(width: 56, height: 56, alignment: .leading)
        .foregroundStyle(isPressed ? Color.white : Color.primary)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(isPressed ? Color.blue : Color.gray.opacity(0.25))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Color.gray.opacity(isPressed ? 0 : 0.4), lineWidth: 1)
        )
        .scaleEffect(isPressed ? 0.94 : 1)
        .animation(.easeOut(duration: 0.12), value: isPressed)
        .accessibilityElement()
        .accessibilityLabel("fn key")
        .accessibilityValue(isPressed ? "Pressed" : "Not pressed")
    }
}

#Preview {
    HStack(spacing: 20) {
        FnKeyCapView(isPressed: false)
        FnKeyCapView(isPressed: true)
    }
    .padding()
}
