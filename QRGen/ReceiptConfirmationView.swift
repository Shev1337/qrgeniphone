import SwiftUI

struct ReceiptDraft: Identifiable {
    let ticket: SavedItem
    let image: UIImage?
    let candidates: [String]
    let opensReceipt: Bool

    var id: UUID { ticket.id }

    init(ticket: SavedItem, candidates: [String] = [], opensReceipt: Bool = true) {
        self.ticket = ticket
        self.candidates = candidates
        self.opensReceipt = opensReceipt
        let qr = makeQR(from: ticket.payload)
        image = qr.cgImage == nil ? nil : qr
    }
}

private enum ReceiptConfirmationStep {
    case details
    case final
}

struct ReceiptConfirmationView: View {
    static let compactDetent = PresentationDetent.fraction(0.74)

    let draft: ReceiptDraft
    let onCancel: () -> Void
    let onRescan: (() -> Void)?
    let onConfirm: (SavedItem, UIImage) -> Void

    @AppStorage("usesClassicAppearance") private var usesClassicAppearance = false
    @State private var number: String
    @State private var title: String
    @State private var step: ReceiptConfirmationStep = .details
    @State private var didConfirm = false

    init(
        draft: ReceiptDraft,
        onCancel: @escaping () -> Void,
        onRescan: (() -> Void)? = nil,
        onConfirm: @escaping (SavedItem, UIImage) -> Void
    ) {
        self.draft = draft
        self.onCancel = onCancel
        self.onRescan = onRescan
        self.onConfirm = onConfirm
        _number = State(initialValue: draft.ticket.caption)
        _title = State(initialValue: draft.ticket.title)
    }

    private var appearance: MenuAppearance {
        usesClassicAppearance ? .classic : .blue
    }

    private var normalizedNumber: String? {
        normalizeBusNumber(number)
    }

    private var canContinue: Bool {
        draft.image != nil && (!draft.ticket.fromScan || normalizedNumber != nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            stepIndicator

            ScrollView {
                Group {
                    if step == .details {
                        detailsStep
                    } else {
                        finalStep
                    }
                }
                .frame(maxWidth: 500)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { actions }
        .foregroundStyle(appearance.ink)
        .background { appearance.canvas.ignoresSafeArea() }
        .tint(appearance.accent)
    }

    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(step == .details ? "Проверьте данные" : "Подтвердите чек")
                    .font(.system(.title2, design: usesClassicAppearance ? .serif : .default, weight: .semibold))
                    .accessibilityAddTraits(.isHeader)

                Text(step == .details ? "Шаг 1 из 2" : "Шаг 2 из 2")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(appearance.muted)
            }

            Spacer(minLength: 0)

            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.subheadline.weight(.semibold))
                    .frame(width: 40, height: 40)
                    .background(appearance.softAccent, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Отменить создание чека")
            .accessibilityIdentifier("receipt.review.cancel")
        }
        .padding(.horizontal, 20)
        .padding(.top, 13)
        .padding(.bottom, 7)
    }

    private var stepIndicator: some View {
        HStack(spacing: 6) {
            Capsule()
                .fill(appearance.accent)
                .frame(maxWidth: .infinity)
            Capsule()
                .fill(step == .final ? appearance.accent : appearance.separator)
                .frame(maxWidth: .infinity)
        }
        .frame(height: 5)
        .padding(.horizontal, 20)
        .padding(.bottom, 3)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(step == .details ? "Шаг 1 из 2" : "Шаг 2 из 2")
    }

    private var detailsStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Сверьте QR и номер транспорта")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(appearance.muted)

            payloadCard
            inputCard
        }
    }

    private var payloadCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "qrcode")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(appearance.accent)
                .frame(width: 46, height: 46)
                .background(appearance.softAccent, in: RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 4) {
                Text("Данные QR-кода")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(appearance.muted)
                Text(draft.ticket.payload)
                    .font(.footnote)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .textSelection(.enabled)
                    .accessibilityIdentifier("receipt.review.payload")
            }

            Spacer(minLength: 0)
        }
        .padding(13)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(appearance.separator) }
    }

    private var inputCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Сумма в чеке")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(appearance.muted)
                Spacer()
                Text("\(receiptAmountTenge) ₸")
                    .font(.headline.monospacedDigit().weight(.semibold))
            }

            Divider().overlay(appearance.separator)

            Text("Номер автобуса")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(appearance.muted)

            TextField("837AY04", text: $number)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .font(.headline.monospacedDigit())
                .padding(.horizontal, 12)
                .frame(minHeight: 46)
                .background(appearance.input, in: RoundedRectangle(cornerRadius: 13))
                .accessibilityLabel("Номер автобуса")
                .accessibilityIdentifier("receipt.review.number")

            if draft.ticket.fromScan && normalizedNumber == nil {
                Text("Введите номер в формате 837AY04.")
                    .font(.footnote)
                    .foregroundStyle(Brand.error)
            }

            if !draft.candidates.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(draft.candidates, id: \.self) { candidate in
                            let selected = normalizedNumber == candidate.uppercased()
                            Button {
                                number = candidate.uppercased()
                            } label: {
                                Text(candidate)
                                    .font(.footnote.weight(.semibold))
                                    .padding(.horizontal, 12)
                                    .frame(minHeight: 40)
                                    .foregroundStyle(selected ? Color.white : appearance.accent)
                                    .background(selected ? appearance.accent : appearance.softAccent, in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                        }
                    }
                }
            }

            Text("Текст на чеке")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(appearance.muted)

            TextField("Необязательно", text: $title)
                .padding(.horizontal, 12)
                .frame(minHeight: 46)
                .background(appearance.input, in: RoundedRectangle(cornerRadius: 13))
        }
        .padding(14)
        .background(.white, in: RoundedRectangle(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(appearance.separator) }
    }

    private var finalStep: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("QR-код готов")
                    .font(.headline.weight(.bold))
                Text("Проверьте итоговые данные перед сохранением")
                    .font(.subheadline)
                    .foregroundStyle(appearance.muted)
            }

            if let image = draft.image {
                VStack(spacing: 10) {
                    Image(uiImage: image)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 174, height: 174)
                        .padding(12)
                        .background(.white, in: RoundedRectangle(cornerRadius: 22))
                        .accessibilityLabel("QR-код на чеке")
                        .accessibilityIdentifier("receipt.review.preview")

                    Text("Покажите этот код контролёру")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(appearance.muted)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(appearance.softAccent.opacity(0.65), in: RoundedRectangle(cornerRadius: 20))
            } else {
                Text("Эти данные не помещаются в QR-код чека.")
                    .font(.footnote)
                    .foregroundStyle(Brand.error)
            }

            HStack(spacing: 10) {
                summaryCell(title: "Автобус", value: normalizedNumber ?? number.uppercased())
                summaryCell(title: "Сумма", value: "\(receiptAmountTenge) ₸")
            }

            if !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                HStack(spacing: 8) {
                    Image(systemName: "text.quote")
                        .foregroundStyle(appearance.accent)
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .lineLimit(2)
                    Spacer(minLength: 0)
                }
                .padding(12)
                .background(.white, in: RoundedRectangle(cornerRadius: 16))
                .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(appearance.separator) }
            }
        }
    }

    private func summaryCell(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundStyle(appearance.muted)
            Text(value)
                .font(.subheadline.monospacedDigit().weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.white, in: RoundedRectangle(cornerRadius: 16))
        .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(appearance.separator) }
    }

    private var actions: some View {
        VStack(spacing: 8) {
            if step == .details {
                Button(action: goNext) {
                    actionLabel("Далее", enabled: canContinue)
                }
                .buttonStyle(.plain)
                .disabled(!canContinue)
                .accessibilityIdentifier("receipt.review.next")
            } else {
                HStack(spacing: 8) {
                    Button(action: goBack) {
                        Text("Назад")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(appearance.accent)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(appearance.softAccent, in: RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("receipt.review.back")

                    Button(action: confirm) {
                        actionLabel(draft.opensReceipt ? "Создать чек" : "Сохранить", enabled: canContinue && !didConfirm)
                    }
                    .buttonStyle(.plain)
                    .disabled(!canContinue || didConfirm)
                    .accessibilityIdentifier("receipt.review.confirm")
                }

                if let onRescan {
                    Button("Пересканировать", action: onRescan)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(appearance.accent)
                        .frame(minHeight: 34)
                        .accessibilityIdentifier("receipt.review.rescan")
                }
            }
        }
        .frame(maxWidth: 500)
        .padding(.horizontal, 20)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity)
        .background(appearance.canvas)
        .overlay(alignment: .top) { Divider().overlay(appearance.separator) }
    }

    private func actionLabel(_ text: String, enabled: Bool) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(enabled ? Color.white : appearance.muted)
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(enabled ? appearance.accent : appearance.softAccent, in: RoundedRectangle(cornerRadius: 14))
    }

    private func goNext() {
        guard canContinue else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            step = .final
        }
    }

    private func goBack() {
        withAnimation(.easeInOut(duration: 0.2)) {
            step = .details
        }
    }

    private func confirm() {
        guard !didConfirm, let image = draft.image else { return }
        let formatted = normalizedNumber
        guard !draft.ticket.fromScan || formatted != nil else { return }

        didConfirm = true
        var ticket = draft.ticket
        ticket.caption = formatted ?? number.uppercased()
        ticket.title = title
        ticket.date = Date()
        onConfirm(ticket, image)
    }
}
