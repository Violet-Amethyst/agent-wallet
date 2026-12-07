import Foundation
import Testing
@testable import Pulse

@Suite("Reported balances")
struct PurseLedgerTests {
    @Test("Credits and dollars stay separate, and the ring uses the top-up size")
    func amountsStaySeparate() {
        let credits = PurseEntry(
            id: "comfyui", name: "ComfyUI", amount: 2164,
            currency: PurseEntry.creditsCurrency, reportedAt: Date(), basis: 3000
        )
        let dollars = PurseEntry(
            id: "runpod", name: "RunPod", amount: 7.47,
            currency: "USD", reportedAt: Date(), basis: 10
        )

        let creditRing = WalletAdapter.snapshot(from: credits.reading(), title: credits.name)
        let dollarRing = WalletAdapter.snapshot(from: dollars.reading(), title: dollars.name)

        #expect(creditRing.iconResource == "comfy")
        #expect(dollarRing.iconResource == "runpod")
        #expect(PurseEntry.iconResource(for: "assemblyai") == "assemblyai")
        #expect(PurseEntry.iconResource(for: "openai") == "openai")
        #expect(PurseEntry.iconResource(for: "voice") == nil)
        #expect(AppSettings.reportStandsIn(for: .openAI, reported: ["openai"]))
        #expect(AppSettings.reportStandsIn(for: .deepSeek, reported: ["openai"]) == false)
        #expect(AppSettings.reportStandsIn(for: .codex, reported: ["openai"]) == false)
        #expect(creditRing.railCaption == "2164 cr")
        #expect(creditRing.fullRingAmount == 3000)
        #expect(abs((creditRing.innerUsedFraction ?? -1) - (1 - 2164.0 / 3000)) < 0.0001)
        #expect(dollarRing.railCaption.contains("7.47"))
        #expect(dollarRing.fullRingAmount == 10)
        #expect(abs((dollarRing.innerUsedFraction ?? -1) - (1 - 7.47 / 10)) < 0.0001)
        let assembly = PurseEntry(
            id: "assemblyai", name: "AssemblyAI", amount: 46.04,
            currency: "USD", reportedAt: Date(), basis: 50
        )
        let openai = PurseEntry(
            id: "openai", name: "OpenAI", amount: 6.14,
            currency: "USD", reportedAt: Date(), basis: 10
        )
        let assemblyRing = WalletAdapter.snapshot(from: assembly.reading(), title: assembly.name)
        let openaiRing = WalletAdapter.snapshot(from: openai.reading(), title: openai.name)
        #expect(assemblyRing.fullRingAmount == 50)
        #expect(abs((assemblyRing.innerUsedFraction ?? -1) - (1 - 46.04 / 50)) < 0.0001)
        #expect(openaiRing.fullRingAmount == 10)
        #expect(abs((openaiRing.innerUsedFraction ?? -1) - (1 - 6.14 / 10)) < 0.0001)
        #expect(creditRing.isMoney)
        #expect(dollarRing.isMoney)
        #expect(credits.reading().origin == .reported)
    }

    @Test("Without a stated top-up the ring prints the amount and draws no arc")
    func noBasisNoArc() {
        let entry = PurseEntry(id: "runpod", name: "RunPod", amount: 7.47, currency: "USD", reportedAt: Date())
        let ring = WalletAdapter.snapshot(from: entry.reading(), title: entry.name)
        #expect(ring.fullRingAmount == nil)
        #expect(ring.innerUsedFraction == nil)
        #expect(ring.railCaption.contains("7.47"))
    }

    @Test("A later report keeps the stated top-up unless it names a new one")
    func basisSurvivesReport() {
        let sized = PurseEntry(id: "comfyui", name: "ComfyUI", amount: 3000,
                               currency: PurseEntry.creditsCurrency, reportedAt: Date(timeIntervalSince1970: 1), basis: 3000)
        let spent = PurseEntry(id: "comfyui", name: "ComfyUI", amount: 2164,
                               currency: PurseEntry.creditsCurrency, reportedAt: Date(timeIntervalSince1970: 2))
        let kept = PurseLedger.merging([spent], into: [sized])
        #expect(kept[0].amount == 2164)
        #expect(kept[0].basis == 3000)
        let resized = PurseEntry(id: "comfyui", name: "ComfyUI", amount: 2164,
                                 currency: PurseEntry.creditsCurrency, reportedAt: Date(timeIntervalSince1970: 3), basis: 6000)
        #expect(PurseLedger.merging([resized], into: kept)[0].basis == 6000)
    }

    @Test("A second report of the same name replaces the amount")
    func sameNameReplaces() {
        let first = PurseEntry(
            id: "assemblyai", name: "AssemblyAI", amount: 10,
            currency: "USD", reportedAt: Date(timeIntervalSince1970: 1)
        )
        let again = PurseEntry(
            id: "assemblyai", name: "AssemblyAI", amount: 46.04,
            currency: "USD", reportedAt: Date(timeIntervalSince1970: 2)
        )
        let merged = PurseLedger.merging([again], into: [first])
        #expect(merged.count == 1)
        #expect(merged[0].amount == 46.04)
    }

    @Test("The file round-trips")
    func fileRoundTrip() throws {
        let url = FileManager.default.temporaryDirectory
            .appending(path: "purse-\(UUID().uuidString).json")
        let entry = PurseEntry(
            id: "comfyui", name: "ComfyUI", amount: 2164,
            currency: PurseEntry.creditsCurrency, reportedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
        PurseLedger.store([entry], to: url)
        let loaded = PurseLedger.load(from: url)
        #expect(loaded == [entry])
        try? FileManager.default.removeItem(at: url)
    }

    @Test("A report names credits when the unit says so")
    func reportUnit() throws {
        let data = Data("""
        {"entries":[
          {"name":"ComfyUI","amount":2164,"unit":"credits","topUp":3000},
          {"name":"RunPod","amount":7.47,"currency":"USD"}
        ]}
        """.utf8)
        let incoming = try JSONDecoder().decode(PurseReport.Incoming.self, from: data)
        let entries = PurseReport.entries(in: incoming, at: Date(timeIntervalSince1970: 10))
        #expect(entries.map(\.id) == ["comfyui", "runpod"])
        #expect(entries[0].currency == "credits")
        #expect(entries[1].currency == "USD")
        #expect(entries[0].basis == 3000)
        #expect(entries[1].basis == nil)
    }
}
