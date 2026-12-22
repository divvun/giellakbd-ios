import UIKit

final class AboutController: ViewController<AboutView> {
    override func viewDidLoad() {
        super.viewDidLoad()

        title = Strings.about
        enableSwipeToGoBackGesture()

        navigationItem.rightBarButtonItem = UIBarButtonItem(title: NoticesController.localizedTitle, primaryAction: UIAction { [weak self] _ in
            self?.navigationController?.pushViewController(NoticesController(), animated: true)
        })
    }
}
