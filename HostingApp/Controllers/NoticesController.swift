import UIKit

/// The licences of the open-source libraries in the app.
final class NoticesController: UITableViewController {
    static var localizedTitle: String {
        NSLocalizedString("Licences", bundle: Strings.bundle, comment: "Title of the list of the licences of the open-source libraries in the app")
    }

    private var notices: [LicenceNotice] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = Self.localizedTitle
        enableSwipeToGoBackGesture()
        tableView.register(UITableViewCell.self)
        DispatchQueue.global(qos: .userInitiated).async {
            let notices = LicenceNotice.all()
            DispatchQueue.main.async {
                self.notices = notices
                self.tableView.reloadData()
            }
        }
    }

    override func tableView(_: UITableView, numberOfRowsInSection _: Int) -> Int {
        notices.count
    }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let notice = notices[indexPath.row]
        let cell = tableView.dequeueReusableCell(UITableViewCell.self)
        var content = UIListContentConfiguration.subtitleCell()
        content.text = ([notice.name] + [notice.versions.joined(separator: ", ")].filter { !$0.isEmpty }).joined(separator: " ")
        content.secondaryText = notice.licence
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    override func tableView(_: UITableView, didSelectRowAt indexPath: IndexPath) {
        navigationController?.pushViewController(NoticeController(notices[indexPath.row]), animated: true)
    }
}

private final class NoticeController: UIViewController {
    private let notice: LicenceNotice

    init(_ notice: LicenceNotice) {
        self.notice = notice
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func loadView() {
        let textView = UITextView()
        textView.isEditable = false
        textView.dataDetectorTypes = .link
        textView.font = .preferredFont(forTextStyle: .footnote)
        textView.adjustsFontForContentSizeCategory = true
        textView.textContainerInset = UIEdgeInsets(top: 16, left: 12, bottom: 16, right: 12)
        textView.text = [notice.url, notice.text].compactMap { $0 }.joined(separator: "\n\n")
        view = textView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = notice.name
        enableSwipeToGoBackGesture()
    }
}
