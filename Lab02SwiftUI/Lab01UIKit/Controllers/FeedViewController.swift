import UIKit

final class FeedViewController: UIViewController {

    var onProfile: (() -> Void)?

    private let viewModel: FeedViewModel
    private let topBar = FeedTopBarView()
    private let sections: FeedSections

    init(viewModel: FeedViewModel) {
        self.viewModel = viewModel
        self.sections = FeedSections(model: viewModel)
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = L10n.Feed.title
        view.backgroundColor = .systemBackground
        setupLayout()
        bind()

        topBar.setSortAscending(viewModel.isAscending)
        sections.render(animated: false)
    }

    private func setupLayout() {
        let collectionView = sections.view
        let safeArea = view.safeAreaLayoutGuide
        topBar.searchTextField.delegate = self

        for subview in [topBar, collectionView] {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }

        NSLayoutConstraint.activate([
            topBar.topAnchor.constraint(equalTo: safeArea.topAnchor, constant: Theme.spacing),
            topBar.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor, constant: Theme.inset),
            topBar.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor, constant: -Theme.inset),
            collectionView.topAnchor.constraint(equalTo: topBar.bottomAnchor, constant: Theme.spacing),
            collectionView.leadingAnchor.constraint(
                equalTo: safeArea.leadingAnchor,
                constant: Theme.inset
            ),
            collectionView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor)
        ])
    }

    private func bind() {
        viewModel.onContentChange = { [weak self] animated in
            self?.sections.render(animated: animated)
        }
        viewModel.onLikeChange = { [weak self] id in
            self?.sections.refreshVerticalCard(id: id)
        }
        viewModel.onSortOrderChange = { [weak self] isAscending in
            self?.topBar.setSortAscending(isAscending)
        }
        topBar.onSearchChange = { [weak self] query in self?.viewModel.updateQuery(query) }
        topBar.onSortTap = { [weak self] in self?.viewModel.toggleSortOrder() }
        topBar.onProfileTap = { [weak self] in self?.onProfile?() }
    }

}

extension FeedViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}
