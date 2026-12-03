//
//  LanguageManager.swift
//  Moonlight for macOS
//
//  Created by SkyHua on 2024/01/17.
//

import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
  case system = "System"
  case english = "English"
  case chinese = "简体中文"
  case portuguese = "Português (Brasil)"

  var id: String { rawValue }

  /// The .lproj code of an explicit choice; nil for `.system`.
  var languageCode: String? {
    switch self {
    case .system: return nil
    case .english: return "en"
    case .chinese: return "zh-Hans"
    case .portuguese: return "pt-BR"
    }
  }

  /// The locale dates and numbers are shown in for this choice.
  var locale: Locale {
    guard let languageCode else { return .current }
    return Locale(identifier: languageCode)
  }
}

@objcMembers
@objc(LanguageManager)
public class LanguageManager: NSObject, ObservableObject {
  public static let shared = LanguageManager()

  @AppStorage("appLanguage") var currentLanguage: AppLanguage = .system

  public override init() {
    super.init()
    updateAppLanguage(postNotification: false)
  }

  @objc(applyAppLanguage) public func applyAppLanguage() {
    updateAppLanguage(postNotification: true)
  }

  private func updateAppLanguage(postNotification: Bool) {
    if let code = currentLanguage.languageCode {
      UserDefaults.standard.set([code], forKey: "AppleLanguages")
    } else {
      UserDefaults.standard.removeObject(forKey: "AppleLanguages")
    }

    guard postNotification else { return }
    NotificationCenter.default.post(name: .init("LanguageChanged"), object: nil)
  }

  /// The language bundles are looked up once, not on every call.
  private static let languageBundles: [String: Bundle] = {
    var found: [String: Bundle] = [:]
    for code in ["en", "zh-Hans", "pt-BR"] {
      if let path = Bundle.main.path(forResource: code, ofType: "lproj"), let bundle = Bundle(path: path) {
        found[code] = bundle
      }
    }
    return found
  }()

  private func localizedString(_ key: String, languageCode: String) -> String? {
    guard let bundle = Self.languageBundles[languageCode] else { return nil }
    let val = NSLocalizedString(
      key, tableName: nil, bundle: bundle, value: "___MISSING___", comment: "")
    return val == "___MISSING___" ? nil : val
  }

  public func localize(_ key: String) -> String {
    let code: String

    if let chosen = currentLanguage.languageCode {
      code = chosen
    } else {
      // Check system preference
      let preferred = Locale.preferredLanguages.first ?? "en"
      if preferred.hasPrefix("zh") {
        code = "zh-Hans"
      } else if preferred.hasPrefix("pt") {
        code = "pt-BR"
      } else {
        code = "en"
      }
    }

    // Every string lives in the Localizable.strings files, and nowhere else
    // (scripts/check_localization.py enforces it). English is the development
    // language and the fallback for a key another language does not have.
    if code != "en", let val = localizedString(key, languageCode: code) { return val }
    if let val = localizedString(key, languageCode: "en") { return val }
    return key
  }
}
