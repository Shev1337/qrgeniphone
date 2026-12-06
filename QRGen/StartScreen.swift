import SwiftUI

struct MarketHomeStyle {
    let canvas: Color
    let search: Color
    let accent: Color
    let accentDark: Color
    let softAccent: Color
    let ink: Color
    let muted: Color
    let line: Color
    let promoStart: Color
    let promoEnd: Color
    let logoName: String

    static let classic = MarketHomeStyle(
        canvas: Color.white,
        search: Color(hex: "F7EEF0"),
        accent: Brand.coral,
        accentDark: Brand.burgundy,
        softAccent: Brand.blush,
        ink: Brand.ink,
        muted: Brand.muted,
        line: Brand.line,
        promoStart: Color(hex: "D92755"),
        promoEnd: Color(hex: "FF916D"),
        logoName: "AppBrandMark"
    )

    static let blue = MarketHomeStyle(
        canvas: Color.white,
        search: Color(hex: "EAF0FC"),
        accent: BlueAppearance.accent,
        accentDark: BlueAppearance.navy,
        softAccent: Color(hex: "E4ECFF"),
        ink: BlueAppearance.ink,
        muted: BlueAppearance.muted,
        line: BlueAppearance.line,
        promoStart: Color(hex: "173FB6"),
        promoEnd: Color(hex: "5E8BFF"),
        logoName: "AppBrandBlue"
    )
}

struct StartScreen: View {
    let onScan: () -> Void
    let onServices: () -> Void
    let onHistory: () -> Void
    let onSwitchAppearance: () -> Void
    let onMockService: (MockService) -> Void

    var body: some View {
        MarketHomeScreen(
            style: .classic,
            onScan: onScan,
            onServices: onServices,
            onHistory: onHistory,
            onSwitchAppearance: onSwitchAppearance,
            onMockService: onMockService
        )
    }
}

struct MarketHomeScreen: View {
    let style: MarketHomeStyle
    let onScan: () -> Void
    let onServices: () -> Void
    let onHistory: () -> Void
    let onSwitchAppearance: () -> Void
    let onMockService: (MockService) -> Void

    private var serviceItems: [(title: String, symbol: String)] {
        [
            (style.logoName == "AppBrandBlue" ? "Витрина" : "Магазины", "bag.fill"),
            ("Мой банк", "creditcard.fill"),
            ("Платежи", "receipt.fill"),
            ("Переводы", "arrow.left.arrow.right"),
            ("QR-генератор", "qrcode"),
            ("История чеков", "clock.fill"),
            ("Билеты", "ticket.fill"),
            ("Помощь", "questionmark.circle.fill")
        ]
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 20) {
                header
                searchBar
                promoCard
                services
                marketplaceLots
                quickActions
                offers
            }
            .frame(maxWidth: 600)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { navigationBar }
        .background { style.canvas.ignoresSafeArea() }
    }

    private var header: some View {
        HStack(spacing: 11) {
            AppearanceMark(imageName: style.logoName, onSwitch: onSwitchAppearance)

            VStack(alignment: .leading, spacing: 1) {
                Text("QRArest")
                    .font(.headline.bold())
                    .foregroundStyle(style.ink)
                Text("Транспорт и QR рядом")
                    .font(.caption)
                    .foregroundStyle(style.muted)
            }

            Spacer(minLength: 8)

            Button(action: onHistory) {
                Image(systemName: "bell")
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(style.ink)
                    .frame(width: 42, height: 42)
                    .background(.white, in: Circle())
                    .overlay { Circle().strokeBorder(style.line) }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("История чеков")
            .accessibilityIdentifier("history.shortcut")
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(style.muted)
                .accessibilityHidden(true)

            Text("Поиск по QRArest")
                .font(.subheadline)
                .foregroundStyle(style.muted)

            Spacer(minLength: 4)

            Button(action: onScan) {
                Image(systemName: "qrcode.viewfinder")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(style.ink)
                    .frame(width: 34, height: 34)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Сканировать QR-код")
            .accessibilityIdentifier("scan.preview")
        }
        .padding(.horizontal, 14)
        .frame(minHeight: 52)
        .background(style.search, in: RoundedRectangle(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(style.line.opacity(0.7)) }
        .accessibilityElement(children: .contain)
    }

    private var promoCard: some View {
        Button(action: onScan) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("QR и чеки")
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                        .accessibilityAddTraits(.isHeader)

                    Text("Сканируйте транспорт\nи храните билеты в одном месте")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.9))
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                promoArtwork
            }
            .padding(.horizontal, 17)
            .padding(.vertical, 17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(
                    colors: [style.promoStart, style.promoEnd],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 24)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 24)
                    .strokeBorder(.white.opacity(0.16))
            }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("scan.promo")
    }

    private var promoArtwork: some View {
        ZStack {
            Circle()
                .fill(.white.opacity(0.14))
                .frame(width: 92, height: 92)
                .offset(x: 14, y: -18)

            RoundedRectangle(cornerRadius: 17)
                .fill(.white.opacity(0.16))
                .frame(width: 66, height: 80)
                .rotationEffect(.degrees(7))

            Image(systemName: "qrcode.viewfinder")
                .font(.system(size: 36, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 64, height: 64)
                .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 18))
        }
        .frame(width: 92, height: 94)
        .accessibilityHidden(true)
    }

    private var services: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Сервисы", actionTitle: "Все") { onServices() }

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4),
                spacing: 18
            ) {
                ForEach(serviceItems.indices, id: \.self) { index in
                    let item = serviceItems[index]
                    switch index {
                    case 0:
                        serviceTile(item.title, symbol: item.symbol, action: { onMockService(.store) }, identifier: "services.open.store")
                    case 1:
                        serviceTile(item.title, symbol: item.symbol, action: { onMockService(.bank) }, identifier: "services.open.bank")
                    case 2:
                        serviceTile(item.title, symbol: item.symbol, action: { onMockService(.payments) }, identifier: "services.open.payments")
                    case 3:
                        serviceTile(item.title, symbol: item.symbol, action: { onMockService(.transfers) }, identifier: "services.open.transfers")
                    case 4:
                        serviceTile(
                            item.title,
                            symbol: item.symbol,
                            action: onServices,
                            identifier: style.logoName == "AppBrandBlue" ? "services.open.manual" : "services.open.manual.classic"
                        )
                    case 5:
                        serviceTile(item.title, symbol: item.symbol, action: onHistory, identifier: "history.open.home")
                    case 6:
                        serviceTile(item.title, symbol: item.symbol, action: onHistory, identifier: "history.open.tickets")
                    case 7:
                        serviceTile(item.title, symbol: item.symbol, action: { onMockService(.help) }, identifier: "services.open.help")
                    default:
                        serviceTile(item.title, symbol: item.symbol)
                    }
                }
            }
        }
    }

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("Быстрый доступ")
                .font(.headline.weight(.bold))
                .foregroundStyle(style.ink)
                .accessibilityAddTraits(.isHeader)

            HStack(spacing: 10) {
                quickCard(
                    title: "Создать QR",
                    subtitle: "Ручной ввод",
                    symbol: "plus.viewfinder",
                    action: onServices,
                    identifier: "quick.create"
                )
                quickCard(
                    title: "Мои билеты",
                    subtitle: "История поездок",
                    symbol: "ticket.fill",
                    action: onHistory,
                    identifier: "quick.tickets"
                )
            }
        }
    }

    private var marketplaceLots: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .firstTextBaseline) {
                Text("Популярное")
                    .font(.headline.weight(.bold))
                    .foregroundStyle(style.ink)
                    .accessibilityAddTraits(.isHeader)

                Spacer(minLength: 8)

                Text("Маркет")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(style.accent)
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    marketplaceCard(
                        imageName: "MarketEarbuds",
                        badge: "3% бонусов",
                        title: "Беспроводные наушники",
                        price: "18 990 ₸",
                        oldPrice: "24 990 ₸"
                    )
                    marketplaceCard(
                        imageName: "MarketMug",
                        badge: "−20%",
                        title: "Термокружка для поездок",
                        price: "7 490 ₸",
                        oldPrice: "9 360 ₸"
                    )
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var offers: some View {
        VStack(alignment: .leading, spacing: 11) {
            Text("Предложения")
                .font(.headline.weight(.bold))
                .foregroundStyle(style.ink)
                .accessibilityAddTraits(.isHeader)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    offerCard(
                        title: "Оплачивайте\nпроезд быстрее",
                        subtitle: "QR всегда под рукой",
                        colors: [style.promoStart, style.promoEnd],
                        symbol: "tram.fill"
                    )
                    offerCard(
                        title: "Сохраняйте\nисторию поездок",
                        subtitle: "Не потеряйте билет",
                        colors: [Color(hex: "7B4FE0"), Color(hex: "B58CFF")],
                        symbol: "clock.arrow.circlepath"
                    )
                    offerCard(
                        title: "Проверяйте\nмаршрут",
                        subtitle: "Удобно и понятно",
                        colors: [Color(hex: "0F9D88"), Color(hex: "6AD7B8")],
                        symbol: "map.fill"
                    )
                }
                .padding(.vertical, 2)
            }
        }
    }

    private var navigationBar: some View {
        HStack(alignment: .bottom, spacing: 0) {
            navTab("Главная", symbol: "house.fill", tint: style.accent, selected: true)

            Button(action: onScan) {
                VStack(spacing: 3) {
                    Image(systemName: "qrcode.viewfinder")
                        .font(.system(size: 24, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 58, height: 58)
                        .background(style.accent, in: Circle())
                        .shadow(color: style.accent.opacity(0.28), radius: 9, y: 4)
                    Text("QR")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(style.accent)
                }
                .frame(maxWidth: .infinity, minHeight: 64)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Сканировать QR-код")
            .accessibilityIdentifier("scan.open")

            Button(action: onHistory) {
                navTab("Билеты", symbol: "ticket.fill", tint: style.muted)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("history.nav")

            Button(action: onServices) {
                navTab("Сервисы", symbol: "line.3.horizontal", tint: style.muted)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("services.open")
        }
        .frame(maxWidth: 600)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 10)
        .padding(.top, 7)
        .padding(.bottom, 5)
        .background { Color.white.ignoresSafeArea(edges: .bottom) }
        .overlay(alignment: .top) { Divider().overlay(style.line) }
    }

    private func navTab(_ title: String, symbol: String, tint: Color, selected: Bool = false) -> some View {
        VStack(spacing: 3) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .semibold))
                .frame(height: 28)
            Text(title)
                .font(.caption2.weight(.semibold))
        }
        .foregroundStyle(tint)
        .frame(maxWidth: .infinity, minHeight: 57)
        .background(selected ? style.softAccent.opacity(0.6) : .clear, in: RoundedRectangle(cornerRadius: 15))
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private func serviceTile(
        _ title: String,
        symbol: String,
        action: (() -> Void)? = nil,
        identifier: String? = nil
    ) -> some View {
        let content = VStack(spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(style.accent)
                .frame(width: 45, height: 45)
                .background(style.softAccent, in: RoundedRectangle(cornerRadius: 14))
                .overlay { RoundedRectangle(cornerRadius: 14).strokeBorder(style.accent.opacity(0.08)) }
                .accessibilityHidden(true)

            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(style.ink)
                .lineLimit(2)
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, minHeight: 30)
        }
        .frame(maxWidth: .infinity, minHeight: 84)
        .contentShape(Rectangle())

        if let action {
            Button(action: action) { content }
                .buttonStyle(.plain)
                .accessibilityIdentifier(identifier ?? "service.\(title)")
        } else {
            content
        }
    }

    private func quickCard(
        title: String,
        subtitle: String,
        symbol: String,
        action: @escaping () -> Void,
        identifier: String
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 19, weight: .semibold))
                    .foregroundStyle(style.accent)
                    .frame(width: 40, height: 40)
                    .background(style.softAccent, in: RoundedRectangle(cornerRadius: 13))

                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.subheadline.weight(.semibold))
                    Text(subtitle).font(.caption).foregroundStyle(style.muted)
                }
                .foregroundStyle(style.ink)

                Spacer(minLength: 0)
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 17))
            .overlay { RoundedRectangle(cornerRadius: 17).strokeBorder(style.line) }
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private func marketplaceCard(
        imageName: String,
        badge: String,
        title: String,
        price: String,
        oldPrice: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topLeading) {
                Image(imageName)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 174, height: 116)
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                Text(badge)
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 5)
                    .background(style.accent, in: Capsule())
                    .padding(8)
            }

            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(style.ink)
                .lineLimit(2)
                .frame(height: 38, alignment: .topLeading)

            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(price)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(style.ink)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(style.accent)
            }

            Text(oldPrice)
                .font(.caption)
                .strikethrough()
                .foregroundStyle(style.muted)
        }
        .padding(10)
        .frame(width: 194, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(style.line) }
    }

    private func offerCard(title: String, subtitle: String, colors: [Color], symbol: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Image(systemName: symbol)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(.white)
                Spacer()
                Image(systemName: "arrow.up.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.8))
            }

            Spacer(minLength: 0)

            Text(title)
                .font(.headline.weight(.bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)

            Text(subtitle)
                .font(.caption)
                .foregroundStyle(.white.opacity(0.86))
        }
        .padding(14)
        .frame(width: 204, height: 150, alignment: .topLeading)
        .background(
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 21)
        )
    }

    private func sectionTitle(_ title: String, actionTitle: String, action: @escaping () -> Void) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.headline.weight(.bold))
                .foregroundStyle(style.ink)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            Button(actionTitle, action: action)
                .font(.caption.weight(.semibold))
                .foregroundStyle(style.accent)
                .buttonStyle(.plain)
        }
    }
}
