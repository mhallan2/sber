import SwiftUI
import UIKit

/// Адаптер системного текстового поля. Маска остаётся видимой при редактировании.
struct MaskedPhoneInput: UIViewRepresentable {
    @Binding var phone: String
    @Binding var editing: Bool
    var invalid: Bool

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.delegate = context.coordinator
        let tap = UITapGestureRecognizer(target: context.coordinator,
                                         action: #selector(Coordinator.focusField))
        tap.cancelsTouchesInView = false
        field.addGestureRecognizer(tap)
        field.keyboardType = .numberPad
        field.textContentType = .telephoneNumber
        field.accessibilityLabel = "Российский номер телефона"
        field.font = .monospacedSystemFont(ofSize: 17, weight: .regular)
        field.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        let toolbar = UIToolbar()
        toolbar.items = [
            UIBarButtonItem(title: "Очистить", style: .plain, target: context.coordinator, action: #selector(Coordinator.clear)),
            UIBarButtonItem(systemItem: .flexibleSpace),
            UIBarButtonItem(title: "Готово", style: .prominent, target: context.coordinator, action: #selector(Coordinator.done))
        ]
        toolbar.sizeToFit()
        field.inputAccessoryView = toolbar
        context.coordinator.field = field
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {
        context.coordinator.parent = self
        context.coordinator.render()
    }

    final class Coordinator: NSObject, UITextFieldDelegate {
        var parent: MaskedPhoneInput
        weak var field: UITextField?
        private var movingCursor = false
        private let slots = ProfileValidation.slots
        private var digits: String { String((ProfileValidation.digits(parent.phone) ?? "").prefix(slots.count)) }

        init(_ parent: MaskedPhoneInput) { self.parent = parent }

        func render(cursor: Int? = nil) {
            guard let field else { return }
            let mask = ProfileValidation.mask
            let text = NSMutableAttributedString(string: ProfileValidation.masked(digits), attributes: [
                .font: UIFont.monospacedSystemFont(ofSize: 17, weight: .regular),
                .foregroundColor: UIColor.placeholderText
            ])
            let color: UIColor = parent.invalid ? .systemRed : .label
            let filled = digits.isEmpty ? mask.prefix(while: { $0 != " " }).count : nextSlot
            text.addAttribute(.foregroundColor, value: color, range: NSRange(location: 0, length: filled))
            if field.attributedText != text { field.attributedText = text }
            field.accessibilityValue = "+7 " + digits + ". Осталось цифр: " + String(slots.count - digits.count)
            moveCursor(to: cursor ?? nextSlot)
        }

        private var nextSlot: Int { slots.dropFirst(digits.count).first ?? ProfileValidation.mask.count }

        private func moveCursor(to offset: Int) {
            guard let field, !movingCursor,
                  let position = field.position(from: field.beginningOfDocument, offset: offset) else { return }
            movingCursor = true
            field.selectedTextRange = field.textRange(from: position, to: position)
            movingCursor = false
        }

        func textFieldDidChangeSelection(_ textField: UITextField) {
            guard !movingCursor, textField.isFirstResponder,
                  let selection = textField.selectedTextRange else { return }
            let start = textField.offset(from: textField.beginningOfDocument, to: selection.start)
            let end = textField.offset(from: textField.beginningOfDocument, to: selection.end)
            if start != nextSlot || end != nextSlot { moveCursor(to: nextSlot) }
        }

        func textFieldDidBeginEditing(_ textField: UITextField) {
            parent.editing = true
            render()
        }

        func textFieldDidEndEditing(_ textField: UITextField) { parent.editing = false }

        func textField(_ textField: UITextField, shouldChangeCharactersIn range: NSRange, replacementString string: String) -> Bool {
            var current = Array(digits)
            if string.isEmpty {
                if !current.isEmpty { current.removeLast() }
            } else {
                guard string.allSatisfy({ ($0.isASCII && $0.isNumber) || "+ ()-".contains($0) }) else { return false }
                let raw = string.filter { $0.isASCII && $0.isNumber }
                if raw.count >= slots.count {
                    let national: String
                    if string.hasPrefix("+7") {
                        national = String(raw.dropFirst(1))
                    } else {
                        guard let parsed = ProfileValidation.digits(string) else { return false }
                        national = parsed
                    }
                    current = Array(national.prefix(slots.count))
                } else {
                    current.append(contentsOf: raw.prefix(slots.count - current.count))
                }
            }
            parent.phone = String(current)
            render()
            return false
        }

        @objc func focusField() {
            guard let field else { return }
            if !field.isFirstResponder { field.becomeFirstResponder() }
            // Маска редактируется только с конца, независимо от места касания.
            DispatchQueue.main.async { [weak self] in
                guard let self, self.field?.isFirstResponder == true else { return }
                self.moveCursor(to: self.nextSlot)
            }
        }

        @objc func clear() { parent.phone = ""; render(cursor: slots[0]) }
        @objc func done() { field?.resignFirstResponder() }
    }
}
