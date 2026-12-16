import Foundation

nonisolated protocol FeedRepository: Sendable {
    func loadFeed() async throws -> FeedContent
}

/// Два параллельных запроса. Если один упал, второй автоматически отменяется.
nonisolated struct DefaultFeedRepository: FeedRepository {

    private let client: HTTPClient

    init(client: HTTPClient = URLSessionHTTPClient()) {
        self.client = client
    }

    func loadFeed() async throws -> FeedContent {
        async let users: [User] = client.get(.users)
        async let posts: [Post] = client.get(.posts)

        return try await FeedContent(users: users, posts: posts)
    }
}

/// Абстракция над сетью: в тестах подменяется заглушкой.
/// Тип `nonisolated`, поэтому сеть и декодирование JSON не выполняются на main actor.
nonisolated protocol HTTPClient: Sendable {
    func get<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T
}

nonisolated struct URLSessionHTTPClient: HTTPClient {

    private let session: URLSession
    private let timeout: TimeInterval

    init(session: URLSession = .shared, timeout: TimeInterval = 15) {
        self.session = session
        self.timeout = timeout
    }

    func get<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T {
        var request = URLRequest(url: endpoint.url)
        request.timeoutInterval = timeout

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw NetworkError.httpError(httpResponse.statusCode)
        }

        return try JSONDecoder().decode(T.self, from: data)
    }
}

nonisolated enum NetworkError: LocalizedError {
    case invalidResponse
    case httpError(Int)

    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return L10n.Network.invalidResponse
        case .httpError(let statusCode):
            return L10n.Network.httpError(statusCode)
        }
    }
}

/// Описание адреса API. Все URL живут здесь, а не размазаны по сервисам.
nonisolated struct Endpoint: Sendable {
    let path: String

    private static let baseURL: URL = {
        guard let url = URL(string: "https://jsonplaceholder.typicode.com") else {
            preconditionFailure("Invalid base URL")
        }
        return url
    }()

    var url: URL { Self.baseURL.appendingPathComponent(path) }

    static let users = Endpoint(path: "users")
    static let posts = Endpoint(path: "posts")
}
