import SwiftUI

struct TireCountStepper: View {
    @Binding var count: Int
    var min: Int = 0
    var max: Int? = nil
    var step: Int = 1
    var title: String? = nil

    private var canDecrement: Bool { count - step >= min }
    private var canIncrement: Bool { max.map { count + step <= $0 } ?? true }

    var body: some View {
        HStack(spacing: 12) {
            if let title { Text(title) }
            Spacer()
            HStack(spacing: 8) {
                Button(action: { if canDecrement { count -= step } }) {
                    Image(systemName: "minus.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .foregroundStyle(canDecrement ? .primary : .secondary)
                .disabled(!canDecrement)

                Text("\(count)")
                    .monospacedDigit()
                    .frame(minWidth: 36)

                Button(action: { if canIncrement { count += step } }) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                }
                .buttonStyle(.plain)
                .foregroundStyle(canIncrement ? .primary : .secondary)
                .disabled(!canIncrement)
            }
            .padding(6)
            .background(.thinMaterial, in: .capsule)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title ?? "Tire count")
        .accessibilityValue("\(count)")
    }
}

#Preview("TireCountStepper") {
    StatefulPreviewWrapper(2) { binding in
        VStack(alignment: .leading, spacing: 20) {
            TireCountStepper(count: binding, min: 0, max: 8, step: 1, title: "Tires")
            TireCountStepper(count: binding, min: 0, step: 2, title: "Pairs")
        }
        .padding()
    }
}

// Helper for previews to create a Binding from a value
struct StatefulPreviewWrapper<Value, Content: View>: View {
    @State private var value: Value
    private let content: (Binding<Value>) -> Content

    init(_ initialValue: Value, @ViewBuilder content: @escaping (Binding<Value>) -> Content) {
        _value = State(initialValue: initialValue)
        self.content = content
    }

    var body: some View {
        content($value)
    }
}
