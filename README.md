# giellakbd-ios

An open source reimplementation of Apple's native iOS keyboard with a specific focus on support for localised keyboards and support for minority and indigenous languages.

## Building & Running

> [!NOTE]
> The first build will take a while

1. Open `GiellaKeyboard.xcodeproj` in Xcode 27 or later. Xcode fetches the packages the project depends on.
2. From the target menu in Xcode, select `HostingApp`
3. Run
4. Follow the instructions to enable the keyboard on your device/simulator
5. After enabling, open an app that uses the keyboard, such as Messages, and tap a text field to bring up the keyboard
6. Tap and hold the globe button in the bottom left corner of the keyboard and select "Template Keyboard"
7. Done. You should now see the Divvun nordsamisk keyboard

The app needs iOS 26 or later.

### Packages

`divvun.DivvunRuntime` and `divvun.PahkatMobile` come from Pahkat's Swift registry. Which registry the `divvun` scope is in is written in `GiellaKeyboard.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/configuration/registries.json`.

`PahkatMobile` and its `PahkatMobileNotices` belong to the app alone, and must not be linked into the keyboard or `BaseKeyboard`. `DivvunRuntime` must be a dependency of `HostingApp` as well as of `BaseKeyboard`: Xcode embeds the framework in the app only because of the former, and the keyboard loads it from there.

## Spellers

A language's speller comes from its proofing package, such as `main/proofing-sme`, which is one file, `package.pkt.box`, with a bundle of the language's models in it, `share/divvun/proofing/se.drb`.

- The app installs the packages of the keyboards that are enabled in Settings with `PahkatMobile`, into `pahkat-client` in the app group's container (`ProofingInstaller`). It deletes those that no enabled keyboard needs any more. It downloads in the background, on Wi-Fi only unless the user says otherwise.
- The keyboard reads the bundle where it lies in the box with `DivvunRuntime` (`SpellerLoader`), and never installs anything itself.
- While the app downloads and installs a package, a marker for it in `ipc` in the container tells the keyboard so (`IPC`). When the marker goes, the keyboard loads the package again. Another marker names each package that has no release yet, so that its keyboard doesn't offer to install it.

kbdgen writes these keys, which say what to install and what to read in it:

| Key | In the Info.plist of | Example |
|---|---|---|
| `DivvunProofingPackage` | the keyboard | `main/proofing-sme` |
| `DivvunProofingPath` | the keyboard | `share/divvun/proofing/se.drb` |
| `DivvunProofingChannel` | the app and the keyboard | `stable`, `testing` or `dev` |

On `dev`, where every update is a full download, the app only says that there are updates, and leaves it to the user to start them.

`HostingApp/pahkat-keys.styx` is the list of keys that Pahkat's client trusts to begin with. It must be the list that <https://pahkat-3.giellalt.org/v1/keys> serves when the app is released.

## Sentry

To enable Sentry, add a `SentryDSN` key to the `HostingApp/Supporting Files/Info.plist` file.

### Updating localisations

```
npm i -g technocreatives/i18n-eller
i18n-eller generate swift Support/Strings/en.yaml Support/Strings/*.yaml -o HostingApp
```

If you add a new locale, please open an issue to have it added to the language list inside the app.

## Localization

Localization is automated via [Mozilla Pontoon](https://pontoon.mozilla.org/) and GitHub Actions. Translators use Pontoon to localize the strings in the app, which are synced automatically to the [giellakbd-ios-l10n repo](https://github.com/divvun/giellakbd-ios-l10n). A GitHub Action periodically imports new strings found in the giellakbd-ios-l10n into the Xcode project in this repo using [divvun/LocalizationTools](https://github.com/divvun/LocalizationTools). Likewise, a separate GitHub Action in the giellakbd-ios-l10n repo preiodically checks for any new strings added by a developer in the Xcode project and imports them into giellakbd-ios-l10n so they show up in Pontoon.

## Keyboard layouts

This repo does not include any keyboard layouts. It is intended to be used as a template for [kbdgen](https://github.com/divvun/kbdgen), which consumes among other things this codebase, as well as layouts as listed in e.g. [divvun-keyboard](https://github.com/divvun/divvun-keyboard) to produce the actual keyboard app. The keyboard layout specifications are found in the [GiellaLT](https://github.com/giellalt?q=keyboard-&type=&language=) organisation.

## Testing

The tests need nothing beside the project. `HostingAppTests/proofing.pkt.box` is a proofing package with a speller that knows one word, from divvun-runtime's `bindings/fixtures`. `letters-apart.pkt.box` is another, whose lexicon has the symbols `x` and U+030C but none for the letter `x̌` that they make, as Lushootseed's has.

## Deploying

Builds can be deployed using the [divvun-keyboard repo](https://github.com/divvun/divvun-keyboard)

## License

`giellakbd-ios` is licensed under either of

* Apache License, Version 2.0, ([LICENSE-APACHE](LICENSE-APACHE) or <http://www.apache.org/licenses/LICENSE-2.0>)
* MIT license ([LICENSE-MIT](LICENSE-MIT) or <http://opensource.org/licenses/MIT>)

at your option.
