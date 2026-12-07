import Foundation

/// The coding agents Pulse tracks.
///
/// Each reports its own usage, by routes that have almost nothing in common —
/// see `ClaudeCodeUsageService`, `CodexUsageService`, `AntigravityUsageService`,
/// `CursorUsageService` and the key-based ones.
enum Provider: String, CaseIterable, Identifiable, Codable, Sendable {
    case claudeCode
    case codex
    case openAI
    case kiro
    case antigravity
    case cursor
    case openCodeGo
    case kimiCode
    case ollamaCloud
    case zai
    case glmCoding
    case minimax
    case copilot
    case grok
    case grokBot
    case volcengine
    case commandCode
    case deepSeek
    case devin
    case xiaomiMiMo
    case sub2api
    case newAPI
    case v2ex
    case qoder
    case stepFun
    case xai

    // Providers described by a `ProviderProfile`, each in its own file under
    // `Providers/Profiled/`. Every switch below hands them to that profile.
    case clinePass
    case dimAgent
    case alibabaCodingPlan
    case alibabaTokenPlan
    case qwenCloud
    case factory
    case gemini
    case kiloCode
    case augment
    case jetBrainsAI
    case t3Chat
    case synthetic
    case elevenLabs
    case warp
    case windsurf
    case bifrost
    case chutes
    case longCat
    case zoomMate
    case notionAI
    case ibmBob
    case nousPortal
    case raycastAI
    case gitKraken
    case xKiro
    case abacus
    case moonshot
    case hyper
    case atlasCloud
    case poe
    case venice
    case openAIPlatform
    case amp
    case zed
    case sakana
    case mistral
    case codebuff
    case llmProxy
    case liteLLM
    case aixy
    case neuralwatt
    case clawRouter
    case zenMux
    case v0
    case devPass
    case perplexity
    case manus
    case huggingFace
    case deepInfra
    case xaiAPI
    case replicate
    case typeSafe
    case vercelAIGateway
    case openDesign
    case trustedRouter
    case siliconFlow
    case tripo
    case workBuddy
    case helmcode
    case siliconFlowChina
    /// **Not one provider: every program in the extensions folder.** Each
    /// extension is an account of this one — `AccountKey(.pulseExtension,
    /// slot: <the extension's id>)` — so the rail, the cache, the settings
    /// panes and `--json` carry it the way they carry an added account,
    /// without a case per program. There is never a primary account of it,
    /// and it is left out of `builtIn`, which is what every list of "the
    /// providers" means. See `PulseExtension` and Docs/extensions.md.
    case pulseExtension = "extension"

    /// One reported balance: a place the user topped up, which Pulse does not
    /// read. Each entry is an account of this case (`purse#<id>`), the way an
    /// extension is an account of `.pulseExtension`. Left out of `builtIn`,
    /// so it never appears in the provider chooser and is never fetched.
    case purse = "purse"

    /// The providers Pulse ships, which is what the chooser, the defaults and
    /// every "each provider's first account" list are built from.
    static let builtIn = allCases.filter { $0 != .pulseExtension && $0 != .purse }

    /// The providers written case by case, and the extension type: everything
    /// `Provider` has that is not a `ProviderProfile`. Switches that need a
    /// case-by-case answer switch over this, so a profiled provider —
    /// answered from its profile — is named in none of them. Raw values are
    /// identical to `Provider`'s, which is what lets `handWritten` below be a
    /// plain `init(rawValue:)`.
    enum HandWrittenProvider: String, CaseIterable, Sendable {
        case claudeCode
        case codex
        case openAI
        case kiro
        case antigravity
        case cursor
        case openCodeGo
        case kimiCode
        case ollamaCloud
        case zai
        case glmCoding
        case minimax
        case copilot
        case grok
        case grokBot
        case volcengine
        case commandCode
        case deepSeek
        case devin
        case xiaomiMiMo
        case sub2api
        case newAPI
        case v2ex
        case qoder
        case stepFun
        case xai
        case pulseExtension = "extension"
    }

    /// This provider's hand-written case, or nil when it is answered by a
    /// `ProviderProfile` instead. Exactly one of `handWritten` and `profile`
    /// is non-nil for every case.
    var handWritten: HandWrittenProvider? { HandWrittenProvider(rawValue: rawValue) }

    /// How an account is paid for, which is what Pulse sorts providers by.
    ///
    /// **Two kinds of account, and they want different things from Pulse.** A
    /// subscription sells a plan with limits that turn over on a clock, and its
    /// figure is a percentage the provider states. An API account is money
    /// drawn down by the call, with no allowance: its figure is a balance or a
    /// spend, and its ring only exists against a denominator Pulse watched or
    /// the reader typed (see DeepSeek's).
    ///
    /// A provider that has both is filed under the one its buyers mostly pay
    /// for: a plan with a balance beside it is a subscription.
    enum Billing: String, Sendable, CaseIterable {
        case subscription
        case api
    }

    var billing: Billing {
        if self == .purse { return .api }
        if let profile { return profile.billing }
        switch self {
        case .deepSeek, .sub2api, .newAPI, .openAI, .xai: return .api
        default: return .subscription
        }
    }

    var id: String { rawValue }

    /// Product names, left untranslated.
    var displayName: String {
        if self == .purse { return "Top-up" }
        guard let written = handWritten else { return profile?.displayName ?? rawValue }
        return switch written {
        case .claudeCode: "Claude Code"
        case .codex: "Codex"
        case .openAI: "OpenAI"
        case .kiro: "Kiro"
        case .antigravity: "Antigravity"
        case .cursor: "Cursor"
        case .openCodeGo: "OpenCode Go"
        case .kimiCode: "Kimi Code"
        case .ollamaCloud: "Ollama Cloud"
        case .zai: "z.ai"
        case .glmCoding: "Zhipu"
        // One provider for both storefronts, minimax.io and minimaxi.com:
        // which one is a setting (`AppSettings.minimaxSite`), as Qoder's is.
        case .minimax: "MiniMax"
        case .copilot: "GitHub Copilot"
        case .grok: "Grok"
        case .grokBot: "Grok Bot"
        case .volcengine: "Volcengine"
        case .commandCode: "Command Code"
        case .deepSeek: "DeepSeek"
        case .devin: "Devin"
        case .xiaomiMiMo: "Xiaomi Coding Plan"
        case .sub2api: "sub2api"
        case .newAPI: "New API"
        case .v2ex: "V2EX"
        case .qoder: "Qoder"
        case .stepFun: "StepFun"
        case .xai: "xAI"
        case .pulseExtension: "Extension"
        }
    }

    /// The parent brand's mark rather than the CLI-specific one — these read
    /// better at ring size and are what people recognise.
    var iconResource: String {
        guard let written = handWritten else { return profile?.iconResource ?? "extension" }
        return switch written {
        case .claudeCode: "claude"
        case .codex, .openAI: "openai"
        case .kiro: "kiro"
        case .antigravity: "antigravity"
        case .cursor: "cursor"
        case .openCodeGo: "opencode"
        case .kimiCode: "kimi"
        case .ollamaCloud: "ollama"
        case .zai, .glmCoding: "zai"
        // One mark for both, since there is only one brand. Two accounts of one
        // provider already share a mark on the rail; this is the same case.
        case .minimax: "minimax"
        case .copilot: "github"
        case .grok: "grok"
        case .grokBot, .xai: "xai"
        case .volcengine: "volcengine"
        case .commandCode: "commandcode"
        case .deepSeek: "deepseek"
        case .devin: "devin"
        case .xiaomiMiMo: "xiaomimimo"
        case .sub2api: "sub2api"
        case .newAPI: "newapi"
        case .v2ex: "v2ex"
        case .qoder: "qoder"
        case .stepFun: "stepfun"
        case .pulseExtension: "extension"
        }
    }

    /// Whether this agent leaves transcripts on disk that Pulse can read.
    var keepsLocalTranscripts: Bool {
        guard let written = handWritten else { return false }
        return switch written {
        case .claudeCode, .codex: true
        // Antigravity is an editor and keeps nothing. OpenCode *does* keep
        // sessions with token counts — `opencode stats` adds them up — but in
        // its own store rather than the JSONL both CLIs above write, so the
        // ledger cannot read it yet. False here means "no history shown",
        // which is true today and better than a column of zeroes.
        case .openAI, .kiro, .antigravity, .cursor, .openCodeGo, .kimiCode, .ollamaCloud,
             .zai, .glmCoding, .minimax, .copilot, .grok, .grokBot,
             .volcengine, .commandCode, .deepSeek, .devin, .xiaomiMiMo, .sub2api,
             .newAPI, .v2ex, .qoder, .stepFun, .xai, .pulseExtension: false
        }
    }

    /// Whether Pulse can determine that this provider's local agent is in the
    /// middle of a turn.
    var supportsLocalActivity: Bool {
        guard let written = handWritten else { return false }
        return switch written {
        case .claudeCode, .codex, .kiro, .zai, .glmCoding, .commandCode, .antigravity: true
        case .cursor, .openCodeGo, .kimiCode, .ollamaCloud,
             .minimax, .copilot, .grok, .grokBot, .volcengine,
             .deepSeek, .devin, .xiaomiMiMo,
             .sub2api, .newAPI, .v2ex, .qoder, .stepFun, .openAI, .xai, .pulseExtension: false
        }
    }

    /// Whether this provider's limits can be drawn as one ring per model group.
    var splitsByModelGroup: Bool { self == .antigravity }

    /// How many rings a split account can produce. Fixed rather than counted
    /// from a reading, so the rail's own budget does not move when a provider
    /// answers with one group short. Three since Antigravity added a weekly
    /// allowance of its own for Gemini 4 Argon beside the Gemini and the
    /// Claude-and-GPT ones (issue #106); at two, the third group left a split
    /// account whole. The budget an account actually reserves is the groups
    /// chosen to show (`AppSettings.shownModelGroups`), or this.
    var modelGroupCount: Int { splitsByModelGroup ? 3 : 1 }

    /// Whether a spending history can be shown for this provider at all.
    ///
    /// **Not the same question as `keepsLocalTranscripts`.** Two sources
    /// answer it: the CLIs leave session files on this Mac, and Z.ai and Zhipu
    /// publish the account's own statistics, which cover every machine but
    /// give one token total per model, so nothing can be priced
    /// (`UsageLedger.Origin` keeps these straight).
    /// OpenCode Go joins them once its console session is kept: the console's
    /// request log is the account's own record, priced as charged. DeepSeek
    /// likewise once its console's sign-in is kept: the console's day-by-day
    /// usage, charged in the account's own currency.
    ///
    /// **Exactly where the detailed card has one** (`cardHistory`), the Token
    /// spend agents that borrow a provider's mark included (MiniMax Code for
    /// MiniMax, the Kimi CLI for Kimi Code).
    var providesHistory: Bool { cardHistory != nil }

    /// Whether the route to this provider's figures is a choice.
    ///
    /// **Every provider with more than one route offers the choice**, with
    /// *Automatic* the default: the list is `UsageSource.options(for:)`, so
    /// the picker and the stored setting cannot disagree about it. Cursor has
    /// exactly one route, a login it stored, so it is stated rather than
    /// offered (`statedRoute`).
    /// **Not `keepsLocalTranscripts`**, which it used to be: Volcengine has two
    /// routes and no transcripts.
    var hasSourceChoice: Bool {
        UsageSource.options(for: AccountKey(self)).count > 1
    }

    /// What the *Read usage from* row says for a provider with one route, so
    /// every provider's Connection group starts with the same row (2026-12-02).
    /// Nil where there is a choice, and for extensions, whose own pane names
    /// the program.
    var statedRoute: (name: String, note: String)? {
        if hasSourceChoice || self == .pulseExtension { return nil }
        if let soleRoute { return soleRoute }
        if self == .copilot {
            return (String.localized("GitHub account"),
                    String.localized("Uses the GitHub account you sign in to below."))
        }
        if usesServerAddress {
            return (String.localized("API key and address"),
                    String.localized("Asks the address you enter below, with its key."))
        }
        if usesSessionCookie || readsBrowserStorage {
            return (String.localized("Browser session"),
                    String.localized("Uses the session read from your browser below."))
        }
        if usesAPIKey {
            return (String.localized("API key"), String.localized("Uses the key you enter below."))
        }
        return nil
    }

    /// The one route this provider has, named for the settings row that
    /// states it rather than offering a picker. Nil where the row is never
    /// drawn — a provider with a choice of routes, or one whose credential is
    /// a key the user pastes.
    ///
    /// **Exhaustive on purpose.** A ternary in `SettingsView` once let every
    /// provider but Cursor fall through to Antigravity's words, so Grok's pane
    /// described a route and an app it has nothing to do with.
    var soleRoute: (name: String, note: String)? {
        guard let written = handWritten else { return profile?.soleRoute?() }
        return switch written {
        case .cursor:
            (String.localized("Cursor's own login"),
             String.localized("Uses the login Cursor already saved."))
        case .grok:
            (String.localized("Grok's own login"),
             String.localized("Uses the login Grok's CLI already saved."))
        case .kiro:
            (String.localized("Kiro CLI ACP"),
             String.localized("Uses Kiro CLI's signed-in session without reading its credentials."))
        // Either a choice of routes, a key the user pastes, or a sign-in row
        // drawn by `AccountConnectionGroup` (Copilot, Grok Bot).
        case .claudeCode, .codex, .antigravity, .openCodeGo, .kimiCode, .ollamaCloud,
             .zai, .glmCoding, .minimax, .copilot, .grokBot, .volcengine,
             .commandCode, .deepSeek, .devin, .xiaomiMiMo, .sub2api, .newAPI, .v2ex, .qoder, .stepFun, .openAI, .xai:
            nil
        // Stated on its own pane, which names the program instead.
        case .pulseExtension:
            nil
        }
    }

    /// Whether Pulse needs an API key from the user for this one.
    var usesAPIKey: Bool {
        if let profile { return profile.credential != .localLogin }
        return [.openAI, .openCodeGo, .kimiCode, .ollamaCloud, .zai, .glmCoding, .minimax, .volcengine,
         .commandCode, .deepSeek, .devin, .xiaomiMiMo, .sub2api, .newAPI,
         .v2ex, .qoder, .stepFun, .xai].contains(self)
    }

    /// Whether this Mac can see the thing this provider is billing for.
    var spendingIsWatchedLocally: Bool {
        if let profile { return profile.spendingIsWatchedLocally && !profile.reportsSpendableBalance }
        if reportsSpendableBalance { return false }
        return self != .v2ex
    }

    /// Whether this provider reports a prepaid balance that can be compared
    /// against a figure — so a "warn me below" line is worth offering.
    var reportsSpendableBalance: Bool {
        profile?.reportsSpendableBalance ?? [.deepSeek, .commandCode, .sub2api, .newAPI, .openAI, .xai].contains(self)
    }

    /// Whether this provider is somebody's own deployment, so Pulse has to be
    /// told where it is.
    var usesServerAddress: Bool {
        if let profile { return profile.credential == .keyAndAddress }
        return [.sub2api, .newAPI].contains(self)
    }

    /// Whether the pasted credential is a pair rather than one token.
    var usesKeyPair: Bool { self == .volcengine }

    /// Whether what the user pastes is a browser session rather than an API key.
    var usesSessionCookie: Bool {
        if case .sessionCookie = profile?.credential { return true }
        return [.ollamaCloud, .xiaomiMiMo, .qoder, .stepFun].contains(self)
    }

    /// Whether this provider's credential is read out of a browser rather than
    /// out of another tool's files.
    var readsBrowserStorage: Bool {
        if case .browserStorage = profile?.credential { return true }
        return usesSessionCookie || self == .devin || self == .xai
    }

    /// Whether Pulse holds a credential of its own for this provider.
    var keepsOwnCredential: Bool { usesAPIKey || self == .copilot }
}
