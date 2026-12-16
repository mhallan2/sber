import UIKit

final class HorizontalCardCell: UICollectionViewCell {

    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    private func setupUI() {
        contentView.backgroundColor = .systemOrange.withAlphaComponent(0.18)
        contentView.layer.cornerRadius = Theme.cardCornerRadius

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 2

        subtitleLabel.font = .preferredFont(forTextStyle: .subheadline)
        subtitleLabel.adjustsFontForContentSizeCategory = true
        subtitleLabel.textColor = .secondaryLabel

        let stack = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        stack.axis = .vertical
        stack.spacing = Theme.spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Theme.itemSpacing),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Theme.itemSpacing),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Theme.inset),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -Theme.inset)
        ])
    }

    func configure(title: String, subtitle: String) {
        titleLabel.text = title
        subtitleLabel.text = subtitle
    }
}

final class VerticalCardCell: UICollectionViewCell {

    private var onLike: (() -> Void)?

    private let captionLabel = UILabel()
    private let captionIcon = UIImageView()
    private let titleLabel = UILabel()
    private let bodyLabel = UILabel()
    private let detailLabel = UILabel()
    private let likeButton = LikeButton(type: .system)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func prepareForReuse() {
        super.prepareForReuse()
        onLike = nil
    }

    // MARK: - UI

    private func setupUI() {
        contentView.backgroundColor = .systemGreen.withAlphaComponent(0.18)
        contentView.layer.cornerRadius = Theme.cardCornerRadius

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0

        bodyLabel.font = .preferredFont(forTextStyle: .body)
        bodyLabel.adjustsFontForContentSizeCategory = true
        bodyLabel.textColor = .secondaryLabel
        bodyLabel.numberOfLines = 0

        captionLabel.font = .systemFont(ofSize: 13, weight: .medium)
        captionLabel.textColor = .secondaryLabel
        captionLabel.numberOfLines = 1

        captionIcon.image = UIImage(systemName: "person.circle")
        captionIcon.tintColor = .secondaryLabel
        captionIcon.contentMode = .scaleAspectFit

        detailLabel.font = .systemFont(ofSize: 12)
        detailLabel.textColor = .secondaryLabel

        likeButton.tintColor = .systemGray
        likeButton.contentHorizontalAlignment = .leading
        likeButton.addAction(UIAction { [weak self] _ in self?.onLike?() }, for: .touchUpInside)

        let authorStack = UIStackView(arrangedSubviews: [captionIcon, captionLabel])
        authorStack.axis = .horizontal
        authorStack.spacing = 6
        authorStack.alignment = .center

        NSLayoutConstraint.activate([
            captionIcon.widthAnchor.constraint(equalToConstant: 18),
            captionIcon.heightAnchor.constraint(equalToConstant: 18)
        ])

        let headerStack = UIStackView(arrangedSubviews: [authorStack, UIView(), detailLabel])
        headerStack.axis = .horizontal
        headerStack.alignment = .center
        headerStack.spacing = Theme.spacing

        // Контейнер вмещает всю область нажатия.
        let likeContainer = UIView()
        likeContainer.translatesAutoresizingMaskIntoConstraints = false

        likeButton.translatesAutoresizingMaskIntoConstraints = false
        likeContainer.addSubview(likeButton)

        NSLayoutConstraint.activate([
            likeContainer.widthAnchor.constraint(equalToConstant: 44),
            likeContainer.heightAnchor.constraint(equalToConstant: 24),

            likeButton.widthAnchor.constraint(equalToConstant: 24),
            likeButton.heightAnchor.constraint(equalToConstant: 24),
            likeButton.centerXAnchor.constraint(
                equalTo: likeContainer.centerXAnchor
            ),
            likeButton.centerYAnchor.constraint(
                equalTo: likeContainer.centerYAnchor
            )
        ])

        // Пустая view занимает оставшуюся ширину строки.
        let likeRow = UIStackView(
            arrangedSubviews: [likeContainer, UIView()]
        )
        likeRow.axis = .horizontal

        let stack = UIStackView(
            arrangedSubviews: [
                headerStack,
                titleLabel,
                bodyLabel,
                likeRow
            ]
        )
        stack.axis = .vertical
        stack.spacing = Theme.spacing
        stack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor,
                                       constant: Theme.inset),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor,
                                          constant: -Theme.inset),
            stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor,
                                           constant: Theme.inset),
            stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor,                                    constant: -Theme.inset)
        ])
    }

    // MARK: - Configuration

    func configure(
        title: String,
        body: String,
        caption: String,
        detail: String,
        isLiked: Bool,
        onLike: @escaping () -> Void
    ) {
        self.onLike = onLike

        titleLabel.text = title
        bodyLabel.text = body
        captionLabel.text = caption
        detailLabel.text = detail

        likeButton.setImage(UIImage(systemName: isLiked ? "heart.fill" : "heart"), for: .normal)
        likeButton.tintColor = isLiked ? .systemRed : .systemGray
    }

    private final class LikeButton: UIButton {
        override func point(
            inside point: CGPoint,
            with event: UIEvent?
        ) -> Bool {
            let hitArea = bounds.insetBy(dx: -10, dy: -10)
            return hitArea.contains(point)
        }
    }
}

final class SectionHeaderView: UICollectionReusableView {

    private let titleLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)

        titleLabel.font = .preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        addSubview(titleLabel)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: topAnchor, constant: Theme.itemSpacing),
            titleLabel.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -Theme.spacing),
            titleLabel.leadingAnchor.constraint(equalTo: leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: trailingAnchor)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func configure(title: String) {
        titleLabel.text = title
    }
}
