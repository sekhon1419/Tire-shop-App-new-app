//
//  MoneyInputTextField.swift
//  Tire shop App new app
//
//  Created by Parminder Singh Sekhon on 2026-02-18.
//

import SwiftUI
import UIKit

/// Money entry that behaves like a card terminal:
/// - cursor stays on the right
/// - typing digits shifts into cents (1234 -> 12.34)
/// - backspace removes last digit
/// - no manual decimal typing
struct MoneyInputTextField: UIViewRepresentable {
    @Binding var cents: Int

    var placeholder: String = ""
    var currencyCode: String = "CAD"
    var selectAllEveryFocus: Bool = false
    var clearOnFirstFocus: Bool = false

    /// Fires on every accepted digit/backspace edit (live updates).
    var onCentsChange: (Int) -> Void = { _ in }

    /// Fix B support: lets SwiftUI know when the field is actively being edited.
    var onEditingChanged: (Bool) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(
            cents: $cents,
            currencyCode: currencyCode,
            selectAllEveryFocus: selectAllEveryFocus,
            clearOnFirstFocus: clearOnFirstFocus,
            onCentsChange: onCentsChange,
            onEditingChanged: onEditingChanged
        )
    }

    func makeUIView(context: Context) -> UITextField {
        let tf = UITextField()
        tf.placeholder = placeholder
        tf.keyboardType = .numberPad
        tf.textAlignment = .right
        tf.delegate = context.coordinator

        tf.autocorrectionType = .no
        tf.spellCheckingType = .no
        tf.smartDashesType = .no
        tf.smartQuotesType = .no
        tf.smartInsertDeleteType = .no
        
        // Add a toolbar with Done button to dismiss keyboard
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let flexSpace = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let doneButton = UIBarButtonItem(barButtonSystemItem: .done, target: context.coordinator, action: #selector(Coordinator.dismissKeyboard))
        toolbar.items = [flexSpace, doneButton]
        tf.inputAccessoryView = toolbar

        tf.text = context.coordinator.format(cents: cents)
        return tf
    }

    func updateUIView(_ uiView: UITextField, context: Context) {
        // Don’t fight user while typing; only sync when not focused.
        if !uiView.isFirstResponder {
            uiView.text = context.coordinator.format(cents: cents)
        }
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        @Binding var cents: Int
        let onCentsChange: (Int) -> Void
        let onEditingChanged: (Bool) -> Void

        private let currencyCode: String
        private let selectAllEveryFocus: Bool
        private let clearOnFirstFocus: Bool

        // Prevent selection churn / re-entrant updates
        private var isSettingTextProgrammatically = false
        private var hasClearedOnce = false

        private lazy var formatter: NumberFormatter = {
            let f = NumberFormatter()
            f.numberStyle = .currency
            f.currencyCode = currencyCode
            f.minimumFractionDigits = 2
            f.maximumFractionDigits = 2
            return f
        }()

        init(
            cents: Binding<Int>,
            currencyCode: String,
            selectAllEveryFocus: Bool,
            clearOnFirstFocus: Bool,
            onCentsChange: @escaping (Int) -> Void,
            onEditingChanged: @escaping (Bool) -> Void
        ) {
            _cents = cents
            self.currencyCode = currencyCode
            self.selectAllEveryFocus = selectAllEveryFocus
            self.clearOnFirstFocus = clearOnFirstFocus
            self.onCentsChange = onCentsChange
            self.onEditingChanged = onEditingChanged
        }

        func format(cents: Int) -> String {
            let value = Double(max(0, cents)) / 100.0
            return formatter.string(from: NSNumber(value: value)) ?? String(format: "%.2f", value)
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            onEditingChanged(true)
            if clearOnFirstFocus && !hasClearedOnce {
                cents = 0
                onCentsChange(0)
                hasClearedOnce = true
            }
            if selectAllEveryFocus {
                DispatchQueue.main.async {
                    textField.selectAll(nil)
                }
                return
            }
            setTextAndKeepCaretAtEnd(textField, text: format(cents: cents))
        }
        
        @objc func dismissKeyboard(_ sender: UIBarButtonItem) {
            // This will be called from the toolbar's done button
            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        }

        func textFieldDidEndEditing(_ textField: UITextField) {
            onEditingChanged(false)
            // Ensure final formatted value is shown
            setTextAndKeepCaretAtEnd(textField, text: format(cents: cents))
        }

        func textField(
            _ textField: UITextField,
            shouldChangeCharactersIn range: NSRange,
            replacementString string: String
        ) -> Bool {

            if isSettingTextProgrammatically {
                return false
            }

            // backspace
            if string.isEmpty {
                cents = cents / 10
                onCentsChange(cents)
                setTextAndKeepCaretAtEnd(textField, text: format(cents: cents))
                return false
            }

            // digits only
            guard string.allSatisfy({ $0.isNumber }) else { return false }

            for ch in string {
                guard let d = ch.wholeNumberValue else { continue }
                if cents > 999_999_999 { continue } // guard against absurd growth
                cents = cents * 10 + d
            }

            onCentsChange(cents)
            setTextAndKeepCaretAtEnd(textField, text: format(cents: cents))
            return false
        }

        private func setTextAndKeepCaretAtEnd(_ textField: UITextField, text: String) {
            isSettingTextProgrammatically = true
            textField.text = text

            let end = textField.endOfDocument
            textField.selectedTextRange = textField.textRange(from: end, to: end)

            isSettingTextProgrammatically = false
        }
    }
}

