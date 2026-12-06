import SwiftUI

enum BlueAppearance {
    static let accent = Color(hex: "1643BA")
    static let navy = Color(hex: "122863")
    static let canvas = Color.white
    static let ink = Color(hex: "15244D")
    static let muted = Color(hex: "4A5A78")
    static let line = Color(hex: "D7E1F5")
}

struct AppearanceMark: View {
    let imageName: String
    let onSwitch: () -> Void

    var body: some View {
        Image(imageName)
            .resizable()
            .scaledToFit()
            .frame(width: 44, height: 44)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .contentShape(Rectangle())
            .highPriorityGesture(
                LongPressGesture(minimumDuration: 0.7, maximumDistance: 22)
                    .onEnded { _ in onSwitch() }
            )
            .accessibilityLabel("Значок QRArest")
            .accessibilityIdentifier("appearance.toggle")
            .accessibilityAction(named: Text("Сменить оформление"), onSwitch)
    }
}

struct BlueStartScreen: View {
    let onScan: () -> Void
    let onServices: () -> Void
    let onHistory: () -> Void
    let onSwitchAppearance: () -> Void
    let onMockService: (MockService) -> Void

    var body: some View {
        MarketHomeScreen(
            style: .blue,
            onScan: onScan,
            onServices: onServices,
            onHistory: onHistory,
            onSwitchAppearance: onSwitchAppearance,
            onMockService: onMockService
        )
    }
}

private struct BlueTabLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 5) {
            configuration.icon.font(.system(size: 20, weight: .semibold))
            configuration.title.font(.caption.weight(.semibold))
        }
        .padding(.bottom, 7)
    }
}

struct BlueReceiptView: View {
    let ticket: SavedItem
    let image: UIImage
    let onClose: () -> Void
    let onPrint: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var qrExpanded = false

    private let accentText = Color(hex: "B1F3EA")
    private let secondaryText = Color(hex: "DFE8FF")

    private var route: String {
        let title = ticket.title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return "Не указан" }
        return title.allSatisfy(\.isNumber) ? "№ \(title)" : title
    }

    private var transport: String {
        let number = ticket.caption.trimmingCharacters(in: .whitespacesAndNewlines)
        return number.isEmpty ? "Не указан" : number.uppercased()
    }

    private var creation: (day: String, time: String)? {
        guard let date = ticket.date else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "dd.MM.yyyy"
        let day = formatter.string(from: date)
        formatter.dateFormat = "HH:mm"
        return (day, formatter.string(from: date))
    }

    var body: some View {
        GeometryReader { proxy in
            let paperWidth = max(0, min(proxy.size.width - 36, 450))
            let qrWidth = max(0, min(paperWidth - 32, 380))
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 14) {
                        header
                        qrPanel(side: qrExpanded ? qrWidth : min(qrWidth * 0.92, 300))
                        routeLabel
                    }
                    .padding(16)
                    .padding(.bottom, 6)
                    .frame(maxWidth: .infinity)
                    .background(
                        LinearGradient(
                            colors: [BlueAppearance.accent, BlueAppearance.navy],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        in: TicketPaper(notchAtTop: false)
                    )

                    VStack(spacing: 14) {
                        details
                        actions
                    }
                    .padding(16)
                    .padding(.top, 6)
                    .frame(maxWidth: .infinity)
                    .background(BlueAppearance.navy, in: TicketPaper(notchAtTop: true))
                    .overlay(alignment: .top) { perforation }
                }
                .foregroundStyle(.white)
                .frame(width: paperWidth)
                .compositingGroup()
                .shadow(color: .black.opacity(0.24), radius: 14, y: 6)
                .padding(.horizontal, 18)
                .padding(.vertical, 16)
                .frame(minHeight: proxy.size.height)
                .frame(maxWidth: .infinity)
            }
            .background {
                Color.black.opacity(0.48)
                    .ignoresSafeArea()
                    .onTapGesture(perform: onClose)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityAction(.escape, onClose)
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Чек QRArest")
                    .font(.title3.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("Демо-билет")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(accentText)
            }
            Spacer(minLength: 0)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.14), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Закрыть чек")
        }
    }

    private func qrPanel(side: CGFloat) -> some View {
        Image(uiImage: image)
            .interpolation(.none)
            .resizable()
            .scaledToFit()
            .frame(width: side * 0.8, height: side * 0.8)
            .frame(width: side, height: side)
            .background(.white, in: RoundedRectangle(cornerRadius: 20))
            .onTapGesture { qrExpanded.toggle() }
            .accessibilityAction(named: Text(qrExpanded ? "Уменьшить QR-код" : "Увеличить QR-код")) {
                qrExpanded.toggle()
            }
            .accessibilityLabel("QR-код билета")
            .accessibilityIdentifier("ticket.qr")
    }

    private var routeLabel: some View {
        VStack(spacing: 3) {
            Text("Маршрут")
                .font(.subheadline)
                .foregroundStyle(accentText)
            Text(route)
                .font(.largeTitle.bold())
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private var perforation: some View {
        GeometryReader { proxy in
            Path { path in
                path.move(to: CGPoint(x: 0, y: 0.5))
                path.addLine(to: CGPoint(x: proxy.size.width, y: 0.5))
            }
            .stroke(.white.opacity(0.42), style: StrokeStyle(lineWidth: 1, lineCap: .round, dash: [4, 6]))
        }
        .frame(height: 1)
        .padding(.horizontal, TicketPaper.notchDepth + 6)
        .offset(y: -0.5)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var detailLayout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 8))
    }

    private var details: some View {
        VStack(spacing: 8) {
            if let creation {
                detailLayout {
                    detail("Дата создания", value: creation.day)
                    detail("Время", value: creation.time)
                }
            } else {
                detail("Дата создания", value: "Не сохранена")
            }
            detail("Сумма в чеке", value: "\(receiptAmountTenge) ₸")
            detail("Номер транспорта", value: transport)
        }
    }

    private func detail(_ label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundStyle(secondaryText)
            Text(value)
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .textSelection(.enabled)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    private var actions: some View {
        detailLayout {
            Button(action: onPrint) {
                actionLabel("Квитанция", systemImage: "receipt")
            }
            ShareLink(
                item: Image(uiImage: image),
                preview: SharePreview(ticket.caption.isEmpty ? "QR-код" : transport, image: Image(uiImage: image))
            ) {
                actionLabel("Поделиться", systemImage: "square.and.arrow.up")
            }
        }
        .buttonStyle(.plain)
    }

    private func actionLabel(_ title: LocalizedStringKey, systemImage: String) -> some View {
        Label(title, systemImage: systemImage)
            .font(.footnote.weight(.semibold))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, 8)
            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))
    }
}

private struct TicketPaper: Shape {
    static let notchDepth: CGFloat = 13
    let notchAtTop: Bool

    func path(in rect: CGRect) -> Path {
        guard !rect.isEmpty else { return Path() }
        let corner = min(26, rect.width / 2, rect.height / 2)
        let notch = min(Self.notchDepth, rect.width / 2, rect.height / 2)
        let left = rect.minX
        let right = rect.maxX
        let top = rect.minY
        let bottom = rect.maxY

        var path = Path()
        path.move(to: CGPoint(x: left + corner, y: top))
        path.addLine(to: CGPoint(x: right - corner, y: top))
        path.addQuadCurve(to: CGPoint(x: right, y: top + corner), control: CGPoint(x: right, y: top))
        path.addLine(to: CGPoint(x: right, y: bottom - notch))
        path.addRelativeArc(
            center: CGPoint(x: right, y: bottom),
            radius: notch,
            startAngle: .degrees(-90),
            delta: .degrees(-90)
        )
        path.addLine(to: CGPoint(x: left + notch, y: bottom))
        path.addRelativeArc(
            center: CGPoint(x: left, y: bottom),
            radius: notch,
            startAngle: .degrees(0),
            delta: .degrees(-90)
        )
        path.addLine(to: CGPoint(x: left, y: top + corner))
        path.addQuadCurve(to: CGPoint(x: left + corner, y: top), control: CGPoint(x: left, y: top))
        path.closeSubpath()

        if notchAtTop {
            let flip = CGAffineTransform(translationX: 0, y: top + bottom).scaledBy(x: 1, y: -1)
            return path.applying(flip)
        }
        return path
    }
}
