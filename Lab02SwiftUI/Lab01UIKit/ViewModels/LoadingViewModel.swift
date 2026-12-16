import Foundation

/// Состояние экрана загрузки одним `enum` вместо набора флагов
/// (`isLogoutAlertPresented`, `pendingLoadedData`, `loadingTask` и т. п.).
final class LoadingViewModel {

    enum State {
        case loading
        case failed(LoadingErrorInfo)
        case loaded(FeedContent)
    }

    var onStateChange: ((State) -> Void)?

    private(set) var state: State = .loading {
        didSet { onStateChange?(state) }
    }

    private let repository: FeedRepository
    private var loadingTask: Task<Void, Never>?

    init(repository: FeedRepository) {
        self.repository = repository
    }

    func load() {
        loadingTask?.cancel()
        state = .loading

        // Задача НЕ захватывает self до await: нет временного цикла self → task → self,
        // а при уничтожении модели результат просто игнорируется.
        loadingTask = Task { [weak self, repository] in
            let result: Result<FeedContent, Error>
            do {
                result = .success(try await repository.loadFeed())
            } catch {
                result = .failure(error)
            }

            guard !Task.isCancelled, let self else { return }
            self.loadingTask = nil

            switch result {
            case .success(let content):
                self.state = .loaded(content)
            case .failure(let error):
                self.state = .failed(LoadingErrorMapper.map(error))
            }
        }
    }

    func cancel() {
        loadingTask?.cancel()
        loadingTask = nil
    }
}

nonisolated struct LoadingErrorInfo: Sendable {
    let message: String
    let iconName: String
}

/// Превращает ошибку в текст и SF Symbol. Раньше это жило прямо в контроллере.
nonisolated enum LoadingErrorMapper {

    static func map(_ error: Error) -> LoadingErrorInfo {
        LoadingErrorInfo(
            message: L10n.Loading.failed(reason: reason(for: error)),
            iconName: iconName(for: error)
        )
    }

    static func reason(for error: Error) -> String {
        guard let urlError = error as? URLError else {
            return error.localizedDescription
        }

        switch urlError.code {
        case .notConnectedToInternet: return L10n.Loading.offline
        case .timedOut: return L10n.Loading.timedOut
        case .cannotFindHost: return L10n.Loading.hostNotFound
        case .cannotConnectToHost: return L10n.Loading.cannotConnect
        default: return urlError.localizedDescription
        }
    }

    static func iconName(for error: Error) -> String {
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet: return "wifi.slash"
            case .timedOut: return "clock.badge.exclamationmark"
            case .cannotFindHost, .cannotConnectToHost: return "network.slash"
            default: return "exclamationmark.triangle"
            }
        }

        if error is DecodingError {
            return "doc.text.magnifyingglass"
        }

        return "exclamationmark.triangle"
    }
}
