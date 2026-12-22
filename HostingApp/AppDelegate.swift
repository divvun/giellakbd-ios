import PahkatMobile
import UIKit

final class AppNavControllerDelegate: NSObject, UINavigationControllerDelegate {
    func navigationController(_ navigationController: UINavigationController,
                              willShow viewController: UIViewController,
                              animated _: Bool) {
        viewController.navigationItem.backBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)

        navigationController.setNavigationBarHidden(viewController is HideNavBar, animated: true)
    }

    func navigationController(_: UINavigationController,
                              animationControllerFor _: UINavigationController.Operation,
                              from _: UIViewController,
                              to toVC: UIViewController) -> UIViewControllerAnimatedTransitioning? {
        toVC.navigationItem.backBarButtonItem = UIBarButtonItem(title: "", style: .plain, target: nil, action: nil)

        return nil
    }
}

@UIApplicationMain
final class AppDelegate: UIResponder, UIApplicationDelegate {
    weak static var instance: AppDelegate!

    var wantsKeyboardList = false

    let navController = UINavigationController(rootViewController: HomeController())

    //swiftlint:disable:next weak_delegate
    let ncDelegate = AppNavControllerDelegate()

    let proofing = ProofingInstaller()

    var isKeyboardEnabled: Bool {
        return !Bundle.enabledKeyboardBundles.isEmpty
    }

    func application(_: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        AppDelegate.instance = self
        proofing.open()

        Strings.languageCode = KeyboardSettings.languageCode

        navController.delegate = ncDelegate

        // Migrate the databases
        UserDictionary.migrate()

        // BGTaskScheduler, which replaces background fetch, needs a key in Info.plist, and kbdgen drops those it
        // doesn't know.
        let oneDay: Double = 60 * 60 * 24
        UIApplication.shared.setMinimumBackgroundFetchInterval(oneDay)

        return true
    }

    func didBecomeActive() {
        // A keyboard enabled since the launch needs the database too.
        UserDictionary.migrate()
        proofing.update()
    }

    /// iOS wakes the app now and then to look for updates to the spellers.
    func application(_: UIApplication,
                     performFetchWithCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        proofing.update(always: true) { completionHandler(.newData) }
    }

    /// The spellers have been downloaded while the app was in the background.
    func application(_: UIApplication, handleEventsForBackgroundURLSession identifier: String,
                     completionHandler: @escaping () -> Void) {
        PahkatClient.handleEvents(forBackgroundURLSession: identifier, completionHandler: completionHandler)
    }

    func showInstructionsOnFirstLaunchIfNeeded() {
        if !isKeyboardEnabled, KeyboardSettings.firstLoad {
            KeyboardSettings.firstLoad = false
            navController.pushViewController(InstructionsController(), animated: false)
        }
    }

    func parseUrl(_: URL) {
        guard Bundle.main.bundleIdentifier != nil else {
            return
        }
    }
}
