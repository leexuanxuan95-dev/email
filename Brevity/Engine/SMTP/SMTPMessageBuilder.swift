import Foundation

/// Builds an RFC 5322 / 2045 / 2046 conformant `.eml` byte sequence from a
/// structured `DraftMessage`. Handles UTF-8 subjects (encoded-word B), plain
/// text + HTML alternative, attachments, and References / In-Reply-To headers
/// for proper threading.
struct DraftMessage: Sendable, Equatable {
    var from: MailAddress
    var to: [MailAddress]
    var cc: [MailAddress]
    var bcc: [MailAddress]
    var subject: String
    var plainBody: String
    var htmlBody: String?
    var attachments: [DraftAttachment]
    var inReplyTo: String?
    var references: [String]
    var messageID: String        // caller generates; must be globally unique
    var date: Date
}

struct DraftAttachment: Sendable, Equatable {
    var filename: String
    var mimeType: String
    var data: Data
}

enum SMTPMessageBuilder {

    /// Generates a Message-ID of the form `<UUID@brevity.atrium.app>` suitable
    /// for use as both a local reference and the RFC 5322 Message-ID header.
    static func generateMessageID() -> String {
        "<\(UUID().uuidString)@brevity.atrium.app>"
    }

    /// Produces the full byte representation of the draft. Line endings are
    /// CRLF as required by RFC 5322.
    static func build(_ draft: DraftMessage) -> Data {
        var out = Data()

        let boundaryMixed = "----brevity-mixed-\(UUID().uuidString)"
        let boundaryAlt = "----brevity-alt-\(UUID().uuidString)"
        let hasAttachments = !draft.attachments.isEmpty
        let hasHTML = draft.htmlBody != nil

        // Headers
        appendHeader(&out, "From", formatAddress(draft.from))
        appendHeader(&out, "To", draft.to.map(formatAddress).joined(separator: ", "))
        if !draft.cc.isEmpty {
            appendHeader(&out, "Cc", draft.cc.map(formatAddress).joined(separator: ", "))
        }
        // Bcc is NOT serialized to wire — it's stripped before SMTP DATA.
        appendHeader(&out, "Subject", encodeSubject(draft.subject))
        appendHeader(&out, "Date", formatDate(draft.date))
        appendHeader(&out, "Message-ID", draft.messageID)
        if let irt = draft.inReplyTo, !irt.isEmpty {
            appendHeader(&out, "In-Reply-To", normalizeRef(irt))
        }
        if !draft.references.isEmpty {
            appendHeader(&out, "References", draft.references.map(normalizeRef).joined(separator: " "))
        }
        appendHeader(&out, "MIME-Version", "1.0")
        appendHeader(&out, "X-Mailer", "Brevity/1.0")

        if hasAttachments {
            appendHeader(&out, "Content-Type", "multipart/mixed; boundary=\"\(boundaryMixed)\"")
        } else if hasHTML {
            appendHeader(&out, "Content-Type", "multipart/alternative; boundary=\"\(boundaryAlt)\"")
        } else {
            appendHeader(&out, "Content-Type", "text/plain; charset=UTF-8")
            appendHeader(&out, "Content-Transfer-Encoding", "quoted-printable")
        }
        appendCRLF(&out)

        if hasAttachments {
            // Outer mixed: alternative (or plain) as first part, then attachments.
            appendBoundary(&out, boundaryMixed)
            if hasHTML {
                appendAlternative(&out, boundary: boundaryAlt, plain: draft.plainBody, html: draft.htmlBody ?? "")
            } else {
                appendPlainPart(&out, body: draft.plainBody)
            }
            for att in draft.attachments {
                appendBoundary(&out, boundaryMixed)
                appendAttachment(&out, attachment: att)
            }
            appendBoundaryEnd(&out, boundaryMixed)
        } else if hasHTML {
            appendAlternative(&out, boundary: boundaryAlt, plain: draft.plainBody, html: draft.htmlBody ?? "")
        } else {
            appendQuotedPrintable(&out, draft.plainBody)
        }
        return out
    }

    // MARK: - Boundary writing

    private static func appendBoundary(_ out: inout Data, _ boundary: String) {
        appendASCII(&out, "--\(boundary)\r\n")
    }

    private static func appendBoundaryEnd(_ out: inout Data, _ boundary: String) {
        appendASCII(&out, "--\(boundary)--\r\n")
    }

    // MARK: - Part writers

    private static func appendPlainPart(_ out: inout Data, body: String) {
        appendASCII(&out, "Content-Type: text/plain; charset=UTF-8\r\n")
        appendASCII(&out, "Content-Transfer-Encoding: quoted-printable\r\n\r\n")
        appendQuotedPrintable(&out, body)
        appendCRLF(&out)
    }

    private static func appendAlternative(_ out: inout Data, boundary: String, plain: String, html: String) {
        appendASCII(&out, "Content-Type: multipart/alternative; boundary=\"\(boundary)\"\r\n\r\n")
        appendBoundary(&out, boundary)
        appendPlainPart(&out, body: plain)
        appendBoundary(&out, boundary)
        appendASCII(&out, "Content-Type: text/html; charset=UTF-8\r\n")
        appendASCII(&out, "Content-Transfer-Encoding: quoted-printable\r\n\r\n")
        appendQuotedPrintable(&out, html)
        appendCRLF(&out)
        appendBoundaryEnd(&out, boundary)
    }

    private static func appendAttachment(_ out: inout Data, attachment: DraftAttachment) {
        appendASCII(&out, "Content-Type: \(attachment.mimeType); name=\"\(attachment.filename)\"\r\n")
        appendASCII(&out, "Content-Transfer-Encoding: base64\r\n")
        appendASCII(&out, "Content-Disposition: attachment; filename=\"\(attachment.filename)\"\r\n\r\n")
        // Base64 wrapped at 76 chars per RFC 2045 §6.8.
        let b64 = attachment.data.base64EncodedString()
        var idx = b64.startIndex
        while idx < b64.endIndex {
            let end = b64.index(idx, offsetBy: 76, limitedBy: b64.endIndex) ?? b64.endIndex
            appendASCII(&out, String(b64[idx..<end]) + "\r\n")
            idx = end
        }
    }

    // MARK: - Encoding helpers

    private static func appendHeader(_ out: inout Data, _ name: String, _ value: String) {
        appendASCII(&out, "\(name): \(value)\r\n")
    }

    private static func appendCRLF(_ out: inout Data) {
        out.append(contentsOf: [0x0D, 0x0A])
    }

    private static func appendASCII(_ out: inout Data, _ s: String) {
        if let data = s.data(using: .utf8) {
            out.append(data)
        }
    }

    /// Subject encoding: ASCII passes through unchanged; non-ASCII becomes
    /// `=?UTF-8?B?<base64>?=`.
    private static func encodeSubject(_ subject: String) -> String {
        if subject.allSatisfy({ $0.isASCII }) { return subject }
        let b64 = Data(subject.utf8).base64EncodedString()
        return "=?UTF-8?B?\(b64)?="
    }

    /// Quoted-printable encoding for bodies (RFC 2045 §6.7). 76-char soft line
    /// breaks added with trailing `=`.
    static func appendQuotedPrintable(_ out: inout Data, _ text: String) {
        let bytes = Array(text.utf8)
        var line = ""
        for b in bytes {
            var encoded: String
            if b == 0x0D { continue }
            if b == 0x0A {
                appendASCII(&out, line + "\r\n")
                line = ""
                continue
            }
            // Printable ASCII except '=' passes through; everything else escaped.
            if (b >= 0x21 && b <= 0x7E && b != 0x3D) || b == 0x09 || b == 0x20 {
                encoded = String(UnicodeScalar(b))
            } else {
                encoded = String(format: "=%02X", b)
            }
            if line.count + encoded.count > 75 {
                appendASCII(&out, line + "=\r\n")
                line = ""
            }
            line += encoded
        }
        if !line.isEmpty { appendASCII(&out, line + "\r\n") }
    }

    private static func formatAddress(_ a: MailAddress) -> String {
        if let name = a.name, !name.isEmpty {
            if name.allSatisfy({ $0.isASCII }) {
                return "\"\(name.replacingOccurrences(of: "\"", with: ""))\" <\(a.address)>"
            } else {
                let b64 = Data(name.utf8).base64EncodedString()
                return "=?UTF-8?B?\(b64)?= <\(a.address)>"
            }
        }
        return a.address
    }

    private static func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss Z"
        return formatter.string(from: date)
    }

    private static func normalizeRef(_ ref: String) -> String {
        let trimmed = ref.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("<") && trimmed.hasSuffix(">") { return trimmed }
        return "<\(trimmed.trimmingCharacters(in: CharacterSet(charactersIn: "<>")))>"
    }
}
