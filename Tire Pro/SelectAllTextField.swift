import SwiftUI
import UIKit

/// UITextField wrapper for SwiftUI
/// - Cursor aligned right (default)
/// - No auto decimal formatting
/// - Can select all text every time it gains focus
/// - Or select only once (default behavior)
struct SelectAllTextField: UIViewRepresentable {

    @Binding var text: String

    var placeholder: String
    var keyboardType: UIKeyboardType = .decimalPad
    var textAlignment: NSTextAlignment = .right

    /// If true → selects all text every time field gains focus
    /// If false → selects only the first time
    var selectAllEveryFocus: Bool = false

    var onChange: (String) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            text: $text,
            onChange: onChange,
            selectAllEveryFocus: selectAllEveryFocus
        )
    }

    func makeUIView(context: Context) -> UITextField {
        let textField = UITextField()
        textField.placeholder = placeholder
        textField.keyboardType = keyboardType
        textField.textAlignment = textAlignment
        textField.delegate = context.coordinator

        // Disable smart formatting
        textField.autocorrectionType = .no
        textField.spellCheckingType = .no
        textField.smartDashesType = .no
        textField.smartQuotesType = .no
        textField.smartInsertDeleteType = .no
        
        // Add a toolbar with Done button for number pads
        if keyboardType == .numberPad || keyboardType == .decimalPad || keyboardType == .phonePad {
            let toolbar = UIToolbar()
            toolbar.sizeToFit()
            let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
            let doneButton = UIBarButtonItem(barButtonSystemItem: .done, target: context.coordinator, action: #selector(Coordinator.dismissKeyboard))
            toolbar.items = [flexSpace, doneButton]
            textField.inputAccessoryView = toolbar
        }

        textField.addTarget(
            context.coordinator,
            action: #selector(Coordinator.textDidChange(_:)),
            for: .editingChanged
        )

        return textField
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        // Don't override user typing while editing
        if !uiView.isFirstResponder, uiView.text != text {
            uiView.text = text
        }
    }

    // MARK: - Coordinator

    final class Coordinator: NSObject, UITextFieldDelegate {

        @Binding var text: String
        let onChange: (String) -> Void
        let selectAllEveryFocus: Bool

        private var didSelectOnce = false

        init(
            text: Binding<String>,
            onChange: @escaping (String) -> Void,
            selectAllEveryFocus: Bool
        ) {
            _text = text
            self.onChange = onChange
            self.selectAllEveryFocus = selectAllEveryFocus
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {

            if selectAllEveryFocus {
                DispatchQueue.main.async {
                    textField.selectAll(nil)
                }
                return
            }

            // Select only first time
            guard !didSelectOnce else {
                DispatchQueue.main.async {
                    // Place caret at end if not selecting
                    textField.selectedTextRange = textField.textRange(from: textField.endOfDocument, to: textField.endOfDocument)
                }
                return
            }
            didSelectOnce = true

            DispatchQueue.main.async {
                textField.selectAll(nil)
            }
        }

        @objc func textDidChange(_ sender: UITextField) {
            let newValue = sender.text ?? ""
            text = newValue
            onChange(newValue)
        }
        
        @objc func dismissKeyboard(_ sender: UIBarButtonItem) {
            // Dismiss keyboard when Done button is tapped
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }

        // Allow digits + single decimal separator
        // No auto-formatting, no forced decimals
        func textField(_ textField: UITextField,
                       shouldChangeCharactersIn range: NSRange,
                       replacementString string: String) -> Bool {

            if string.isEmpty { return true } // backspace

            let allowed = CharacterSet(charactersIn: "0123456789.,")
            if string.rangeOfCharacter(from: allowed.inverted) != nil {
                return false
            }

            let current = textField.text ?? ""
            guard let swiftRange = Range(range, in: current) else { return true }
            let next = current.replacingCharacters(in: swiftRange, with: string)

            let normalized = next.replacingOccurrences(of: ",", with: ".")
            if normalized.filter({ $0 == "." }).count > 1 {
                return false
            }

            return true
        }
    }
}
