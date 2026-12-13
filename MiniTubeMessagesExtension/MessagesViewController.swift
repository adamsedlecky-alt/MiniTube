import UIKit
import Messages

final class MessagesViewController: MSMessagesAppViewController,
                                   UITableViewDataSource,
                                   UITableViewDelegate,
                                   UISearchBarDelegate {

    private let searchBar = UISearchBar()
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private let statusLabel = UILabel()

    private var results: [(title: String, url: URL)] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        setupInterface()
    }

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
        searchBar.translatesAutoresizingMaskIntoConstraints = false

        statusLabel.text = "Vítej v MiniTube"
        statusLabel.textColor = .secondaryLabel
        statusLabel.textAlignment = .center
        statusLabel.numberOfLines = 0
        statusLabel.translatesAutoresizingMaskIntoConstraints = false

        tableView.backgroundColor = .clear
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(
            UITableViewCell.self,
            forCellReuseIdentifier: "VideoCell"
        )
        tableView.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(searchBar)
        view.addSubview(statusLabel)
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

            tableView.topAnchor.constraint(
                equalTo: statusLabel.bottomAnchor,
                constant: 8
            ),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()

        guard let query = searchBar.text?
            .trimmingCharacters(in: .whitespacesAndNewlines),
              !query.isEmpty else {
            return
        }

        var components = URLComponents(
            string: "https://www.youtube.com/results"
        )

        components?.queryItems = [
            URLQueryItem(name: "search_query", value: query)
        ]

        guard let url = components?.url else {
            return
        }

        results = [
            (
                title: "Výsledky pro: \(query)",
                url: url
            )
        ]

        tableView.reloadData()
        statusLabel.text = "Klepnutím vložíš odkaz do konverzace."
    }

    func tableView(
        _ tableView: UITableView,
        numberOfRowsInSection section: Int
    ) -> Int {
        return results.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {

        let cell = tableView.dequeueReusableCell(
            withIdentifier: "VideoCell",
            for: indexPath
        )

        var content = cell.defaultContentConfiguration()

        content.text = results[indexPath.row].title
        content.secondaryText = "Odeslat přes iMessage"

        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator

        return cell
    }

    func tableView(
        _ tableView: UITableView,
        didSelectRowAt indexPath: IndexPath
    ) {
        tableView.deselectRow(at: indexPath, animated: true)

        guard let conversation = activeConversation else {
            statusLabel.text = "Otevři MiniTube v konverzaci."
            return
        }

        let result = results[indexPath.row]

        let message = MSMessage()
        let layout = MSMessageTemplateLayout()

        layout.caption = "MiniTube"
        layout.subcaption = result.title
        layout.trailingCaption = "Otevřít"

        message.layout = layout
        message.url = result.url

        conversation.insert(message) { [weak self] error in
            DispatchQueue.main.async {
                self?.statusLabel.text = error == nil
                    ? "Odkaz je připravený k odeslání."
                    : "Nepodařilo se vložit odkaz."
            }
        }
    }
}
