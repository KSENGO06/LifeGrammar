import SwiftUI

/// Екран реєстрації / входу — у стилі LifeWord, але з кольорами й шрифтами LifeGrammar.
/// Справжній вхід через AuthManager (Firebase): пошта, Google, Apple.
/// «Спершу подивитися без входу» пускає в додаток як гостя.
struct AuthView: View {
    private enum Mode: Hashable { case signUp, signIn }
    private enum Field: Hashable { case name, email, password }

    let onFinish: () -> Void

    @AppStorage("userName") private var savedName = ""
    @State private var mode: Mode = .signUp
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var isBusy = false
    @State private var errorText: String?
    @State private var infoText: String?
    private let auth = AuthManager.shared
    @FocusState private var focused: Field?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                (Text("Life") + Text("Grammar").foregroundColor(AppColor.accent))
                    .font(AppFont.title(27, bold: true))
                    .foregroundStyle(AppColor.ink)
                    .padding(.top, 12)

                modeSwitcher
                header
                fields

                if let errorText {
                    banner(errorText, icon: "exclamationmark.triangle.fill", color: AppColor.wrong)
                }
                if let infoText {
                    banner(infoText, icon: "checkmark.circle.fill", color: AppColor.correct)
                }

                Button {
                    run {
                        if mode == .signUp {
                            try await auth.signUp(name: name, email: email, password: password)
                        } else {
                            try await auth.signIn(email: email, password: password)
                        }
                    }
                } label: {
                    ZStack {
                        if isBusy {
                            ProgressView().tint(.white)
                        } else {
                            Text(mode == .signUp ? "Створити акаунт" : "Увійти")
                                .font(AppFont.body(16, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                    }
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(AppColor.accent, in: .rect(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .disabled(isBusy)

                orDivider

                HStack(spacing: 16) {
                    socialButton(label: "Увійти з Google", action: { run { try await auth.signInWithGoogle() } }) {
                        Text("G")
                            .font(AppFont.body(22, weight: .bold))
                            .foregroundStyle(AppColor.accent)
                    }
                    socialButton(label: "Увійти з Apple", action: { run { try await auth.signInWithApple() } }) {
                        Image(systemName: "apple.logo")
                            .font(.system(size: 22))
                            .foregroundStyle(AppColor.ink)
                    }
                }

                Button("Спершу подивитися без входу", action: onFinish)
                    .font(AppFont.body(14, weight: .medium))
                    .foregroundStyle(AppColor.muted)
                    .padding(.top, 4)
            }
            .padding(24)
        }
        .scrollDismissesKeyboard(.interactively)
        .appBackground()
    }

    // MARK: - Вкладки «Реєстрація / Вхід» з підкресленням

    private var modeSwitcher: some View {
        HStack(spacing: 28) {
            modeTab("Реєстрація", .signUp)
            modeTab("Вхід", .signIn)
        }
    }

    private func modeTab(_ title: String, _ value: Mode) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { mode = value }
        } label: {
            VStack(spacing: 6) {
                Text(title)
                    .font(AppFont.body(15, weight: .semibold))
                    .foregroundStyle(mode == value ? AppColor.ink : AppColor.muted)
                Capsule()
                    .fill(mode == value ? AppColor.accent : .clear)
                    .frame(width: 40, height: 2)
            }
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Герой і привітання

    private var header: some View {
        VStack(spacing: 6) {
            Image("mascot")
                .resizable()
                .scaledToFit()
                .frame(height: mode == .signUp ? 150 : 180)
                .accessibilityHidden(true)
            Text(mode == .signUp ? "Почнімо!" : "З поверненням")
                .font(AppFont.title(25))
                .foregroundStyle(AppColor.ink)
            Text(mode == .signUp ? "Граматика для реального життя." : "Продовжимо з того місця, де зупинились.")
                .font(AppFont.body(14.5))
                .foregroundStyle(AppColor.muted)
                .multilineTextAlignment(.center)
        }
    }

    // MARK: - Поля

    private var fields: some View {
        VStack(spacing: 10) {
            if mode == .signUp {
                input("Імʼя", text: $name)
                    .focused($focused, equals: .name)
                    .textContentType(.name)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            input("Пошта", text: $email)
                .focused($focused, equals: .email)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textContentType(.emailAddress)

            HStack {
                Group {
                    if showPassword {
                        TextField("Пароль", text: $password)
                    } else {
                        SecureField("Пароль", text: $password)
                    }
                }
                .font(AppFont.body(15))
                .textContentType(mode == .signUp ? .newPassword : .password)
                .focused($focused, equals: .password)

                Button {
                    showPassword.toggle()
                } label: {
                    Image(systemName: showPassword ? "eye.slash" : "eye")
                        .foregroundStyle(AppColor.muted)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(showPassword ? "Сховати пароль" : "Показати пароль")
            }
            .padding(.leading, 16)
            .frame(minHeight: 54)
            .background(fieldBackground(isFocused: focused == .password))

            if mode == .signIn {
                HStack {
                    Spacer()
                    Button("Забули пароль?") {
                        errorText = nil
                        Task {
                            do {
                                try await auth.sendPasswordReset(email: email)
                                infoText = "Ми надіслали лист для зміни пароля. Перевір пошту."
                            } catch {
                                errorText = error.localizedDescription
                            }
                        }
                    }
                        .font(AppFont.body(13, weight: .medium))
                        .foregroundStyle(AppColor.muted)
                }
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: mode)
        .onChange(of: mode) { errorText = nil; infoText = nil }
    }

    // MARK: - Виконання входу

    /// Запускає будь-який спосіб входу, показує помилку або пускає в додаток
    private func run(_ action: @escaping () async throws -> Void) {
        errorText = nil
        infoText = nil
        focused = nil
        isBusy = true
        Task {
            defer { isBusy = false }
            do {
                try await action()
                if let displayName = auth.currentUser?.displayName, !displayName.isEmpty {
                    savedName = displayName
                } else {
                    let trimmed = name.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty { savedName = trimmed }
                }
                onFinish()
            } catch AuthError.cancelled {
                // людина сама закрила вікно — нічого не показуємо
            } catch {
                errorText = error.localizedDescription
            }
        }
    }

    private func banner(_ text: String, icon: String, color: Color) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon).foregroundStyle(color)
            Text(text)
                .font(AppFont.body(13))
                .foregroundStyle(color)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(color.opacity(0.1), in: .rect(cornerRadius: 14))
    }

    private func input(_ title: String, text: Binding<String>) -> some View {
        let field: Field = title == "Імʼя" ? .name : .email
        return TextField(title, text: text)
            .font(AppFont.body(15))
            .padding(.horizontal, 16)
            .frame(minHeight: 54)
            .background(fieldBackground(isFocused: focused == field))
    }

    private func fieldBackground(isFocused: Bool) -> some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(AppColor.card)
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isFocused ? AppColor.accent : AppColor.line,
                            lineWidth: isFocused ? 1.5 : 1)
            }
    }

    // MARK: - «або» і кнопки Google / Apple

    private var orDivider: some View {
        HStack(spacing: 10) {
            Rectangle().fill(AppColor.line).frame(height: 1)
            Text("або")
                .font(AppFont.body(12))
                .foregroundStyle(AppColor.muted)
            Rectangle().fill(AppColor.line).frame(height: 1)
        }
    }

    private func socialButton<Icon: View>(label: String, action: @escaping () -> Void,
                                          @ViewBuilder icon: () -> Icon) -> some View {
        Button(action: action) {
            icon()
                .frame(width: 58, height: 58)
                .overlay {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(AppColor.ink.opacity(0.85), lineWidth: 1.5)
                }
        }
        .buttonStyle(.plain)
        .disabled(isBusy)
        .accessibilityLabel(label)
    }
}

#Preview { AuthView(onFinish: {}) }
