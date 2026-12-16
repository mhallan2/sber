import SwiftUI
import PhotosUI

struct ProfileView: View {
    let store: ProfileStore
    private let revision: Int
    let onLogout: () -> Void
    let onReset: () -> Void

    @State private var profile: ProfileData
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var showingLogout = false
    @State private var photoError = false
    @State private var showingReset = false

    init(store: ProfileStore, onLogout: @escaping () -> Void, onReset: @escaping () -> Void) {
        self.store = store
        revision = store.revision
        self.onLogout = onLogout
        self.onReset = onReset
        _profile = State(initialValue: store.load())
    }

    var body: some View {
        Form {
            Section {
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    Group {
                        if let data = profile.photo, let image = UIImage(data: data) {
                            Image(uiImage: image).resizable().scaledToFill()
                        } else {
                            Text(profile.avatarEmoji ?? "🐼").font(.system(size: 72))
                        }
                    }
                    .frame(width: 120, height: 120)
                    .background(.blue.opacity(0.10), in: Circle())
                    .clipShape(Circle())
                    .overlay(alignment: .bottomTrailing) {
                        Image(systemName: "camera.fill").foregroundStyle(.white)
                            .padding(9).background(.blue, in: Circle())
                    }
                    .frame(maxWidth: .infinity)
                }
                .accessibilityLabel("Выбрать фото")
                if profile.photo != nil {
                    Button("Убрать фото", role: .destructive) {
                        selectedPhoto = nil
                        photoError = false
                        profile.photo = nil
                    }
                }
                if photoError { Text("Не удалось загрузить фото").foregroundStyle(.red) }
            }
            Section("Личные данные") {
                nameField("Имя", $profile.firstName)
                nameField("Фамилия", $profile.lastName)
            }
            Section("Телефон") {
                PhoneField(phone: $profile.phone)
            }
            Section("Рабочий телефон") {
                PhoneField(phone: Binding(
                    get: { profile.workPhone ?? "" },
                    set: { profile.workPhone = $0.isEmpty ? nil : $0 }
                ), isWork: true)
            }
            Section("Заметки") {
                TextEditor(text: $profile.notes).frame(minHeight: 180)
            }
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Профиль")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button("Назад", systemImage: "chevron.left") { dismiss() }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Выйти из аккаунта", systemImage: "rectangle.portrait.and.arrow.right") {
                        showingLogout = true
                    }
                    Button("Сбросить регистрацию", systemImage: "trash", role: .destructive) {
                        showingReset = true
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .accessibilityLabel("Действия с аккаунтом")
                }
            }
        }
        .alert("Выйти из аккаунта?", isPresented: $showingLogout) {
            Button("Отмена", role: .cancel) {}
            Button("Выйти", action: onLogout)
        } message: {
            Text("Ваш профиль сохранится на устройстве. Для входа понадобятся логин и пароль.")
        }
        .alert("Сбросить регистрацию?", isPresented: $showingReset) {
            Button("Отмена", role: .cancel) {}
            Button("Удалить все данные", role: .destructive, action: onReset)
        } message: {
            Text("Логин, пароль, профиль, фото, заметки, лайки и настройки будут удалены без возможности восстановления.")
        }
        .onChange(of: profile) { _, value in
            // Старая форма не должна восстановить данные после сброса регистрации.
            if revision == store.revision { store.save(value) }
        }
        .task(id: selectedPhoto) {
            guard let selectedPhoto else { return }
            photoError = false
            guard let data = try? await selectedPhoto.loadTransferable(type: Data.self),
                  let image = UIImage(data: data),
                  let thumbnail = await image.byPreparingThumbnail(ofSize: CGSize(width: 600, height: 600)),
                  let jpeg = thumbnail.jpegData(compressionQuality: 0.8) else {
                if !Task.isCancelled { photoError = true }
                return
            }
            if !Task.isCancelled, revision == store.revision { profile.photo = jpeg }
        }
    }

    private func nameField(_ title: LocalizedStringKey, _ value: Binding<String>) -> some View {
        TextField(title, text: value)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .onChange(of: value.wrappedValue) { _, text in value.wrappedValue = ProfileValidation.name(text) }
    }

    @Environment(\.dismiss) private var dismiss
}
