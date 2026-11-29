import UIKit

final class TestingController: ViewController<TestingView> {
    /// Solid backgrounds to show behind the keyboard, for comparing its colours with the system keyboard's.
    private let backgrounds: [(title: String, color: UIColor)] = [
        ("White", .white),
        ("Black", .black),
        ("Red", UIColor(red: 1, green: 0, blue: 0, alpha: 1))
    ]

    override func viewDidLoad() {
        super.viewDidLoad()

        title = "Testing"

        let picker = UISegmentedControl(items: backgrounds.map(\.title))
        picker.selectedSegmentIndex = 0
        picker.addTarget(self, action: #selector(backgroundChanged(_:)), for: .valueChanged)
        navigationItem.titleView = picker
        backgroundChanged(picker)
    }

    @objc private func backgroundChanged(_ picker: UISegmentedControl) {
        view.backgroundColor = backgrounds[picker.selectedSegmentIndex].color
    }
}
