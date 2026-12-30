import Combine
import Foundation

enum GiftChoice: String, Codable, CaseIterable {
    case giveNow = "Give immediately now"
    case promise = "Promise to give later — I can change my mind before transfer"
    var shortName: String { self == .giveNow ? "Give now" : "Promise later" }
}

enum ReceiptStatus: String, Codable {
    case promise = "PROMISE — money not yet received; donor may change mind before transfer"
    case giveNow = "GIVE NOW — awaiting transfer confirmation"
    case received = "RECEIVED — real receipt"
    case cancelled = "CANCELLED — donor changed mind before transfer"
}

enum SignatureType: String, Codable, CaseIterable {
    case pen = "Pen signature"
    case bold = "Bold typed signature"
    case cursive = "Cursive typed signature"
}

enum PaymentMethod: String, Codable, CaseIterable {
    case bankTransfer = "Bank transfer / Automated Clearing House bank transfer"
    case check = "Check"
    case card = "Card / online payment"
    case cash = "Cash"
    case other = "Other"
}

enum GiftPurpose: String, Codable, CaseIterable {
    case unrestricted = "Unrestricted personal gift — receiver decides"
    case publishApps = "Publish free disability and accessibility applications"
    case infraredTesting = "Infrared and eye-gaze device testing for disability applications"
    case research = "Accessibility research and public proof and reports"
    case education = "Free community education and training materials"
    case proBonoCosts = "Pro bono community project costs"
    case equipment = "Equipment for disability application testing"
    case softwareCosts = "Software, hosting, and application store publishing costs"
    case travel = "Travel for field testing with users and helpers"
    case other = "Other lawful gift purpose — write the detail below"
}

struct GiftReceipt: Identifiable, Codable {
    var id: String
    var receiverLegalName: String
    var receiverEmail: String
    var receiverAddress: String
    var receiverInformation: String
    var donorLegalName: String
    var donorEmail: String
    var donorAddress: String
    var donorPhone: String
    var paymentMethod: PaymentMethod
    var amount: String
    var deadline: Date?
    var purpose: GiftPurpose
    var purposeDetail: String
    var choice: GiftChoice
    var status: ReceiptStatus
    var signedAt: Date
    var receivedAt: Date?
    var signatureType: SignatureType
    var signatureText: String
    var signaturePNGBase64: String

    var amountValue: Double { Double(amount) ?? 0 }
    var amountFormatted: String { amountValue.formatted(.currency(code: "USD")) }

    var signatureDescription: String {
        switch signatureType {
        case .pen:
            return signaturePNGBase64.isEmpty
                ? "Pen signature missing"
                : "Pen signature saved inside this receipt record on this device"
        case .bold:
            return "\(signatureText) (bold typed signature)"
        case .cursive:
            return "\(signatureText) (cursive typed signature)"
        }
    }

    var text: String {
        let title: String
        switch status {
        case .received: title = "GIFT RECEIPT"
        case .cancelled: title = "GIFT PROMISE RECEIPT — CANCELLED"
        case .giveNow: title = "GIVE NOW RECEIPT"
        case .promise: title = "GIFT PROMISE RECEIPT"
        }
        var lines: [String] = [
            title,
            "Receipt number: \(id)",
            "Status: \(status.rawValue)",
            "",
            "Receiver legal name: \(receiverLegalName)",
            "Receiver email: \(receiverEmail)",
            "Receiver address: \(receiverAddress)"
        ]
        if !receiverInformation.isEmpty {
            lines.append("Receiver information or project: \(receiverInformation)")
        }
        lines += ["", "Donor legal name: \(donorLegalName)", "Donor email: \(donorEmail)"]
        if !donorAddress.isEmpty { lines.append("Donor address: \(donorAddress)") }
        if !donorPhone.isEmpty { lines.append("Donor phone: \(donorPhone)") }
        lines += [
            "Payment method: \(paymentMethod.rawValue)",
            "Gift amount: \(amountFormatted) United States dollars",
            "Choice: \(choice.rawValue)"
        ]
        if choice == .promise, let deadline {
            lines.append("Deadline to give: \(deadline.formatted(date: .long, time: .omitted))")
        }
        lines.append("Legal gift purpose: \(purpose.rawValue)")
        if !purposeDetail.isEmpty { lines.append("Purpose detail: \(purposeDetail)") }
        lines += [
            "Signed: \(signedAt.formatted(date: .long, time: .shortened))",
            "Signature: \(signatureDescription)"
        ]
        if let receivedAt {
            lines.append("Money received: \(receivedAt.formatted(date: .long, time: .shortened))")
        }
        lines += [
            "",
            "Gift is gift. Work is work. No quid pro quo in here.",
            "No goods or services were given in exchange for this gift. The value of goods or services provided in return is zero United States dollars.",
            "This gift buys nothing in return: no goods, no services, no hiring, no deliverables, no ownership, no license, no control, no entitlement, and no approval right over work, applications, Intellectual Property, results, publication, or research devices. The receiver remains sole owner.",
            "A gift never buys personal, romantic, or sexual favors, access to a person, secrecy, a promise not to publish, a political campaign contribution, or any illegal purpose.",
            "Personal gift: not tax-deductible, unless a qualified Internal Revenue Code section 501(c)(3) tax-exempt nonprofit organization or fiscal sponsor receives it and issues its own receipt.",
            "This application is a record tool only. It is not tax advice, legal advice, a bank, a payment processor, or a charity."
        ]
        if status == .promise {
            lines.append("This promise is voluntary. The donor may change mind before transfer, with no pressure and no obligation. The real receipt comes only after the money is received, with the same receipt number.")
        } else if status == .giveNow {
            lines.append("The real receipt comes after the transfer is confirmed received, with the same receipt number.")
        } else if status == .cancelled {
            lines.append("The donor changed mind before transfer. No money was received under this promise receipt.")
        }
        return lines.joined(separator: "\n")
    }

    private enum CodingKeys: String, CodingKey {
        case id, receiverLegalName, receiverEmail, receiverAddress, receiverInformation
        case donorLegalName, donorName, donorEmail, donorAddress, donorPhone, paymentMethod
        case amount, deadline, purpose, purposeDetail, choice, status, signedAt, receivedAt
        case signatureType, signatureText, signaturePNGBase64
    }

    init(id: String, receiverLegalName: String, receiverEmail: String, receiverAddress: String,
         receiverInformation: String, donorLegalName: String, donorEmail: String,
         donorAddress: String, donorPhone: String, paymentMethod: PaymentMethod,
         amount: String, deadline: Date?, purpose: GiftPurpose, purposeDetail: String,
         choice: GiftChoice, status: ReceiptStatus, signedAt: Date, receivedAt: Date?,
         signatureType: SignatureType, signatureText: String, signaturePNGBase64: String) {
        self.id = id
        self.receiverLegalName = receiverLegalName
        self.receiverEmail = receiverEmail
        self.receiverAddress = receiverAddress
        self.receiverInformation = receiverInformation
        self.donorLegalName = donorLegalName
        self.donorEmail = donorEmail
        self.donorAddress = donorAddress
        self.donorPhone = donorPhone
        self.paymentMethod = paymentMethod
        self.amount = amount
        self.deadline = deadline
        self.purpose = purpose
        self.purposeDetail = purposeDetail
        self.choice = choice
        self.status = status
        self.signedAt = signedAt
        self.receivedAt = receivedAt
        self.signatureType = signatureType
        self.signatureText = signatureText
        self.signaturePNGBase64 = signaturePNGBase64
    }

    // Older scaffold records still decode: new fields fall back to safe values,
    // and the old free-text purpose is kept as the purpose detail.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        receiverLegalName = try container.decodeIfPresent(String.self, forKey: .receiverLegalName) ?? ""
        receiverEmail = try container.decodeIfPresent(String.self, forKey: .receiverEmail) ?? ""
        receiverAddress = try container.decodeIfPresent(String.self, forKey: .receiverAddress) ?? ""
        receiverInformation = try container.decodeIfPresent(String.self, forKey: .receiverInformation) ?? ""
        donorLegalName = try container.decodeIfPresent(String.self, forKey: .donorLegalName)
            ?? container.decodeIfPresent(String.self, forKey: .donorName) ?? ""
        donorEmail = try container.decodeIfPresent(String.self, forKey: .donorEmail) ?? ""
        donorAddress = try container.decodeIfPresent(String.self, forKey: .donorAddress) ?? ""
        donorPhone = try container.decodeIfPresent(String.self, forKey: .donorPhone) ?? ""
        paymentMethod = try container.decodeIfPresent(PaymentMethod.self, forKey: .paymentMethod) ?? .other
        amount = try container.decodeIfPresent(String.self, forKey: .amount) ?? ""
        deadline = try container.decodeIfPresent(Date.self, forKey: .deadline)
        if let storedPurpose = try? container.decode(GiftPurpose.self, forKey: .purpose) {
            purpose = storedPurpose
            purposeDetail = try container.decodeIfPresent(String.self, forKey: .purposeDetail) ?? ""
        } else {
            purpose = .other
            purposeDetail = try container.decodeIfPresent(String.self, forKey: .purpose) ?? ""
        }
        choice = try container.decodeIfPresent(GiftChoice.self, forKey: .choice) ?? .promise
        status = try container.decodeIfPresent(ReceiptStatus.self, forKey: .status) ?? .promise
        signedAt = try container.decodeIfPresent(Date.self, forKey: .signedAt) ?? Date()
        receivedAt = try container.decodeIfPresent(Date.self, forKey: .receivedAt)
        signatureType = try container.decodeIfPresent(SignatureType.self, forKey: .signatureType) ?? .pen
        signatureText = try container.decodeIfPresent(String.self, forKey: .signatureText) ?? ""
        signaturePNGBase64 = try container.decodeIfPresent(String.self, forKey: .signaturePNGBase64) ?? ""
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(receiverLegalName, forKey: .receiverLegalName)
        try container.encode(receiverEmail, forKey: .receiverEmail)
        try container.encode(receiverAddress, forKey: .receiverAddress)
        try container.encode(receiverInformation, forKey: .receiverInformation)
        try container.encode(donorLegalName, forKey: .donorLegalName)
        try container.encode(donorEmail, forKey: .donorEmail)
        try container.encode(donorAddress, forKey: .donorAddress)
        try container.encode(donorPhone, forKey: .donorPhone)
        try container.encode(paymentMethod, forKey: .paymentMethod)
        try container.encode(amount, forKey: .amount)
        try container.encodeIfPresent(deadline, forKey: .deadline)
        try container.encode(purpose, forKey: .purpose)
        try container.encode(purposeDetail, forKey: .purposeDetail)
        try container.encode(choice, forKey: .choice)
        try container.encode(status, forKey: .status)
        try container.encode(signedAt, forKey: .signedAt)
        try container.encodeIfPresent(receivedAt, forKey: .receivedAt)
        try container.encode(signatureType, forKey: .signatureType)
        try container.encode(signatureText, forKey: .signatureText)
        try container.encode(signaturePNGBase64, forKey: .signaturePNGBase64)
    }
}

final class Store: ObservableObject {
    @Published var receipts: [GiftReceipt] = [] { didSet { save() } }
    init() {
        if let data = UserDefaults.standard.data(forKey: "receipts"),
           let decoded = try? JSONDecoder().decode([GiftReceipt].self, from: data) {
            receipts = decoded
        }
    }
    private func save() {
        if let data = try? JSONEncoder().encode(receipts) {
            UserDefaults.standard.set(data, forKey: "receipts")
        }
    }
}
