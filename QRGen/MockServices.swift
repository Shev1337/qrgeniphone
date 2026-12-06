import SwiftUI

enum MockService: String, Identifiable {
    case store
    case bank
    case payments
    case transfers
    case help

    var id: String { rawValue }

    var title: String {
        switch self {
        case .store: return "Магазины"
        case .bank: return "Мой банк"
        case .payments: return "Платежи"
        case .transfers: return "Переводы"
        case .help: return "Помощь"
        }
    }

    var subtitle: String {
        switch self {
        case .store: return "Товары и покупки"
        case .bank: return "Счёт и карта"
        case .payments: return "Связь и услуги"
        case .transfers: return "Между своими счетами"
        case .help: return "Ответы и поддержка"
        }
    }

    var symbol: String {
        switch self {
        case .store: return "bag.fill"
        case .bank: return "creditcard.fill"
        case .payments: return "receipt.fill"
        case .transfers: return "arrow.left.arrow.right"
        case .help: return "questionmark.circle.fill"
        }
    }
}

struct MockServiceView: View {
    let service: MockService
    let appearance: MenuAppearance
    let onClose: () -> Void

    @State private var alertTitle = "Демо-режим"
    @State private var alertMessage = "Это макет приложения: реальные операции отключены."
    @State private var showAlert = false
    @State private var showAccountEditor = false

    @State private var accountName = "Основной счёт"
    @State private var cardLastFour = "0427"
    @State private var selectedPayment = "Мобильная связь"
    @State private var paymentProvider = ""
    @State private var paymentAmount = ""
    @State private var transferRecipient = ""
    @State private var transferAmount = ""
    @State private var cartCount = 0
    @State private var storeNotice = ""

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                header
                demoBanner
                content
            }
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 18)
            .padding(.top, 10)
            .padding(.bottom, 28)
        }
        .background(Color.white.ignoresSafeArea())
        .foregroundStyle(appearance.ink)
        .tint(appearance.accent)
        .accessibilityIdentifier("mock.page.\(service.rawValue)")
        .alert(alertTitle, isPresented: $showAlert) {
            Button("Понятно", role: .cancel) {}
        } message: {
            Text(alertMessage)
        }
        .sheet(isPresented: $showAccountEditor) {
            DemoAccountEditor(
                name: $accountName,
                lastFour: $cardLastFour,
                appearance: appearance,
                onClose: { showAccountEditor = false },
                onSave: {
                    showAccountEditor = false
                    showDemo("Счёт обновлён", "Изменения сохранены только в макете.")
                }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Button(action: onClose) {
                Image(systemName: "chevron.backward")
                    .font(.body.weight(.semibold))
                    .frame(width: 42, height: 42)
                    .background(appearance.softAccent, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Закрыть раздел")
            .accessibilityIdentifier("mock.close")

            VStack(alignment: .leading, spacing: 2) {
                Text(service.title)
                    .font(appearance.titleFont)
                    .lineLimit(1)
                Text(service.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(appearance.muted)
            }

            Spacer(minLength: 0)

            Image(systemName: service.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(appearance.accent)
                .frame(width: 44, height: 44)
                .background(appearance.softAccent, in: RoundedRectangle(cornerRadius: 14))
                .accessibilityHidden(true)
        }
    }

    private var demoBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "wand.and.stars")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(appearance.accent)
            Text("Интерактивный макет — операции не выполняются")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(appearance.muted)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 13)
        .frame(minHeight: 42)
        .background(appearance.softAccent.opacity(0.72), in: RoundedRectangle(cornerRadius: 14))
    }

    @ViewBuilder
    private var content: some View {
        switch service {
        case .store:
            storePage
        case .bank:
            bankPage
        case .payments:
            paymentsPage
        case .transfers:
            transfersPage
        case .help:
            helpPage
        }
    }

    private var bankPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            balanceCard

            HStack(spacing: 9) {
                actionButton("Пополнить", symbol: "plus", identifier: "mock.bank.topup") {
                    showDemo("Пополнение", "В демо-режиме деньги не списываются и не зачисляются.")
                }
                actionButton("Оплатить", symbol: "arrow.up.right", identifier: "mock.bank.pay") {
                    showDemo("Оплата", "Переходим к макету платежей — реальная карта не подключена.")
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                cardHeading("Ваш счёт", symbol: "creditcard")
                HStack(spacing: 12) {
                    Image(systemName: "creditcard.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                        .frame(width: 52, height: 52)
                        .background(appearance.accent, in: RoundedRectangle(cornerRadius: 15))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(accountName)
                            .font(.headline)
                        Text("QRArest •••• \(cardLastFour)")
                            .font(.subheadline.monospacedDigit())
                            .foregroundStyle(appearance.muted)
                    }
                    Spacer(minLength: 0)
                }

                Button("Изменить данные счёта", action: { showAccountEditor = true })
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(appearance.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(appearance.softAccent, in: RoundedRectangle(cornerRadius: 13))
                    .accessibilityIdentifier("mock.bank.edit")
            }
            .padding(15)
            .background(.white, in: RoundedRectangle(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(appearance.separator) }

            recentOperations
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Доступный баланс")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.82))
                Spacer()
                Image(systemName: "ellipsis")
                    .foregroundStyle(.white.opacity(0.72))
            }
            Text("0,21 ₸")
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            HStack {
                Label("Демо-счёт", systemImage: "checkmark.seal.fill")
                Spacer()
                Text("обновлено сейчас")
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(.white.opacity(0.8))
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            LinearGradient(
                colors: [appearance.accent, appearance.accent.opacity(0.72)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 24)
        )
    }

    private var recentOperations: some View {
        VStack(alignment: .leading, spacing: 11) {
            cardHeading("Последние операции", symbol: "clock.arrow.circlepath")
            demoRow("Пополнение счёта", detail: "Сегодня, 12:24", value: "+ 0,21 ₸", symbol: "arrow.down.left")
            Divider().overlay(appearance.separator)
            demoRow("Транспортный билет", detail: "Вчера, 18:40", value: "− 80 ₸", symbol: "tram.fill")
            Divider().overlay(appearance.separator)
            demoRow("Проверка карты", detail: "25 ноября", value: "0 ₸", symbol: "checkmark")
        }
        .padding(15)
        .background(.white, in: RoundedRectangle(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(appearance.separator) }
    }

    private var paymentsPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Выберите услугу")
                .font(.headline.weight(.bold))
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(["Мобильная связь", "Коммунальные", "Интернет", "Транспорт"], id: \.self) { item in
                    Button {
                        selectedPayment = item
                    } label: {
                        VStack(alignment: .leading, spacing: 9) {
                            Image(systemName: paymentSymbol(item))
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(selectedPayment == item ? .white : appearance.accent)
                            Text(item)
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(selectedPayment == item ? .white : appearance.ink)
                                .multilineTextAlignment(.leading)
                        }
                        .frame(maxWidth: .infinity, minHeight: 86, alignment: .leading)
                        .padding(13)
                        .background(selectedPayment == item ? appearance.accent : .white, in: RoundedRectangle(cornerRadius: 17))
                        .overlay { RoundedRectangle(cornerRadius: 17).strokeBorder(appearance.separator) }
                    }
                    .buttonStyle(.plain)
                }
            }

            VStack(alignment: .leading, spacing: 10) {
                fieldLabel("Получатель")
                TextField("Номер или лицевой счёт", text: $paymentProvider)
                    .mockInput(appearance: appearance)
                fieldLabel("Сумма")
                TextField("0 ₸", text: $paymentAmount)
                    .keyboardType(.decimalPad)
                    .mockInput(appearance: appearance)
            }
            .padding(15)
            .background(.white, in: RoundedRectangle(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(appearance.separator) }

            primaryButton("Оплатить в демо", symbol: "arrow.up.right", identifier: "mock.payment.submit") {
                showDemo("Платёж подготовлен", "Это только макет \(selectedPayment.lowercased()). Реальная отправка отключена.")
            }
        }
    }

    private var transfersPage: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("Перевод между своими счетами")
                    .font(.headline.weight(.bold))
                Text("Выберите получателя или введите реквизиты вручную")
                    .font(.subheadline)
                    .foregroundStyle(appearance.muted)
            }

            VStack(alignment: .leading, spacing: 10) {
                fieldLabel("Получатель")
                TextField("Имя или номер карты", text: $transferRecipient)
                    .mockInput(appearance: appearance)

                HStack(spacing: 8) {
                    recipientChip("Моя карта •••• 0427")
                    recipientChip("Накопления")
                }

                fieldLabel("Сумма перевода")
                TextField("0 ₸", text: $transferAmount)
                    .keyboardType(.decimalPad)
                    .mockInput(appearance: appearance)
            }
            .padding(15)
            .background(.white, in: RoundedRectangle(cornerRadius: 20))
            .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(appearance.separator) }

            primaryButton("Перевести в демо", symbol: "arrow.right", identifier: "mock.transfer.submit") {
                showDemo("Перевод подготовлен", "Переводы в макете не уходят и не меняют баланс.")
            }

            HStack(spacing: 9) {
                Image(systemName: "lock.fill")
                    .foregroundStyle(appearance.accent)
                Text("Никакие банковские данные не отправляются")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(appearance.muted)
                Spacer(minLength: 0)
            }
            .padding(13)
            .background(appearance.softAccent.opacity(0.65), in: RoundedRectangle(cornerRadius: 15))
        }
    }

    private var storePage: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Витрина для поездок")
                        .font(.headline.weight(.bold))
                    Text("Товары добавляются только в демо-корзину")
                        .font(.subheadline)
                        .foregroundStyle(appearance.muted)
                }
                Spacer()
                Label("\(cartCount)", systemImage: "cart.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(appearance.accent)
            }

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                productCard(
                    imageName: "MarketEarbuds",
                    title: "Беспроводные наушники",
                    price: "18 990 ₸"
                )
                productCard(
                    imageName: "MarketMug",
                    title: "Термокружка для поездок",
                    price: "7 490 ₸"
                )
            }

            if !storeNotice.isEmpty {
                Text(storeNotice)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(appearance.accent)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(10)
                    .background(appearance.softAccent, in: RoundedRectangle(cornerRadius: 13))
            }
        }
    }

    private var helpPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Чем помочь?")
                .font(.headline.weight(.bold))
            helpRow("Как создать QR-код", answer: "Откройте QR-генератор, заполните ссылку и подтвердите данные.")
            helpRow("Как открыть билет", answer: "Сохранённые билеты находятся в разделе «История чеков».")
            helpRow("Почему это демо", answer: "Банк, платежи и переводы здесь сделаны только для макета интерфейса.")
            Button {
                showDemo("Поддержка", "Чат поддержки недоступен в макете, но кнопка уже готова для подключения.")
            } label: {
                Label("Написать в поддержку", systemImage: "bubble.left.and.bubble.right.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(appearance.accent, in: RoundedRectangle(cornerRadius: 15))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("mock.help.contact")
        }
    }

    private func productCard(imageName: String, title: String, price: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(imageName)
                .resizable()
                .scaledToFill()
                .frame(height: 116)
                .clipShape(RoundedRectangle(cornerRadius: 15))
            Text(title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(2)
                .frame(height: 38, alignment: .topLeading)
            Text(price)
                .font(.headline.weight(.bold))
            Button("В корзину") {
                cartCount += 1
                storeNotice = "Товар добавлен в демо-корзину"
            }
            .font(.footnote.weight(.semibold))
            .foregroundStyle(appearance.accent)
            .frame(maxWidth: .infinity, minHeight: 36)
            .background(appearance.softAccent, in: RoundedRectangle(cornerRadius: 11))
        }
        .padding(9)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(appearance.separator) }
    }

    private func actionButton(_ title: String, symbol: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(appearance.accent)
                .frame(maxWidth: .infinity, minHeight: 46)
                .background(appearance.softAccent, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func primaryButton(_ title: String, symbol: String, identifier: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(appearance.accent, in: RoundedRectangle(cornerRadius: 15))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func cardHeading(_ title: String, symbol: String) -> some View {
        HStack {
            Text(title)
                .font(.headline.weight(.bold))
            Spacer()
            Image(systemName: symbol)
                .foregroundStyle(appearance.accent)
                .accessibilityHidden(true)
        }
    }

    private func demoRow(_ title: String, detail: String, value: String, symbol: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(appearance.accent)
                .frame(width: 34, height: 34)
                .background(appearance.softAccent, in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.subheadline.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(appearance.muted)
            }
            Spacer()
            Text(value).font(.subheadline.weight(.semibold))
        }
    }

    private func fieldLabel(_ label: String) -> some View {
        Text(label)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(appearance.muted)
    }

    private func recipientChip(_ title: String) -> some View {
        Button(title) {
            transferRecipient = title
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(appearance.accent)
        .padding(.horizontal, 10)
        .frame(minHeight: 34)
        .background(appearance.softAccent, in: Capsule())
        .buttonStyle(.plain)
    }

    private func helpRow(_ question: String, answer: String) -> some View {
        Button {
            showDemo(question, answer)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "questionmark.circle")
                    .foregroundStyle(appearance.accent)
                Text(question)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(appearance.ink)
                    .multilineTextAlignment(.leading)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(appearance.muted)
            }
            .padding(14)
            .background(.white, in: RoundedRectangle(cornerRadius: 17))
            .overlay { RoundedRectangle(cornerRadius: 17).strokeBorder(appearance.separator) }
        }
        .buttonStyle(.plain)
    }

    private func paymentSymbol(_ title: String) -> String {
        switch title {
        case "Мобильная связь": return "phone.fill"
        case "Коммунальные": return "house.fill"
        case "Интернет": return "wifi"
        default: return "tram.fill"
        }
    }

    private func showDemo(_ title: String, _ message: String) {
        alertTitle = title
        alertMessage = message
        showAlert = true
    }
}

private struct DemoAccountEditor: View {
    @Binding var name: String
    @Binding var lastFour: String
    let appearance: MenuAppearance
    let onClose: () -> Void
    let onSave: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack {
                Text("Настроить счёт")
                    .font(.title3.bold())
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.subheadline.weight(.semibold))
                        .frame(width: 38, height: 38)
                        .background(appearance.softAccent, in: Circle())
                }
                .buttonStyle(.plain)
            }

            Text("Изменения работают только внутри макета")
                .font(.subheadline)
                .foregroundStyle(appearance.muted)

            TextField("Название счёта", text: $name)
                .mockInput(appearance: appearance)

            TextField("Последние 4 цифры карты", text: $lastFour)
                .keyboardType(.numberPad)
                .mockInput(appearance: appearance)

            Button("Сохранить изменения", action: onSave)
                .font(.headline.weight(.semibold))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(appearance.accent, in: RoundedRectangle(cornerRadius: 15))
                .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.white.ignoresSafeArea())
    }
}

private extension View {
    func mockInput(appearance: MenuAppearance) -> some View {
        self
            .padding(.horizontal, 12)
            .frame(minHeight: 48)
            .background(appearance.input, in: RoundedRectangle(cornerRadius: 13))
            .overlay { RoundedRectangle(cornerRadius: 13).strokeBorder(appearance.separator) }
    }
}
