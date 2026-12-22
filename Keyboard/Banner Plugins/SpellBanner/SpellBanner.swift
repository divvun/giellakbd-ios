import Foundation
import DivvunRuntime

struct SuggestionResult {
    let suggestions: [String]
    let isWordCorrect: Bool
}

/// Called on the main thread, with `nil` when no speller is loaded.
typealias SuggestionCompletion = (SuggestionResult?) -> Void

protocol SpellBannerDelegate: AnyObject {
    var hasFullAccess: Bool { get }
    func didSelectSuggestion(banner: SpellBanner, suggestion: String)
}

public final class SpellBanner: Banner {
    weak var delegate: SpellBannerDelegate?
    private(set) var dictionaryService: UserDictionaryService?
    private var speller: LoadedSpeller?
    /// The last speller loaded, which `speller` is about to be if it isn't yet. Only used on the loader's queue.
    private weak var lastLoaded: LoadedSpeller?
    private let bannerView: SpellBannerView
    private let opQueue: OperationQueue = {
        let opQueue = OperationQueue()
        opQueue.underlyingQueue = DispatchQueue.global(qos: .userInteractive)
        opQueue.maxConcurrentOperationCount = 1
        return opQueue
    }()
    /// Serial, so the user dictionary sees each context in order. Its writes go to SQLite, which is too slow
    /// to do on the main thread for every keystroke.
    let dictionaryQueue = DispatchQueue(label: "SpellBanner.userDictionary", qos: .utility)
    /// Called on the main thread once a speller has loaded and is in use. For tests.
    var spellerDidLoad: (() -> Void)?

    var view: UIView {
        bannerView
    }

    /// Whether the keyboard has all that the app installs for its suggestions.
    var isInstalled: Bool {
        guard let bundle = Bundle.main.proofingBundle else {
            return false
        }
        return bundle.isInstalled && FileManager.default.fileExists(atPath: UserDictionary.dbFilePath)
    }

    init(theme: Theme) {
        self.bannerView = SpellBannerView(theme: theme)
        bannerView.delegate = self
        loadSpeller()
    }

    public func updateSuggestions(_ context: CursorContext) {
        if let delegate = delegate,
            delegate.hasFullAccess,
            let dictionaryService = dictionaryService {
            let wordContext = WordContext(cursorContext: context)
            dictionaryQueue.async {
                dictionaryService.updateContext(wordContext)
            }
        }

        let currentWord = context.current

        if currentWord.isEmpty {
            opQueue.cancelAllOperations()
            bannerView.clearSuggestions()
            return
        }

        getSuggestionsFor(currentWord) { result in
            let suggestionItems = result.map {
                Self.makeSuggestionBannerItems(
                    currentWord: currentWord, suggestions: $0.suggestions, isWordCorrect: $0.isWordCorrect
                )
            } ?? []
            self.bannerView.isHidden = false
            self.bannerView.setBannerItems(suggestionItems)
        }
    }

    private func getSuggestionsFor(_ word: String, completion: @escaping SuggestionCompletion) {
        opQueue.cancelAllOperations()
        let dictionary = self.dictionaryService?.dictionary
        let speller = self.speller?.speller
        let suggestionOp = SuggestionOperation(userDictionary: dictionary, speller: speller, word: word, completion: completion)
        opQueue.addOperation(suggestionOp)
    }

    static func makeSuggestionBannerItems(currentWord: String, suggestions: [String], isWordCorrect: Bool) -> [SpellBannerItem] {
        var suggestions = suggestions
        suggestions.removeAll { $0 == currentWord } // don't show current word twice

        let currentWordItem = SpellBannerItem(title: .humanInput(currentWord, isCorrect: isWordCorrect), value: currentWord)
       
        let suggestionItems = suggestions.enumerated().map { (i, s) -> SpellBannerItemTitle in
            if (i == 0 && !isWordCorrect) {
                return .correction(s)
            }
            return .normal(s)
        }.map { SpellBannerItem(title: $0, value: $0.value.trimmingCharacters(in: CharacterSet(charactersIn: "*")))}
        return [currentWordItem] + suggestionItems
    }
    

    func updateTheme(_ theme: Theme) {
        bannerView.updateTheme(theme)
    }

    /// Takes up the speller now installed, if it isn't the one in use already.
    public func loadSpeller() {
        guard let bundle = Bundle.main.proofingBundle else {
            print("This keyboard has no proofing bundle")
            return
        }
        loadSpeller(from: bundle, locale: { KeyboardLocale.current })
    }

    func loadSpeller(from bundle: ProofingBundle, locale: @escaping () -> KeyboardLocale) {
        // `speller` and `dictionaryService` are read on the main thread on every keystroke, so they load on a
        // background queue, but are only handed over on the main thread.
        SpellerLoader.shared.load(bundle) { [weak self] loaded in
            // When the one installed doesn't load, the one in use, if any, stays.
            guard let self, let loaded, loaded !== lastLoaded else {
                return
            }
            lastLoaded = loaded

            // Created here, as it opens the user dictionary database.
            let dictionaryService = FeatureFlag.userDictionary
                ? UserDictionaryService(speller: loaded.speller, locale: locale())
                : nil

            DispatchQueue.main.async {
                self.speller = loaded
                self.dictionaryService = dictionaryService
                self.spellerDidLoad?()
            }
        }
    }
}

extension SpellBanner: SpellBannerViewDelegate {
    public func didSelectBannerItem(_ banner: SpellBannerView, item: SpellBannerItem) {
        // Before the delegate replaces the word, so the dictionary sees this before the replacement.
        if let dictionaryService = dictionaryService {
            dictionaryQueue.async {
                dictionaryService.discardCurrentWord()
            }
        }
        delegate?.didSelectSuggestion(banner: self, suggestion: item.value)
        opQueue.cancelAllOperations()
        banner.clearSuggestions()
    }
}

final class SuggestionOperation: Operation, @unchecked Sendable {
    private weak var userDictionary: UserDictionary?
    private weak var speller: Speller?
    let word: String
    let completion: SuggestionCompletion

    init(userDictionary: UserDictionary?,
         speller: Speller?,
         word: String,
         completion: @escaping SuggestionCompletion) {
        self.userDictionary = userDictionary
        self.speller = speller
        self.word = word
        self.completion = completion
    }

    override func cancel() {
        super.cancel()
        // Ends the wait for a search in progress, so the next word's can start. Only this operation's: the speller
        // isn't given a word before the operation runs.
        if isExecuting {
            speller?.cancel()
        }
    }

    override func main() {
        if isCancelled {
            return
        }

        guard let speller = speller else {
            complete(nil)
            return
        }

        let userSuggestions = userDictionary?.getSuggestions(for: word).prefix(1).map { "*" + $0 } ?? []
        if isCancelled {
            return
        }
        do {
            // Nil when the search was cancelled.
            guard let words = try speller.checkLatest(word) else {
                return
            }
            // Text with no letter or digit in it has no words, and so nothing misspelt.
            complete(SuggestionResult(suggestions: userSuggestions + words.flatMap(\.suggestions).prefix(3).map(\.value),
                                      isWordCorrect: words.allSatisfy(\.isCorrect)))
        } catch {
            print("No suggestions: \(error)")
            complete(SuggestionResult(suggestions: userSuggestions, isWordCorrect: false))
        }
    }

    private func complete(_ result: SuggestionResult?) {
        DispatchQueue.main.async {
            // A later word, or none, may have taken this one's place since.
            if !self.isCancelled {
                self.completion(result)
            }
        }
    }
}
