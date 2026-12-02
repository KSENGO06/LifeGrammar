import AuthenticationServices
import CryptoKit
import Foundation
import Observation
import UIKit

#if canImport(FirebaseAuth) && canImport(GoogleSignIn)
import FirebaseAuth
import FirebaseCore
import GoogleSignIn
#endif

/// Користувач, якого бачить решта додатка
struct AppUser: Equatable {
    let uid: String
    let email: String
    var displayName: String
}

enum AuthError: LocalizedError {
    case nameEmpty, emailEmpty, passwordTooShort, cancelled
    case notConfigured
    case message(String)

    var errorDescription: String? {
        switch self {
        case .nameEmpty: "Введи своє імʼя."
        case .emailEmpty: "Введи пошту."
        case .passwordTooShort: "Пароль має бути щонайменше 6 символів."
        case .cancelled: nil
        case .notConfigured: "Вхід ще не підключено: додай пакети Firebase і GoogleSignIn та файл GoogleService-Info.plist."
        case .message(let text): text
        }
    }
}

/// Вхід через пошту, Google і Apple (Firebase Auth).
/// Решта додатка читає лише `AuthManager.shared.currentUser`.
/// Поки пакети Firebase не додані в проєкт, код збирається, але вхід повертає .notConfigured.
@MainActor
@Observable
final class AuthManager: NSObject {
    static let shared = AuthManager()

    private(set) var currentUser: AppUser?
    var isSignedIn: Bool { currentUser != nil }

    @ObservationIgnored private var appleCoordinator: AppleSignInCoordinator?

    #if canImport(FirebaseAuth) && canImport(GoogleSignIn)
    @ObservationIgnored private var handle: AuthStateDidChangeListenerHandle?

    /// Викликати один раз при запуску (з init додатка)
    static func configure() {
        guard Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil else {
            print("⚠️ GoogleService-Info.plist не знайдено — вхід вимкнено")
            return
        }
        FirebaseApp.configure()
        GIDSignIn.sharedInstance.configuration = GIDConfiguration(clientID: FirebaseApp.app()?.options.clientID ?? "")
    }

    private var isConfigured: Bool { FirebaseApp.app() != nil }

    private override init() {
        super.init()
        guard FirebaseApp.app() != nil else { return }
        handle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.currentUser = user.map { AppUser(uid: $0.uid, email: $0.email ?? "", displayName: $0.displayName ?? "") }
            }
        }
    }

    // MARK: - Пошта

    func signUp(name: String, email: String, password: String) async throws {
        guard isConfigured else { throw AuthError.notConfigured }
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { throw AuthError.nameEmpty }
        guard !email.isEmpty else { throw AuthError.emailEmpty }
        guard password.count >= 6 else { throw AuthError.passwordTooShort }
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            let change = result.user.createProfileChangeRequest()
            change.displayName = name
            try await change.commitChanges()
            currentUser = AppUser(uid: result.user.uid, email: result.user.email ?? email, displayName: name)
        } catch {
            throw Self.translate(error)
        }
    }

    func signIn(email: String, password: String) async throws {
        guard isConfigured else { throw AuthError.notConfigured }
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty else { throw AuthError.emailEmpty }
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            currentUser = AppUser(uid: result.user.uid, email: result.user.email ?? email,
                                  displayName: result.user.displayName ?? "")
        } catch {
            throw Self.translate(error)
        }
    }

    func sendPasswordReset(email: String) async throws {
        guard isConfigured else { throw AuthError.notConfigured }
        let email = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !email.isEmpty else { throw AuthError.emailEmpty }
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
        } catch {
            throw Self.translate(error)
        }
    }

    // MARK: - Google

    func signInWithGoogle() async throws {
        guard isConfigured else { throw AuthError.notConfigured }
        guard let root = Self.rootViewController() else { throw AuthError.message("Не вдалося відкрити вікно входу.") }
        do {
            let google = try await GIDSignIn.sharedInstance.signIn(withPresenting: root)
            guard let idToken = google.user.idToken?.tokenString else {
                throw AuthError.message("Google не повернув токен. Спробуй ще раз.")
            }
            let credential = GoogleAuthProvider.credential(withIDToken: idToken,
                                                           accessToken: google.user.accessToken.tokenString)
            let result = try await Auth.auth().signIn(with: credential)
            currentUser = AppUser(uid: result.user.uid, email: result.user.email ?? "",
                                  displayName: result.user.displayName ?? google.user.profile?.name ?? "")
        } catch let error as AuthError {
            throw error
        } catch {
            if (error as NSError).code == GIDSignInError.canceled.rawValue { throw AuthError.cancelled }
            throw Self.translate(error)
        }
    }

    // MARK: - Apple

    func signInWithApple() async throws {
        guard isConfigured else { throw AuthError.notConfigured }
        let nonce = Self.randomNonce()
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = [.fullName, .email]
        request.nonce = Self.sha256(nonce)

        let coordinator = AppleSignInCoordinator()
        appleCoordinator = coordinator
        defer { appleCoordinator = nil }

        let appleCredential: ASAuthorizationAppleIDCredential
        do {
            appleCredential = try await coordinator.perform(request)
        } catch let error as ASAuthorizationError where error.code == .canceled {
            throw AuthError.cancelled
        } catch {
            throw AuthError.message("Вхід через Apple не вдався. Перевір, що в Xcode увімкнено «Sign in with Apple».")
        }
        guard let tokenData = appleCredential.identityToken,
              let token = String(data: tokenData, encoding: .utf8) else {
            throw AuthError.message("Apple не повернув токен. Спробуй ще раз.")
        }
        do {
            let credential = OAuthProvider.appleCredential(withIDToken: token, rawNonce: nonce,
                                                           fullName: appleCredential.fullName)
            let result = try await Auth.auth().signIn(with: credential)
            // Імʼя Apple віддає лише при першому вході — одразу зберігаємо
            var name = result.user.displayName ?? ""
            if name.isEmpty, let fullName = appleCredential.fullName {
                name = PersonNameComponentsFormatter().string(from: fullName)
                if !name.isEmpty {
                    let change = result.user.createProfileChangeRequest()
                    change.displayName = name
                    try? await change.commitChanges()
                }
            }
            currentUser = AppUser(uid: result.user.uid, email: result.user.email ?? "", displayName: name)
        } catch {
            throw Self.translate(error)
        }
    }

    // MARK: - Вихід і видалення

    func signOut() {
        if isConfigured {
            try? Auth.auth().signOut()
            GIDSignIn.sharedInstance.signOut()
        }
        currentUser = nil
    }

    /// Чи треба спитати пароль перед видаленням (вхід через пошту)
    var deletionNeedsPassword: Bool {
        guard isConfigured, let user = Auth.auth().currentUser else { return false }
        let providers = user.providerData.map(\.providerID)
        return providers.contains("password") && !providers.contains("apple.com")
    }

    /// Вимога Apple: акаунт можна видалити з самого додатка.
    /// Firebase дозволяє видалення лише після свіжого входу, тому спершу
    /// підтверджуємо вхід: пароль, Google або Apple (Face ID).
    func deleteAccount(password: String? = nil) async throws {
        if isConfigured, let user = Auth.auth().currentUser {
            let providers = user.providerData.map(\.providerID)
            if providers.contains("apple.com") {
                // заодно відкликаємо токен Apple (вимога Apple)
                try await revokeAppleToken(for: user)
            } else if providers.contains("password"), let email = user.email {
                guard let password, !password.isEmpty else {
                    throw AuthError.message("Введи пароль, щоб підтвердити видалення.")
                }
                do {
                    let credential = EmailAuthProvider.credential(withEmail: email, password: password)
                    try await user.reauthenticate(with: credential)
                } catch {
                    throw Self.translate(error)
                }
            } else if providers.contains("google.com") {
                try await reauthenticateWithGoogle(user)
            }
            do {
                try await user.delete()
            } catch {
                if AuthErrorCode(rawValue: (error as NSError).code) == .requiresRecentLogin {
                    throw AuthError.message("Не вдалося підтвердити вхід. Спробуй ще раз.")
                }
                throw Self.translate(error)
            }
            GIDSignIn.sharedInstance.signOut()
        }
        currentUser = nil
    }

    private func reauthenticateWithGoogle(_ user: User) async throws {
        guard let root = Self.rootViewController() else { throw AuthError.message("Не вдалося відкрити вікно входу.") }
        do {
            let google = try await GIDSignIn.sharedInstance.signIn(withPresenting: root)
            guard let idToken = google.user.idToken?.tokenString else {
                throw AuthError.message("Google не повернув токен. Спробуй ще раз.")
            }
            let credential = GoogleAuthProvider.credential(withIDToken: idToken,
                                                           accessToken: google.user.accessToken.tokenString)
            try await user.reauthenticate(with: credential)
        } catch let error as AuthError {
            throw error
        } catch {
            if (error as NSError).code == GIDSignInError.canceled.rawValue { throw AuthError.cancelled }
            throw Self.translate(error)
        }
    }

    private func revokeAppleToken(for user: User) async throws {
        let nonce = Self.randomNonce()
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = []
        request.nonce = Self.sha256(nonce)

        let coordinator = AppleSignInCoordinator()
        appleCoordinator = coordinator
        defer { appleCoordinator = nil }

        let credential: ASAuthorizationAppleIDCredential
        do {
            credential = try await coordinator.perform(request)
        } catch let error as ASAuthorizationError where error.code == .canceled {
            throw AuthError.cancelled
        } catch {
            throw AuthError.message("Не вдалося підтвердити вхід через Apple. Спробуй ще раз.")
        }
        guard let codeData = credential.authorizationCode,
              let code = String(data: codeData, encoding: .utf8) else {
            throw AuthError.message("Apple не повернув код підтвердження. Спробуй ще раз.")
        }
        do {
            // свіжий вхід — тоді Firebase дозволить видалення
            if let tokenData = credential.identityToken,
               let token = String(data: tokenData, encoding: .utf8) {
                let oauth = OAuthProvider.appleCredential(withIDToken: token, rawNonce: nonce, fullName: nil)
                try await user.reauthenticate(with: oauth)
            }
            try await Auth.auth().revokeToken(withAuthorizationCode: code)
        } catch {
            throw Self.translate(error)
        }
    }

    private static func translate(_ error: Error) -> AuthError {
        guard let code = AuthErrorCode(rawValue: (error as NSError).code) else {
            return .message("Щось пішло не так. Спробуй ще раз.")
        }
        switch code {
        case .emailAlreadyInUse: return .message("Акаунт з такою поштою вже існує. Спробуй увійти.")
        case .invalidEmail: return .message("Перевір пошту — схоже, в ній помилка.")
        case .weakPassword: return .message("Пароль надто простий. Придумай інший.")
        case .wrongPassword, .userNotFound, .invalidCredential: return .message("Неправильна пошта або пароль.")
        case .networkError: return .message("Немає інтернету. Перевір зʼєднання.")
        case .tooManyRequests: return .message("Забагато спроб. Зачекай хвилинку.")
        case .accountExistsWithDifferentCredential:
            return .message("Ця пошта вже використовується з іншим способом входу.")
        default: return .message("Щось пішло не так. Спробуй ще раз.")
        }
    }

    #else
    // MARK: - Заглушка, поки Firebase не додано

    static func configure() {}
    private override init() { super.init() }
    func signUp(name: String, email: String, password: String) async throws { throw AuthError.notConfigured }
    func signIn(email: String, password: String) async throws { throw AuthError.notConfigured }
    func sendPasswordReset(email: String) async throws { throw AuthError.notConfigured }
    func signInWithGoogle() async throws { throw AuthError.notConfigured }
    func signInWithApple() async throws { throw AuthError.notConfigured }
    func signOut() { currentUser = nil }
    var deletionNeedsPassword: Bool { false }
    func deleteAccount(password: String? = nil) async throws { currentUser = nil }
    #endif

    // MARK: - Допоміжне

    fileprivate static func rootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?.rootViewController
    }

    private static func randomNonce(length: Int = 32) -> String {
        let charset = Array("0123456789ABCDEFGHIJKLMNOPQRSTUVXYZabcdefghijklmnopqrstuvwxyz-._")
        var generator = SystemRandomNumberGenerator()
        return String((0..<length).map { _ in charset.randomElement(using: &generator)! })
    }

    private static func sha256(_ input: String) -> String {
        SHA256.hash(data: Data(input.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

/// Показує системне вікно «Увійти з Apple» і повертає результат через async/await
final class AppleSignInCoordinator: NSObject, ASAuthorizationControllerDelegate,
                                    ASAuthorizationControllerPresentationContextProviding {
    private var continuation: CheckedContinuation<ASAuthorizationAppleIDCredential, Error>?

    @MainActor
    func perform(_ request: ASAuthorizationAppleIDRequest) async throws -> ASAuthorizationAppleIDCredential {
        try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            controller.performRequests()
        }
    }

    func authorizationController(controller: ASAuthorizationController,
                                 didCompleteWithAuthorization authorization: ASAuthorization) {
        if let credential = authorization.credential as? ASAuthorizationAppleIDCredential {
            continuation?.resume(returning: credential)
        } else {
            continuation?.resume(throwing: AuthError.message("Невідомий тип входу Apple."))
        }
        continuation = nil
    }

    func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: Error) {
        continuation?.resume(throwing: error)
        continuation = nil
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }
}
