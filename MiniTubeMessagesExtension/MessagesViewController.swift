```swift
import UIKit
import Messages
import WebKit

// MARK: - YouTube API Models

struct YouTubeSearchResponse: Decodable {
    let items: [YouTubeVideo]
    let nextPageToken: String?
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

        channelLabel.font = .systemFont(ofSize: 12)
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

// MARK: - MiniTube Messages Extension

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

            if let error = error {
                DispatchQueue.main.async {
                    self?.activityIndicator.stopAnimating()
                    self?.statusLabel.text =
                        "Chyba připojení: \(error.localizedDescription)"
                }
                return
            }

            guard let httpResponse = response as? HTTPURLResponse,
                  let data = data else {
                DispatchQueue.main.async {
                    self?.activityIndicator.stopAnimating()
                    self?.statusLabel.text =
                        "Nepodařilo se získat odpověď YouTube."
                }
                return
            }

            guard httpResponse.statusCode == 200 else {
                DispatchQueue.main.async {
                    self?.activityIndicator.stopAnimating()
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
                    self?.activityIndicator.stopAnimating()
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
                    self?.activityIndicator.stopAnimating()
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

    // MARK: Open Player

    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {
        tableView.deselectRow(
            at: indexPath,
            animated: true
        )

        let video = videos[indexPath.row]

        let player = MiniTubePlayerViewController(
            videoID: video.id.videoId,
            videoTitle: video.snippet.title
        )

        player.modalPresentationStyle = .fullScreen

        present(player, animated: true)
    }
}

// MARK: - MiniTube Player

final class MiniTubePlayerViewController: UIViewController {

    private let videoID: String
    private let videoTitle: String

    private let webView: WKWebView = {

        let configuration = WKWebViewConfiguration()

        configuration.allowsInlineMediaPlayback = true

        let webView = WKWebView(
            frame: .zero,
            configuration: configuration
        )

        webView.backgroundColor = .black
        webView.isOpaque = false
        webView.scrollView.isScrollEnabled = false
        webView.translatesAutoresizingMaskIntoConstraints = false

        return webView
    }()

    init(
        videoID: String,
        videoTitle: String
    ) {
        self.videoID = videoID
        self.videoTitle = videoTitle

        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        setupPlayerInterface()
        loadVideo()
    }

    // MARK: Player Interface

    private func setupPlayerInterface() {

        view.backgroundColor = .black

        let closeButton = UIButton(type: .system)

        closeButton.setTitle("‹  Zpět", for: .normal)
        closeButton.titleLabel?.font = .boldSystemFont(ofSize: 17)
        closeButton.tintColor = .white

        closeButton.addTarget(
            self,
            action: #selector(closePlayer),
            for: .touchUpInside
        )

        closeButton.translatesAutoresizingMaskIntoConstraints = false

        let titleLabel = UILabel()

        titleLabel.text = videoTitle
        titleLabel.textColor = .white
        titleLabel.font = .systemFont(
            ofSize: 15,
            weight: .semibold
        )
        titleLabel.numberOfLines = 2
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(closeButton)
        view.addSubview(titleLabel)
        view.addSubview(webView)

        NSLayoutConstraint.activate([

            closeButton.topAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.topAnchor,
                constant: 8
            ),

            closeButton.leadingAnchor.constraint(
                equalTo: view.leadingAnchor,
                constant: 16
            ),

            titleLabel.centerYAnchor.constraint(
                equalTo: closeButton.centerYAnchor
            ),

            titleLabel.leadingAnchor.constraint(
                equalTo: closeButton.trailingAnchor,
                constant: 12
            ),

            titleLabel.trailingAnchor.constraint(
                equalTo: view.trailingAnchor,
                constant: -12
            ),

            webView.topAnchor.constraint(
                equalTo: closeButton.bottomAnchor,
                constant: 16
            ),

            webView.leadingAnchor.constraint(
                equalTo: view.leadingAnchor
            ),

            webView.trailingAnchor.constraint(
                equalTo: view.trailingAnchor
            ),

            webView.bottomAnchor.constraint(
                equalTo: view.safeAreaLayoutGuide.bottomAnchor
            )
        ])
    }

    // MARK: Load YouTube Video

    private func loadVideo() {

        let html = """
        <!DOCTYPE html>
        <html>
        <head>

        <meta name="viewport"
              content="width=device-width,
              initial-scale=1.0,
              maximum-scale=1.0,
              user-scalable=no">

        <style>

            html, body {
                margin: 0;
                padding: 0;
                width: 100%;
                height: 100%;
                background: black;
                overflow: hidden;
            }

            iframe {
                width: 100%;
                height: 100%;
                border: 0;
            }

        </style>

        </head>

        <body>

            <iframe
                src="https://www.youtube.com/embed/\(videoID)?playsinline=1"
                title="MiniTube YouTube Player"
                allow="accelerometer;
                       autoplay;
                       clipboard-write;
                       encrypted-media;
                       gyroscope;
                       picture-in-picture;
                       web-share"
                allowfullscreen>
            </iframe>

        </body>
        </html>
        """

        webView.loadHTMLString(
            html,
            baseURL: URL(string: "https://www.youtube.com")
        )
    }

    // MARK: Close Player

    @objc private func closePlayer() {
        dismiss(animated: true)
    }
}
```
