// Copyright (c) 2026 qunqin24. Licensed under the Apache License, Version 2.0.
import Foundation

/// One place the user topped up, and the balance they stated is left.
///
/// Pulse does not read these. A later report of the same name replaces the
/// amount. Currencies are not added together: a credit count and a dollar
/// balance stay two entries.
struct PurseEntry: Codable, Equatable, Identifiable, Sendable {
    /// Stable slot. Letters and digits only, so it can sit after `purse#`.
    var id: String
    /// What the rail and the settings list call it. The user's own word.
    var name: String
    var amount: Double
    /// An ISO code, or `credits` when the service counts its own units.
    var currency: String
    var reportedAt: Date
    /// How much one top-up fills the ring, as the user reported it. Nil until
    /// they say; the ring then prints the amount and draws no arc.
    var basis: Double? = nil

    static let creditsCurrency = "credits"

    /// The stated top-up, when it can be a denominator.
    var ringBasis: Double? {
        guard let basis, basis.isFinite, basis > 0 else { return nil }
        return basis
    }

    var account: AccountKey { AccountKey(.purse, slot: id) }

    var isCredits: Bool { currency == Self.creditsCurrency }

    /// The figure the ring and `--json` show. Credits stay a count; money
    /// uses the same short form as every other balance.
    var figure: String {
        if isCredits {
            return "\(Int(amount.rounded(.towardZero))) cr"
        }
        return ProviderUsage.CreditAmount(amount: amount, currency: currency).railText()
    }

    func reading() -> ProviderUsage {
        var usage = ProviderUsage(
            account: account,
            windows: [],
            observedAt: reportedAt,
            state: .live,
            plan: nil,
            creditBalance: figure,
            creditRemaining: .init(amount: amount, currency: currency)
        )
        usage.origin = .reported
        usage.topUpSize = ringBasis
        return usage
    }

    /// The bundled mark for a reported balance, named like every other ring.
    /// A service with no mark here keeps the generic one.
    static func iconResource(for slot: String) -> String? {
        switch slot {
        case "comfyui", "comfy": "comfy"
        case "runpod": "runpod"
        case "assemblyai": "assemblyai"
        case "openai": "openai"
        default: nil
        }
    }

    /// A name becomes an id. "ComfyUI" and "comfy ui" are the same entry.
    static func slug(_ name: String) -> String {
        let scalars = name.lowercased().unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
        let raw = String(String.UnicodeScalarView(scalars))
        return raw.isEmpty ? "entry" : String(raw.prefix(40))
    }
}

/// The reported balances, in `Application Support/Pulse/purse.json`.
///
/// A command can write this while the app is not running. The app reads it
/// at launch. Nothing here asks a service or opens a credential.
enum PurseLedger {
    struct File: Codable, Equatable, Sendable {
        var entries: [PurseEntry]
    }

    static var file: URL { PulseStorage.directory.appending(path: "purse.json") }

    static func load(from url: URL = file) -> [PurseEntry] {
        guard let data = try? Data(contentsOf: url) else { return [] }
        return decode(data) ?? []
    }

    static func store(_ entries: [PurseEntry], to url: URL = file) {
        let folder = url.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        guard let data = encode(File(entries: entries)) else { return }
        try? data.write(to: url, options: .atomic)
    }

    /// Incoming reports replace an entry with the same name. Anything else
    /// is appended. An amount that is not a finite number is left out. A
    /// report without a top-up size keeps the one already stated.
    static func merging(_ incoming: [PurseEntry], into existing: [PurseEntry]) -> [PurseEntry] {
        var entries = existing
        for report in incoming where report.amount.isFinite {
            if let index = entries.firstIndex(where: { $0.id == report.id || PurseEntry.slug($0.name) == report.id }) {
                entries[index].name = report.name
                entries[index].amount = report.amount
                entries[index].currency = report.currency
                entries[index].reportedAt = report.reportedAt
                if let basis = report.ringBasis { entries[index].basis = basis }
            } else {
                entries.append(report)
            }
        }
        return entries
    }

    static func decode(_ data: Data) -> [PurseEntry]? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            guard let date = Self.parse(text) else {
                throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected an ISO 8601 date.")
            }
            return date
        }
        return try? decoder.decode(File.self, from: data).entries
    }

    static func encode(_ file: File) -> Data? {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(Self.format(date))
        }
        return try? encoder.encode(file)
    }

    private static func parse(_ text: String) -> Date? {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.date(from: text)
    }

    private static func format(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }
}

/// `Pulse --report`. Reads one JSON object from stdin and writes it into the
/// purse. Does not fetch, and does not open the app.
enum PurseReport {
    static let modeArgument = "--report"

    struct Incoming: Decodable {
        var name: String?
        var amount: Double?
        var currency: String?
        var unit: String?
        /// How much one top-up adds, in the same unit as `amount`.
        var topUp: Double?
        var entries: [Incoming]?
    }

    /// Prints nothing on success. Returns the process's exit code.
    static func run() -> Int32 {
        let data = FileHandle.standardInput.readDataToEndOfFile()
        guard !data.isEmpty, let incoming = try? JSONDecoder().decode(Incoming.self, from: data) else {
            FileHandle.standardError.write(Data("Pulse: --report reads a JSON object from stdin\n".utf8))
            return 2
        }
        let reports = entries(in: incoming, at: Date())
        guard !reports.isEmpty else {
            FileHandle.standardError.write(Data("Pulse: --report needs a name and an amount\n".utf8))
            return 2
        }
        let merged = PurseLedger.merging(reports, into: PurseLedger.load())
        PurseLedger.store(merged)
        return 0
    }

    static func entries(in incoming: Incoming, at now: Date) -> [PurseEntry] {
        let rows = incoming.entries ?? [incoming]
        return rows.compactMap { row in
            guard let name = row.name?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty,
                  let amount = row.amount, amount.isFinite else { return nil }
            let currency = currencyCode(row)
            return PurseEntry(
                id: PurseEntry.slug(name),
                name: name,
                amount: amount,
                currency: currency,
                reportedAt: now,
                basis: row.topUp
            )
        }
    }

    private static func currencyCode(_ row: Incoming) -> String {
        let currency = row.currency?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if !currency.isEmpty { return currency.uppercased() == "CREDITS" ? PurseEntry.creditsCurrency : currency.uppercased() }
        let unit = row.unit?.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() ?? ""
        if unit == "credits" || unit == "cr" { return PurseEntry.creditsCurrency }
        return "USD"
    }
}
