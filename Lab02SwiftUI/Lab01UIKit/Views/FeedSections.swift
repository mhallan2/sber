import UIKit

/// Секции различаются направлением прокрутки, а карточки получают готовые данные.
final class FeedSections {
    private nonisolated enum Section: Int, CaseIterable, Sendable {
        case horizontal
        case vertical

        var title: String {
            switch self {
            case .horizontal: L10n.Feed.usersSection
            case .vertical: L10n.Feed.postsSection
            }
        }

        var emptyMessage: String {
            switch self {
            case .horizontal: L10n.Feed.noUsers
            case .vertical: L10n.Feed.noPosts
            }
        }

        var emptyIcon: String {
            switch self {
            case .horizontal: "person.crop.circle.badge.xmark"
            case .vertical: "doc.text.magnifyingglass"
            }
        }
    }

    private nonisolated enum Item: Hashable, Sendable {
        case horizontal(Int)
        case vertical(Int)
        case empty(Section)
    }

    private typealias DataSource = UICollectionViewDiffableDataSource<Section, Item>
    private typealias Snapshot = NSDiffableDataSourceSnapshot<Section, Item>

    let view = UICollectionView(frame: .zero, collectionViewLayout: FeedSections.makeLayout())
    private let model: FeedViewModel
    private var dataSource: DataSource!

    init(model: FeedViewModel) {
        self.model = model
        view.backgroundColor = .clear
        view.alwaysBounceVertical = true
        view.keyboardDismissMode = .onDrag

        let horizontalCard = UICollectionView.CellRegistration<HorizontalCardCell, Int> { cell, _, id in
            guard let user = model.user(id: id) else { return }
            cell.configure(title: user.name, subtitle: "@\(user.username)")
        }

        let verticalCard = UICollectionView.CellRegistration<VerticalCardCell, Int> { cell, _, id in
            guard let post = model.post(id: id) else { return }
            cell.configure(
                title: post.title,
                body: post.body,
                caption: model.authorName(for: post),
                detail: L10n.Feed.postNumber(id),
                isLiked: model.isLiked(id),
                onLike: { model.toggleLike(id) }
            )
        }

        let emptyCard = UICollectionView.CellRegistration<UICollectionViewListCell, Section> { cell, _, section in
            var content = UIListContentConfiguration.cell()
            content.image = UIImage(systemName: section.emptyIcon)
            content.imageProperties.tintColor = .secondaryLabel
            content.text = section.emptyMessage
            content.textProperties.color = .secondaryLabel
            cell.contentConfiguration = content
        }

        dataSource = DataSource(collectionView: view) { collection, indexPath, item in
            switch item {
            case .horizontal(let id):
                collection.dequeueConfiguredReusableCell(using: horizontalCard, for: indexPath, item: id)
            case .vertical(let id):
                collection.dequeueConfiguredReusableCell(using: verticalCard, for: indexPath, item: id)
            case .empty(let section):
                collection.dequeueConfiguredReusableCell(using: emptyCard, for: indexPath, item: section)
            }
        }

        let header = UICollectionView.SupplementaryRegistration<SectionHeaderView>(
            elementKind: UICollectionView.elementKindSectionHeader
        ) { [weak self] view, _, indexPath in
            guard let section = self?.dataSource.sectionIdentifier(for: indexPath.section) else { return }
            view.configure(title: section.title)
        }

        dataSource.supplementaryViewProvider = { collection, _, indexPath in
            collection.dequeueConfiguredReusableSupplementary(using: header, for: indexPath)
        }
    }

    func render(animated: Bool) {
        var snapshot = Snapshot()
        snapshot.appendSections(Section.allCases)

        let horizontalItems = model.visibleUsers.map { Item.horizontal($0.id) }
        let verticalItems = model.visiblePosts.map { Item.vertical($0.id) }
        snapshot.appendItems(horizontalItems.isEmpty ? [.empty(.horizontal)] : horizontalItems, toSection: .horizontal)
        snapshot.appendItems(verticalItems.isEmpty ? [.empty(.vertical)] : verticalItems, toSection: .vertical)

        dataSource.apply(snapshot, animatingDifferences: animated)
    }

    func refreshVerticalCard(id: Int) {
        var snapshot = dataSource.snapshot()
        let item = Item.vertical(id)
        guard snapshot.indexOfItem(item) != nil else { return }
        snapshot.reconfigureItems([item])
        dataSource.apply(snapshot, animatingDifferences: false)
    }

    // MARK: - Layout

    private static func makeLayout() -> UICollectionViewLayout {
        UICollectionViewCompositionalLayout { sectionIndex, _ in
            switch Section(rawValue: sectionIndex) {
            case .horizontal: makeHorizontalSection()
            case .vertical: makeVerticalSection()
            case nil: nil
            }
        }
    }

    private static func makeHorizontalSection() -> NSCollectionLayoutSection {
        let size = NSCollectionLayoutSize(widthDimension: .absolute(220), heightDimension: .absolute(110))
        let item = NSCollectionLayoutItem(layoutSize: size)
        let group = NSCollectionLayoutGroup.horizontal(layoutSize: size, subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        section.orthogonalScrollingBehavior = .continuous
        configure(section)
        return section
    }

    private static func makeVerticalSection() -> NSCollectionLayoutSection {
        let size = NSCollectionLayoutSize(widthDimension: .fractionalWidth(1), heightDimension: .estimated(180))
        let item = NSCollectionLayoutItem(layoutSize: size)
        let group = NSCollectionLayoutGroup.vertical(layoutSize: size, subitems: [item])
        let section = NSCollectionLayoutSection(group: group)
        configure(section)
        return section
    }

    private static func configure(_ section: NSCollectionLayoutSection) {
        section.interGroupSpacing = Theme.itemSpacing
        section.contentInsets = NSDirectionalEdgeInsets(
            top: 0,
            leading: 0,
            bottom: Theme.itemSpacing,
            trailing: Theme.inset
        )
        section.boundarySupplementaryItems = [
            NSCollectionLayoutBoundarySupplementaryItem(
                layoutSize: NSCollectionLayoutSize(
                    widthDimension: .fractionalWidth(1), heightDimension: .estimated(40)
                ),
                elementKind: UICollectionView.elementKindSectionHeader,
                alignment: .top
            )
        ]
    }
}
