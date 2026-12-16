import UIKit

final class AuthViewController: UIViewController {

    var onAuthenticated: ((_ registered: Bool) -> Void)?

    private let authService: AuthServicing
    private let isLogin: Bool
    private let authView = AuthView()

    init(authService: AuthServicing) {
        self.authService = authService
        self.isLogin = authService.hasRegisteredUser
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    // MARK: - Lifecycle

    override func loadView() {
        view = authView
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        authView.setSubmitTitle(isLogin ? L10n.Auth.signIn : L10n.Auth.signUp)
        authView.usernameField.delegate = self
        authView.passwordField.delegate = self
        authView.submitButton.addAction(
            UIAction { [weak self] _ in self?.submitTapped() },
            for: .touchUpInside
        )
    }

    // MARK: - Actions

    private func submitTapped() {
        view.endEditing(true)

        let username = authView.usernameField.text ?? ""
        let password = authView.passwordField.text ?? ""

        do {
            if isLogin {
                try authService.login(username: username, password: password)
            } else {
                try authService.register(username: username, password: password)
            }

            authView.isBusy = true
            FlashOverlay.show(color: .systemGreen, in: view) { [weak self] in
                guard let self else { return }
                self.onAuthenticated?(!self.isLogin)
            }
        } catch AuthError.invalidCredentials {
            authView.isBusy = true
            FlashOverlay.show(color: .systemRed, in: view) { [weak self] in
                self?.authView.isBusy = false
                self?.showAlert(title: L10n.Auth.alertTitle, message: AuthError.invalidCredentials.localizedDescription)
            }
        } catch {
            let authError = error as? AuthError ?? .storageFailure
            showAlert(title: L10n.Auth.alertTitle, message: authError.localizedDescription)
        }
    }
}

// MARK: - UITextFieldDelegate

extension AuthViewController: UITextFieldDelegate {

    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField === authView.usernameField {
            authView.passwordField.becomeFirstResponder()
        } else {
            submitTapped()
        }
        return true
    }
}
