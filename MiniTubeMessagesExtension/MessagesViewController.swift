import UIKit
import Messages

// MARK: - YouTube API Models

struct YouTubeSearchResponse: Decodable {
    let items: [YouTubeVideo]
}

struct YouTubeVideo: Decodable {
    let id: VideoID
    let snippet: VideoSnippet
}

struct VideoID: Decodable {
    let videoId: String
}

struct VideoSnippet: Decodable {
    let title: String
    let channelTitle: String
    let thumbnails: Thumbnails
}

struct Thumbnails: Decodable {
    let high: Thumbnail?
    let medium: Thumbnail?
    let `default`: Thumbnail?

    var bestAvailable: Thumbnail? {
        return high ?? medium ?? self.default
    }
}

struct Thumbnail: Decodable {
    let url: String
}

// MARK: - Video Cell

final class VideoCell: UITableViewCell {

    private let thumbnailView = UIImageView()
    private let titleLabel = UILabel()
    private let channelLabel = UILabel()

    private var currentImageURL: String?

    override init(
        style: UITableViewCell.CellStyle,
        reuseIdentifier: String?
    ) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setupCell()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupCell() {
        backgroundColor = UIColor(
            red: 0.07,
            green: 0.09,
            blue: 0.15,
            alpha: 1
        )

        selectionStyle = .default

        thumbnailView.contentMode = .scaleAspectFill
        thumbnailView.clipsToBounds = true
        thumbnailView.layer.cornerRadius = 9
        thumbnailView.backgroundColor = .darkGray
        thumbnailView.translatesAutoresizingMaskIntoConstraints = false

        titleLabel.font = .systemFont(
            ofSize: 14,
            weight: .semibold
        )
        titleLabel.textColor = .white
        titleLabel.numberOfLines = 2

        channelLabel.font = .systemFont(
            ofSize: 12
        )
        channelLabel.textColor = .lightGray
        channelLabel.numberOfLines = 1

        let textStack = UIStackView(
            arrangedSubviews: [
                titleLabel,
                channelLabel
            ]
        )

        textStack.axis = .vertical
        textStack.spacing = 5
        textStack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(thumbnailView)
        contentView.addSubview(textStack)

        NSLayoutConstraint.activate([
            thumbnailView.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor,
                constant: 12
            ),
            thumbnailView.centerYAnchor.constraint(
                equalTo: contentView.centerYAnchor
            ),
            thumbnailView.widthAnchor.constraint(
                equalToConstant: 112
            ),
            thumbnailView.heightAnchor.constraint(
                equalToConstant: 68
            ),

            textStack.leadingAnchor.constraint(
                equalTo: thumbnailView.trailingAnchor,
                constant: 12
            ),
            textStack.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor,
                constant: -12
            ),
            textStack.centerYAnchor.constraint(
                equalTo: contentView.centerYAnchor
            )
        ])
    }

    func configure(with video: YouTubeVideo) {
        titleLabel.text = video.snippet.title
        channelLabel.text = video.snippet.channelTitle

        thumbnailView.image = UIImage(
            systemName: "play.rectangle.fill"
        )

        guard let thumbnail = video.snippet.thumbnails.bestAvailable,
              let url = URL(string: thumbnail.url) else {
            return
        }

        currentImageURL = thumbnail.url

        URLSession.shared.dataTask(with: url) {
            [weak self] data, _, _ in

            guard let data = data,
                  let image = UIImage(data: data) else {
                return
            }

            DispatchQueue.main.async {
                guard self?.currentImageURL == thumbnail.url else {
                    return
                }

                self?.thumbnailView.image = image
            }
        }.resume()
    }

    override func prepareForReuse() {
        super.prepareForReuse()

        currentImageURL = nil
        thumbnailView.image = UIImage(
            systemName: "play.rectangle.fill"
        )
        titleLabel.text = nil
        channelLabel.text = nil
    }
}

// MARK: - MiniTube

final class MessagesViewController:
    MSMessagesAppViewController,
    UITableViewDataSource,
    UITableViewDelegate,
    UISearchBarDelegate {

    private let searchBar = UISearchBar()
    private let tableView = UITableView(
        frame: .zero,
        style: .plain
    )

    private let statusLabel = UILabel()
    private let activityIndicator = UIActivityIndicatorView(
        style: .medium
    )

    private var videos: [YouTubeVideo] = []

    private var apiKey: String {
        return Bundle.main.object(
            forInfoDictionaryKey: "YOUTUBE_API_KEY"
        ) as? String ?? ""
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        setupInterface()

        if apiKey.isEmpty {
            statusLabel.text = "Chybí YouTube API klíč."
        } else {
            statusLabel.text = "Vyhledej video na YouTube."
        }
    }

    // MARK: Interface

    private func setupInterface() {
        view.backgroundColor = UIColor(
            red: 0.035,
            green: 0.055,
            blue: 0.10,
            alpha: 1
        )

        searchBar.placeholder = "Hledat videa na YouTube"
        searchBar.delegate = self
        searchBar.searchBarStyle = .minimal
        searchBar.searchTextField.textColor = .white
        searchBar.translatesAutoresizingMaskIntoConstraints = false

        statusLabel.textColor = .secondaryLabel
        statusLabel.textAlignment = .center
        statusLabel.font = .systemFont(ofSize: 13)
        statusLabel.numberOfLines = 0
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        activityIndicator.hidesWhenStopped = true
        activityIndicator.translatesAutoresizingMaskIntoConstraints = false

        tableView.backgroundColor = .clear
        tableView.separatorColor = UIColor.white.withAlphaComponent(0.1)
        tableView.dataSource = self
        tableView.delegate = self

        tableView.register(
            VideoCell.self,
            forCellReuseIdentifier: "VideoCell"
        )

        tableView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(searchBar)
        view.addSubview(statusLabel)
        view.addSubview(activityIndicator)
        view.addSubview(tableView)

        NSLayoutConstraint.activate([
            searchBar.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 8
            ),
            searchBar.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 8
            ),
            searchBar.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -8
            ),

            statusLabel.topAnchor.constraint(
                equalTo: searchBar.bottomAnchor,
                constant: 8
            ),
            statusLabel.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 12
            ),
            statusLabel.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -12
            ),

            activityIndicator.topAnchor.constraint(
                equalTo: statusLabel.bottomAnchor,
                constant: 8
            ),
            activityIndicator.centerXAnchor.constraint(
                equalTo: view.centerXAnchor
            ),

            tableView.topAnchor.constraint(
                equalTo: activityIndicator.bottomAnchor,
                constant: 8
            ),
            tableView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),
            tableView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),
            tableView.bottomAnchor.constraint(
                equalTo: view.bottomAnchor
            )
        ])
    }

    // MARK: Search

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()

        guard let query = searchBar.text?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !query.isEmpty else {
            return
        }

        searchYouTube(query: query)
    }

    private func searchYouTube(query: String) {
        guard !apiKey.isEmpty else {
            statusLabel.text = "Chybí API klíč."
            return
        }

        var components = URLComponents(
            string: "https://www.googleapis.com/youtube/v3/search"
        )

        components?.queryItems = [
            URLQueryItem(name: "part", value: "snippet"),
            URLQueryItem(name: "type", value: "video"),
            URLQueryItem(name: "maxResults", value: "20"),
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "key", value: apiKey)
        ]

        guard let url = components?.url else {
            statusLabel.text = "Nepodařilo se vytvořit požadavek."
            return
        }

        videos = []
        tableView.reloadData()

        statusLabel.text = "Vyhledávám videa..."
        activityIndicator.startAnimating()

        URLSession.shared.dataTask(with: url) {
            [weak self] data, response, error in

            DispatchQueue.main.async {
                self?.activityIndicator.stopAnimating()
            }

            if let error = error {
                DispatchQueue.main.async {
                    self?.statusLabel.text =
                        "Chyba připojení: \(error.localizedDescription)"
                }
                return
            }

            guard let httpResponse = response as? HTTPURLResponse,
                  let data = data else {
                DispatchQueue.main.async {
                    self?.statusLabel.text =
                        "Nepodařilo se získat odpověď YouTube."
                }
                return
            }

            guard httpResponse.statusCode == 200 else {
                DispatchQueue.main.async {
                    self?.statusLabel.text =
                        "YouTube API vrátilo chybu: HTTP \(httpResponse.statusCode)"
                }
                return
            }

            do {
                let result = try JSONDecoder().decode(
                    YouTubeSearchResponse.self,
                    from: data
                )

                DispatchQueue.main.async {
                    self?.videos = result.items
                    self?.tableView.reloadData()

                    if result.items.isEmpty {
                        self?.statusLabel.text =
                            "Nebylo nalezeno žádné video."
                    } else {
                        self?.statusLabel.text =
                            "Nalezeno videí: \(result.items.count)"
                    }
                }

            } catch {
                DispatchQueue.main.async {
                    self?.statusLabel.text =
                        "Nepodařilo se zpracovat výsledky YouTube."
                }
            }

        }.resume()
    }

    // MARK: Table View

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {
        return videos.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: "VideoCell",
            for: indexPath
        ) as! VideoCell

        cell.configure(with: videos[indexPath.row])

        return cell
    }

    func tableView(
        _ tableView: UITableView,
        heightForRowAt indexPath: IndexPath
    ) -> CGFloat {
        return 88
    }

    // MARK: Share Video

    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {
        tableView.deselectRow(
            at: indexPath,
            animated: true
        )

        guard let conversation = activeConversation else {
            statusLabel.text =
                "Otevři MiniTube v konverzaci iMessage."
            return
        }

        let video = videos[indexPath.row]

        guard let videoURL = URL(
            string: "https://www.youtube.com/watch?v=\(video.id.videoId)"
        ) else {
            return
        }

        let message = MSMessage()
        let layout = MSMessageTemplateLayout()

        layout.caption = "MiniTube"
        layout.subcaption = video.snippet.title
        layout.trailingCaption = "YouTube"

        message.layout = layout
        message.url = videoURL

        conversation.insert(message) { [weak self] error in
            DispatchQueue.main.async {
                if error == nil {
                    self?.statusLabel.text =
                        "Video je připravené k odeslání."
                } else {
                    self?.statusLabel.text =
                        "Nepodařilo se vložit video."
                }
            }
        }
    }
}
