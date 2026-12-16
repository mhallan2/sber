import Foundation

/// Результат двух запросов: пользователи (оранжевая секция) и посты (зелёная).
nonisolated struct FeedContent: Sendable {
    let users: [User]
    let posts: [Post]
}

// https://jsonplaceholder.typicode.com/users
nonisolated struct User: Decodable, Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let username: String
    let email: String
}

// https://jsonplaceholder.typicode.com/posts
nonisolated struct Post: Decodable, Identifiable, Hashable, Sendable {
    let userId: Int
    let id: Int
    let title: String
    let body: String
}
