import UIKit

/// Верхняя панель по макету: [профиль] [поиск] [сортировка].
final class FeedTopBarView: UIView {

    let searchTextField = UITextField()

    var onProfileTap: (() -> Void)?
    var onSortTap: (() -> Void)?
    var onSearchChange: ((String) -> Void)?

    private let sortButton = UIButton(type: .system)
    private let profileButton = UIButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
        profileButton.setImage(UIImage(systemName: "person.crop.circle"), for: .normal)
        profileButton.accessibilityLabel = "Профиль"
        profileButton.addAction(UIAction { [weak self] _ in self?.onProfileTap?() }, for: .touchUpInside)
        setupSearchField()
        setupSortButton()
        setupLayout()
        setSortAscending(true)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setSortAscending(_ isAscending: Bool) {
        sortButton.tintColor = isAscending ? .systemGreen : .systemRed
    }

    // MARK: - Setup

    private func setupSortButton() {
        sortButton.setImage(UIImage(systemName: "arrow.up.arrow.down"), for: .normal)
        sortButton.addAction(UIAction { [weak self] _ in self?.onSortTap?() }, for: .touchUpInside)
    }

    private func setupSearchField() {
        searchTextField.placeholder = L10n.Feed.searchPlaceholder
        searchTextField.borderStyle = .roundedRect
        searchTextField.autocapitalizationType = .none
        searchTextField.autocorrectionType = .no
        searchTextField.clearButtonMode = .whileEditing
        searchTextField.returnKeyType = .search

        let icon = UIImageView(image: UIImage(systemName: "magnifyingglass"))
        icon.tintColor = .systemBlue
        icon.contentMode = .center
        icon.frame = CGRect(x: 0, y: 0, width: 36, height: 36)
        searchTextField.leftView = icon
        searchTextField.leftViewMode = .always

        searchTextField.addAction(
            UIAction { [weak self] _ in
                guard let self else { return }
                self.onSearchChange?(self.searchTextField.text ?? "")
            },
            for: .editingChanged
        )
    }

    private func setupLayout() {
        let stack = UIStackView(arrangedSubviews: [profileButton, searchTextField, sortButton])
        stack.axis = .horizontal
        stack.spacing = Theme.itemSpacing
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor),

            searchTextField.heightAnchor.constraint(equalToConstant: 40),
            profileButton.widthAnchor.constraint(equalToConstant: Theme.minTapSize),
            profileButton.heightAnchor.constraint(equalToConstant: Theme.minTapSize),
            sortButton.widthAnchor.constraint(equalToConstant: Theme.minTapSize),
            sortButton.heightAnchor.constraint(equalToConstant: Theme.minTapSize)
        ])
    }
}
