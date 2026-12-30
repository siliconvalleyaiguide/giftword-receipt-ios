import SwiftUI
import UIKit

struct ContentView: View {
    // Receiver profile. Stored on this device only, never sent anywhere.
    @AppStorage("receiverLegalName") private var receiverLegalName = ""
    @AppStorage("receiverEmail") private var receiverEmail = ""
    @AppStorage("receiverAddress") private var receiverAddress = ""
    @AppStorage("receiverInformation") private var receiverInformation = ""

    @StateObject private var store = Store()

    // Amount first, then the choice, then donor details.
    @State private var amount = ""
    @State private var choice: GiftChoice = .promise
    @State private var deadline = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()

    @State private var donorLegalName = ""
    @State private var donorEmail = ""
    @State private var donorAddress = ""
    @State private var donorPhone = ""
    @State private var paymentMethod: PaymentMethod = .bankTransfer
    @State private var purpose: GiftPurpose = .unrestricted
    @State private var purposeDetail = ""

    @State private var signatureType: SignatureType = .pen
    @State private var signatureLines: [[CGPoint]] = []
    @State private var typedSignature = ""
    @State private var understoodNoGoodsOrServices = false

    @State private var current: GiftReceipt?
    @State private var currentPDFURL: URL?
    @State private var showValidation = false

    private var amountValue: Double { Double(amount.replacingOccurrences(of: ",", with: "")) ?? 0 }
    private var amountIsOverTop: Bool { amountValue > 19000 }
    private var donorAddressRequired: Bool { amountValue >= 250 && !amountIsOverTop }
    private var hasPenSignature: Bool { signatureLines.contains { !$0.isEmpty } }
    private var hasSignature: Bool {
        signatureType == .pen
            ? hasPenSignature
            : !typedSignature.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var problems: [String] {
        var list: [String] = []
        if receiverLegalName.trimmed.isEmpty { list.append("Receiver legal name is required.") }
        if !receiverEmail.isValidEmail { list.append("Receiver email is required and must look like an email address.") }
        if receiverAddress.trimmed.isEmpty { list.append("Receiver address is required.") }
        if amountValue <= 0 { list.append("Enter the gift amount first.") }
        if amountIsOverTop {
            list.append("Stop: over 19,000 United States dollars. The top in this application is 19,000 United States dollars per donor, per receiver, per year for 2026. Above that needs tax advice and Internal Revenue Service Form 709 outside this application.")
        }
        if donorLegalName.trimmed.isEmpty { list.append("Donor legal name is required.") }
        if !donorEmail.isValidEmail { list.append("Donor email is required and must look like an email address.") }
        if donorAddressRequired && donorAddress.trimmed.isEmpty {
            list.append("Donor address is required for gifts of 250 United States dollars or more.")
        }
        if purpose == .other && purposeDetail.trimmed.isEmpty {
            list.append("Write the purpose detail for the other lawful gift purpose.")
        }
        if !hasSignature { list.append("Donor signature is required.") }
        if !understoodNoGoodsOrServices {
            list.append("Confirm the no goods or services statement before creating the receipt.")
        }
        return list
    }

    // Hidden screenshot mode: launch with "-screenshotSection <name>" to show
    // one clean section with example data, for App Store screenshots.
    private var screenshotSection: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let index = args.firstIndex(of: "-screenshotSection"),
              index + 1 < args.count else { return nil }
        return args[index + 1]
    }

    var body: some View {
        if let section = screenshotSection {
            screenshotBody(section)
        } else {
            mainBody
        }
    }

    private func screenshotBody(_ section: String) -> some View {
        NavigationStack {
            Form {
                switch section {
                case "intro": introductionSection
                case "profile":
                    profileSection
                    amountSection
                case "amount": amountSection
                case "donor": donorSection
                case "purpose": purposeSection
                case "signature": signatureSection
                case "receipt":
                    if let receipt = current { receiptSection(receipt) }
                case "saved":
                    savedSection
                    privacySection
                default: introductionSection
                }
            }
            .navigationTitle("GiftWord Receipt")
            .environment(\.dynamicTypeSize, .small)
            .onAppear { fillExampleData() }
        }
    }

    private func fillExampleData() {
        receiverLegalName = "Jane Receiver"
        receiverEmail = "jane@example.com"
        receiverAddress = "123 Main Street, Example City, California, 94000"
        receiverInformation = "Community accessibility project"
        amount = "500"
        choice = .promise
        donorLegalName = "John Donor"
        donorEmail = "john@example.com"
        donorAddress = "456 Oak Avenue, Example City, California, 94000"
        donorPhone = "650-555-0100"
        paymentMethod = .bankTransfer
        purpose = .publishApps
        purposeDetail = "Publish free disability applications and public proof"
        understoodNoGoodsOrServices = true
        signatureType = .cursive
        typedSignature = "John Donor"
        if current == nil {
            let receipt = GiftReceipt(
                id: "EXAMPLE-2026-0001",
                receiverLegalName: receiverLegalName,
                receiverEmail: receiverEmail,
                receiverAddress: receiverAddress,
                receiverInformation: receiverInformation,
                donorLegalName: donorLegalName,
                donorEmail: donorEmail,
                donorAddress: donorAddress,
                donorPhone: donorPhone,
                paymentMethod: paymentMethod,
                amount: "500.00",
                deadline: deadline,
                purpose: purpose,
                purposeDetail: purposeDetail,
                choice: .promise,
                status: .promise,
                signedAt: Date(),
                receivedAt: nil,
                signatureType: .cursive,
                signatureText: "John Donor",
                signaturePNGBase64: ""
            )
            current = receipt
            if store.receipts.isEmpty { store.receipts = [receipt] }
        }
    }

    private var mainBody: some View {
        NavigationStack {
            Form {
                introductionSection
                profileSection
                amountSection
                donorSection
                purposeSection
                signatureSection
                createSection
                if let receipt = current {
                    receiptSection(receipt)
                }
                savedSection
                privacySection
            }
            .navigationTitle("GiftWord Receipt")
            .frame(maxWidth: 900)
            .frame(maxWidth: .infinity)
            .onChange(of: amount) { _, _ in
                // Under 250 United States dollars the donor address box is
                // hidden, so do not keep an address the receipt will not use.
                if amountValue > 0 && amountValue < 250 {
                    donorAddress = ""
                }
            }
        }
    }

    private var introductionSection: some View {
        Section {
            Text("Donor Promise and Receipt").font(.headline)
            Text("Gift is gift. Work is work.")
                .font(.headline)
            Text("Give now: money is given today. Promise later: the donor signs a promise today, with a deadline, and may change mind before sending the money. No pressure. No obligation.")
            Text("Today the donor gets a give-now receipt or a promise receipt. The real receipt comes only after the money is received, with the same receipt number.")
            Text("This gift buys nothing in return: no goods, no services, no ownership, no license, no control, no entitlement, and no approval right over work, applications, Intellectual Property, results, publication, or research devices. The receiver remains sole owner.")
            Text("Personal gift: not tax-deductible, unless a qualified Internal Revenue Code section 501(c)(3) tax-exempt nonprofit organization or fiscal sponsor receives it and issues its own receipt.")
                .font(.footnote)
        }
    }

    private var profileSection: some View {
        Section("Receiver profile — lives on this device only") {
            TextField("Receiver legal name", text: $receiverLegalName,
                      prompt: Text("Example: Jane Receiver"))
                .textContentType(.name)
                .autocapitalization(.words)
            TextField("Receiver email", text: $receiverEmail,
                      prompt: Text("Example: jane@example.com"))
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .autocapitalization(.none)
                .autocorrectionDisabled()
            TextField("Receiver address", text: $receiverAddress,
                      prompt: Text("Example: 123 Main Street, City, State, postal code"),
                      axis: .vertical)
                .textContentType(.fullStreetAddress)
                .lineLimit(2...3)
            TextField("Receiver information or project (optional)", text: $receiverInformation,
                      prompt: Text("Example: Community project name"))
            Text("Privacy: profile, email, donors, signatures, and receipts live on this device only. We do not retrieve, receive, sell, or see any information. No server, no account, no analytics. Share or email only when you tap, using this device's own applications.")
                .font(.footnote)
        }
    }

    private var amountSection: some View {
        Section("1. Gift amount first") {
            TextField("Gift amount in United States dollars — top 19,000", text: $amount,
                      prompt: Text("Example: 500"))
                .keyboardType(.decimalPad)
            if amountIsOverTop {
                Label("Stop: over the top of 19,000 United States dollars per donor, per receiver, per year for 2026. Above that needs tax advice and Internal Revenue Service Form 709 outside this application.",
                      systemImage: "exclamationmark.octagon.fill")
                    .foregroundStyle(.red)
                    .font(.footnote)
            } else if donorAddressRequired {
                Text("250 United States dollars or more: donor address is required for the receipt record.")
                    .font(.footnote)
            } else if amountValue > 0 {
                Text("Under 250 United States dollars: donor address is not required, so that box is hidden.")
                    .font(.footnote)
            } else {
                Text("Enter the amount first. The receipt boxes set up according to the amount.")
                    .font(.footnote)
            }

            Picker("Choose one", selection: $choice) {
                ForEach(GiftChoice.allCases, id: \.self) { option in
                    Text(option.shortName).tag(option)
                }
            }
            .pickerStyle(.segmented)

            if choice == .promise {
                DatePicker("Deadline to give", selection: $deadline, displayedComponents: .date)
                Text("Promise receipt. The donor may change mind before transfer. The real receipt comes only after the money is received, with the same receipt number.")
                    .font(.footnote)
            } else {
                Text("Give-now receipt. No deadline. The real receipt comes after the transfer is confirmed received, with the same receipt number.")
                    .font(.footnote)
            }
        }
    }

    private var donorSection: some View {
        Section("2. Donor") {
            TextField("Donor legal name", text: $donorLegalName,
                      prompt: Text("Example: John Donor"))
                .textContentType(.name)
                .autocapitalization(.words)
            if donorAddressRequired {
                TextField("Donor address — required", text: $donorAddress,
                          prompt: Text("Example: 123 Main Street, City, State, postal code"),
                          axis: .vertical)
                    .textContentType(.fullStreetAddress)
                    .lineLimit(2...3)
            }
            TextField("Donor email", text: $donorEmail,
                      prompt: Text("Example: john@example.com"))
                .keyboardType(.emailAddress)
                .textContentType(.emailAddress)
                .autocapitalization(.none)
                .autocorrectionDisabled()
            TextField("Donor phone (optional)", text: $donorPhone,
                      prompt: Text("Example: 650-555-0100"))
                .keyboardType(.phonePad)
                .textContentType(.telephoneNumber)
            Picker("Payment method", selection: $paymentMethod) {
                ForEach(PaymentMethod.allCases, id: \.self) { method in
                    Text(method.rawValue).tag(method)
                }
            }
            if paymentMethod == .cash {
                Text("Cash over 10,000 United States dollars in a trade or business can trigger Internal Revenue Service Form 8300 and donor taxpayer identification information. Do not split cash to avoid reporting. That reporting happens outside this application.")
                    .font(.footnote)
            }
        }
    }

    private var purposeSection: some View {
        Section("3. Legal gift purpose") {
            Picker("Legal gift purpose or restriction", selection: $purpose) {
                ForEach(GiftPurpose.allCases, id: \.self) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            TextField("Purpose detail (optional, required for other lawful purpose)",
                      text: $purposeDetail,
                      prompt: Text("Example: Publish free disability applications and public proof"),
                      axis: .vertical)
                .lineLimit(2...4)
            Text("Not allowed as a gift: goods or services in return, hiring or deliverables, ownership, license, control, or Intellectual Property rights, secrecy or a promise not to publish, a tax-deductible promise, a political campaign contribution, or an illegal purpose. Gift is gift. Work is work. No quid pro quo in here — never personal, romantic, or sexual favors, never a non-consensual exchange, never pressure or entitlement over a person.")
                .font(.footnote)
            Toggle("No goods or services in exchange. The value of goods or services provided in return is zero United States dollars.",
                   isOn: $understoodNoGoodsOrServices)
        }
    }

    private var signatureSection: some View {
        Section("4. Donor signature") {
            Picker("Signature type", selection: $signatureType) {
                ForEach(SignatureType.allCases, id: \.self) { type in
                    Text(type.rawValue).tag(type)
                }
            }

            if signatureType == .pen {
                SignaturePad(lines: $signatureLines)
                Button("Clear signature", role: .destructive) {
                    signatureLines = []
                }
            } else {
                TextField("Type the signature", text: $typedSignature,
                          prompt: Text("Example: John Donor"))
                    .autocapitalization(.words)
                    .autocorrectionDisabled()
                Text(typedSignature.isEmpty ? "Signature preview" : typedSignature)
                    .font(signatureType == .cursive
                          ? .custom("SnellRoundhand-Bold", size: 40)
                          : .system(size: 34, weight: .heavy))
                    .foregroundStyle(typedSignature.isEmpty ? Color.secondary : Color.primary)
                    .frame(maxWidth: .infinity, minHeight: 80, alignment: .leading)
                    .padding(.horizontal, 12)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.black, lineWidth: 2))
                Button("Clear signature", role: .destructive) {
                    typedSignature = ""
                }
            }
        }
    }

    private var createSection: some View {
        Section {
            Button(choice == .giveNow
                   ? "OK — Create give-now receipt"
                   : "OK — Create promise receipt") {
                if problems.isEmpty {
                    createReceipt()
                } else {
                    showValidation = true
                }
            }
            .font(.headline)
            if showValidation && !problems.isEmpty {
                ForEach(problems, id: \.self) { problem in
                    Label(problem, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                        .font(.footnote)
                }
            }
        }
    }

    private func receiptSection(_ receipt: GiftReceipt) -> some View {
        Section("Receipt \(receipt.id)") {
            Text(receipt.text)
                .font(.footnote)
                .textSelection(.enabled)
            signaturePreview(receipt)
            if let currentPDFURL {
                ShareLink(item: currentPDFURL,
                          subject: Text("GiftWord Receipt \(receipt.id)"),
                          message: Text("GiftWord Receipt — Donor Promise and Receipt")) {
                    Label("Share or email receipt document from this device",
                          systemImage: "square.and.arrow.up")
                }
            }
            ShareLink(item: receipt.text,
                      subject: Text("GiftWord Receipt \(receipt.id)")) {
                Label("Share or email receipt words from this device",
                      systemImage: "text.bubble")
            }
            if receipt.status == .promise || receipt.status == .giveNow {
                Button("Mark money RECEIVED — real receipt") {
                    update(receipt, status: .received)
                }
            }
            if receipt.status == .promise {
                Button("Donor changed mind — cancel promise", role: .destructive) {
                    update(receipt, status: .cancelled)
                }
            }
            Button("Start a new receipt") {
                resetDonorFields()
            }
        }
    }

    @ViewBuilder
    private func signaturePreview(_ receipt: GiftReceipt) -> some View {
        switch receipt.signatureType {
        case .pen:
            if let image = SignatureRenderer.image(fromBase64: receipt.signaturePNGBase64) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 140)
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.black, lineWidth: 1))
                    .accessibilityLabel("Saved donor pen signature")
            }
        case .bold:
            Text(receipt.signatureText)
                .font(.system(size: 34, weight: .heavy))
        case .cursive:
            Text(receipt.signatureText)
                .font(.custom("SnellRoundhand-Bold", size: 40))
        }
    }

    private var savedSection: some View {
        Section("Saved on this device") {
            if store.receipts.isEmpty {
                Text("No receipts saved yet.").font(.footnote)
            }
            ForEach(store.receipts) { receipt in
                Button {
                    current = receipt
                    currentPDFURL = ReceiptPDF.makeFile(for: receipt)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(receipt.id) · \(receipt.donorLegalName)")
                        Text("\(receipt.amountFormatted) United States dollars · \(receipt.status.rawValue)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var privacySection: some View {
        Section("Privacy") {
            Text("Data lives on this device only. We do not retrieve, receive, sell, or see your profile, email, donors, signatures, or receipts. No account. No server. No analytics. Sharing or email happens only when you tap Share and use this device's own applications. Deleting this application deletes the local data, so share or save receipts first if you need them.")
                .font(.footnote)
        }
    }

    private func createReceipt() {
        let day = Date().formatted(.iso8601.year().month().day())
            .replacingOccurrences(of: "-", with: "")
        let receipt = GiftReceipt(
            id: "GP-\(day)-\(String(UUID().uuidString.prefix(6)).uppercased())",
            receiverLegalName: receiverLegalName.trimmed,
            receiverEmail: receiverEmail.trimmed,
            receiverAddress: receiverAddress.trimmed,
            receiverInformation: receiverInformation.trimmed,
            donorLegalName: donorLegalName.trimmed,
            donorEmail: donorEmail.trimmed,
            donorAddress: donorAddressRequired ? donorAddress.trimmed : "",
            donorPhone: donorPhone.trimmed,
            paymentMethod: paymentMethod,
            amount: String(format: "%.2f", amountValue),
            deadline: choice == .promise ? deadline : nil,
            purpose: purpose,
            purposeDetail: purposeDetail.trimmed,
            choice: choice,
            status: choice == .promise ? .promise : .giveNow,
            signedAt: Date(),
            receivedAt: nil,
            signatureType: signatureType,
            signatureText: signatureType == .pen ? "" : typedSignature.trimmed,
            signaturePNGBase64: signatureType == .pen
                ? SignatureRenderer.pngBase64(from: signatureLines)
                : ""
        )
        store.receipts.insert(receipt, at: 0)
        current = receipt
        currentPDFURL = ReceiptPDF.makeFile(for: receipt)
        showValidation = false
    }

    private func update(_ receipt: GiftReceipt, status: ReceiptStatus) {
        guard let index = store.receipts.firstIndex(where: { $0.id == receipt.id }) else { return }
        store.receipts[index].status = status
        if status == .received {
            store.receipts[index].receivedAt = Date()
        }
        current = store.receipts[index]
        currentPDFURL = ReceiptPDF.makeFile(for: store.receipts[index])
    }

    private func resetDonorFields() {
        amount = ""
        choice = .promise
        deadline = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        donorLegalName = ""
        donorEmail = ""
        donorAddress = ""
        donorPhone = ""
        paymentMethod = .bankTransfer
        purpose = .unrestricted
        purposeDetail = ""
        signatureType = .pen
        signatureLines = []
        typedSignature = ""
        understoodNoGoodsOrServices = false
        current = nil
        currentPDFURL = nil
        showValidation = false
    }
}

private extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
    var isValidEmail: Bool {
        let value = trimmed
        guard !value.contains(" "), let atIndex = value.firstIndex(of: "@") else { return false }
        let domain = value[value.index(after: atIndex)...]
        return atIndex != value.startIndex && domain.contains(".") && !domain.hasSuffix(".")
    }
}

#Preview {
    ContentView()
}
