import UIKit

/// Создаёт экраны и задаёт маршрут: авторизация → загрузка → лента.
final class AppCoordinator {

    private let window: UIWindow
    private let navigationController = UINavigationController()
    private let authService: AuthService
    private let sessionCleaner: SessionCleaner
    private let repository: FeedRepository
    private let likes: LikesStore
    private let sortOrder: SortOrderStore
    private let profileStore: ProfileStore

    init(window: UIWindow) {
        self.window = window

        let defaults = UserDefaultsStore()
        let keychain = KeychainStore()
        
        authService = AuthService(keyValueStore: defaults, secureStore: keychain)
        profileStore = ProfileStore()
        sessionCleaner = SessionCleaner(secureStore: keychain, keyValueStore: defaults, profile: profileStore)
        repository = DefaultFeedRepository()
        likes = LikesStore(store: defaults)
        sortOrder = SortOrderStore(store: defaults)

        authService.removeLegacyCredentials()
    }

    func start() {
        window.rootViewController = navigationController
        showAuth(animated: false)
        window.makeKeyAndVisible()
    }

    private func showAuth(animated: Bool) {
        let screen = AuthViewController(authService: authService)
        screen.onAuthenticated = { [weak self] registered in
            guard let self else { return }
            if registered { self.profileStore.clear() }
            _ = self.profileStore.load()
            self.showLoading()
        }
        show(screen, animated: animated)
    }

    private func showLoading() {
        let screen = LoadingViewController(
            viewModel: LoadingViewModel(repository: repository),
            logoutPresenter: LogoutPresenter(sessionCleaner: sessionCleaner)
        )
        screen.onLoaded = { [weak self] content in self?.showFeed(content) }
        screen.onLogout = { [weak self] in self?.showAuth(animated: true) }
        show(screen)
    }

    private func showProfile() {
        let screen = ProfileHostingController(
            store: profileStore,
            onLogout: { [weak self] in self?.showAuth(animated: true) },
            onReset: { [weak self] in self?.resetRegistration() }
        )
        navigationController.pushViewController(screen, animated: true)
    }

    private func resetRegistration() {
        do {
            try sessionCleaner.clearAllLocalData()
            showAuth(animated: true)
        } catch {
            navigationController.topViewController?.showAlert(title: L10n.Common.error, message: L10n.Logout.deleteFailed)
        }
    }

    private func showFeed(_ content: FeedContent) {
        let model = FeedViewModel(content: content, likes: likes, sortOrderStore: sortOrder)
        let screen = FeedViewController(viewModel: model)
        screen.onProfile = { [weak self] in self?.showProfile() }
        show(screen)
    }

    private func show(_ screen: UIViewController, animated: Bool = true) {
        navigationController.setViewControllers([screen], animated: animated)
    }
}
