import SwiftUI

/// Нагадування: щоденне сповіщення (час + дні) і «рятівник серії» о 21:00.
struct RemindersView: View {
    @Bindable private var reminders = ReminderManager.shared
    @Environment(\.openURL) private var openURL

    /// Порядок з понеділка; значення — як у Calendar (1 = неділя)
    private let days: [(title: String, weekday: Int)] = [
        ("Пн", 2), ("Вт", 3), ("Ср", 4), ("Чт", 5), ("Пт", 6), ("Сб", 7), ("Нд", 1)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Spacer()
                    Image("mascot")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 120)
                        .accessibilityHidden(true)
                    Spacer()
                }

                if reminders.isDenied {
                    deniedBanner
                }

                SettingsSection(title: "Щоденне нагадування") {
                    SettingsRow(icon: "bell", title: "Нагадувати") {
                        Toggle("", isOn: Binding(
                            get: { reminders.isOn },
                            set: { newValue in
                                if newValue {
                                    Task {
                                        if await reminders.requestPermission() { reminders.isOn = true }
                                    }
                                } else {
                                    reminders.isOn = false
                                }
                            }))
                            .labelsHidden()
                            .tint(AppColor.accent)
                    }
                    if reminders.isOn {
                        SettingsDivider()
                        SettingsRow(icon: "clock", title: "Час") {
                            DatePicker("", selection: $reminders.time, displayedComponents: .hourAndMinute)
                                .labelsHidden()
                                .tint(AppColor.accent)
                        }
                        SettingsDivider()
                        weekdayPicker
                    }
                }

                SettingsSection(title: "Інші сповіщення",
                                footer: "Похвала — за 3, 7, 14, 30… днів поспіль, першу тему і кожен пройдений рівень.") {
                    SettingsRow(icon: "heart", title: "Якщо давно не вчились") {
                        Toggle("", isOn: $reminders.comebackOn)
                            .labelsHidden()
                            .tint(AppColor.accent)
                    }
                    SettingsDivider()
                    SettingsRow(icon: "trophy", title: "Похвала за досягнення") {
                        Toggle("", isOn: $reminders.achievementsOn)
                            .labelsHidden()
                            .tint(AppColor.accent)
                    }
                }

                SettingsSection(title: "Перевірка",
                                footer: "Сповіщення прийде через 5 секунд — можна згорнути додаток і подивитись.") {
                    Button {
                        Task { await reminders.sendTest() }
                    } label: {
                        SettingsRow(icon: "paperplane", title: "Надіслати тестове сповіщення") { EmptyView() }
                    }
                    .buttonStyle(.plain)
                }

                SettingsSection(title: "Рятівник серії",
                                footer: "О 21:00 нагадаємо, якщо денну ціль ще не виконано. Якщо ціль уже виконано — сповіщення не буде.") {
                    SettingsRow(icon: "flame", title: "Не дати серії згоріти") {
                        Toggle("", isOn: $reminders.streakSaverOn)
                            .labelsHidden()
                            .tint(AppColor.accent)
                    }
                }
            }
            .padding(20)
        }
        .appBackground()
        .navigationTitle("Нагадування")
        .navigationBarTitleDisplayMode(.inline)
        .task { await reminders.refreshPermissionStatus() }
    }

    private var weekdayPicker: some View {
        HStack(spacing: 6) {
            ForEach(days, id: \.weekday) { day in
                let isOn = reminders.weekdays.contains(day.weekday)
                Button {
                    if isOn {
                        // хоча б один день має лишитись
                        if reminders.weekdays.count > 1 { reminders.weekdays.remove(day.weekday) }
                    } else {
                        reminders.weekdays.insert(day.weekday)
                    }
                } label: {
                    Text(day.title)
                        .font(AppFont.body(13, weight: .semibold))
                        .foregroundStyle(isOn ? .white : AppColor.ink)
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(isOn ? AppColor.accent : AppColor.cream, in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(day.title), \(isOn ? "увімкнено" : "вимкнено")")
            }
        }
        .padding(12)
    }

    private var deniedBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Сповіщення вимкнені в Параметрах iPhone")
                .font(AppFont.body(14, weight: .semibold))
                .foregroundStyle(AppColor.ink)
            Button("Відкрити Параметри") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .font(AppFont.body(14, weight: .semibold))
            .foregroundStyle(AppColor.accentDeep)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(AppColor.accent.opacity(0.1), in: .rect(cornerRadius: 16))
    }
}

#Preview { NavigationStack { RemindersView() } }
