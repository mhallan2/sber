import SwiftUI

/// В хранилище через binding попадает только подтверждённый номер.
struct PhoneField: View {
    @Binding var phone: String
    var isWork = false
    @State private var changing = false
    @State private var draft = ""
    @State private var editing = false

    private var valid: Bool { PhoneNumberValidation.isValid(draft) }
    private var invalid: Bool {
        guard !draft.isEmpty else { return false }
        let count = ProfileValidation.digits(draft)?.count ?? 0
        return !valid && (!editing || count >= ProfileValidation.phoneLength)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if changing {
                HStack(spacing: 10) {
                    Text("🇷🇺").font(.title3).accessibilityLabel("Россия")
                    MaskedPhoneInput(phone: $draft, editing: $editing, invalid: invalid)
                        .frame(height: 44)
                }
                .padding(.horizontal, 12)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
                .overlay {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(invalid ? Color.red : Color.secondary.opacity(0.45), lineWidth: 1)
                }
                
                if invalid {
                    Text("Проверьте номер и заполните все \(ProfileValidation.phoneLength) цифр")
                        .font(.caption).foregroundStyle(.red)
                }
                Text("Номер сохранится после нажатия «Установить номер».")
                    .font(.caption).foregroundStyle(.secondary)
                ViewThatFits(in: .horizontal) {
                    HStack {
                        confirmButton
                        Spacer()
                        cancelButton
                    }
                    VStack(alignment: .leading, spacing: 12) {
                        confirmButton
                        cancelButton
                    }
                }
            } else {
                if !phone.isEmpty {
                    Text(ProfileValidation.formattedPhone(phone))
                        .font(.body.monospacedDigit())
                        .textSelection(.enabled)
                        .accessibilityLabel(isWork ? "Рабочий номер" : "Номер телефона")
                }
                Button {
                    editing = false
                    draft = phone
                    changing = true
                } label: {
                    Label(phone.isEmpty
                          ? (isWork ? "Добавить рабочий номер" : "Добавить номер")
                          : "Изменить номер",
                          systemImage: phone.isEmpty ? "plus.circle" : "pencil")
                }
                .buttonStyle(.borderless)
            }
        }
    }

    private var confirmButton: some View {
        Button("Установить номер") {
            guard valid else { return }
            phone = ProfileValidation.formattedPhone(draft)
            draft = ""
            changing = false
        }
        .buttonStyle(.borderedProminent)
        .disabled(!valid)
    }

    private var cancelButton: some View {
        Button("Отмена") {
            draft = ""
            changing = false
        }
        .buttonStyle(.borderless)
    }
}
