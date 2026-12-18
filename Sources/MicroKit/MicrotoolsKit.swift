import SwiftUI
#if os(iOS)
import UIKit
#endif

// ADHD Microtools — shared design kit.
//
// One look for every tool in the suite, so a user who has learned one has
// learned them all: a dark ground in the app's own hue, one glowing mark,
// rounded type that follows the system text size, one white main button at
// thumb height, quiet secondary actions, and a pill that says what just
// happened.
//
// WHERE THIS FILE LIVES
//   microkit/Sources/MicroKit/MicrotoolsKit.swift      ← the source of truth
//   catch-the-thought/CatchTheThought/Kit/MicrotoolsKit.swift  ← a copy
// Every app except Catch gets the kit by importing MicroKit. Catch has no
// MicroKit dependency (its CI can't resolve a local path package), so it
// carries a byte-identical copy; `scripts/check-kit-sync.sh` in Catch and in
// MicroKit verifies the two match. Change this one, then copy it to Catch.
// (`public` is harmless in Catch's app target — it is there for the package.)
//
// Nothing here knows which app it is in. The app describes itself once, at
// its root, with `.kitIdentity(...)`.

// MARK: - Identity

public enum Kit {
    /// What makes one microtool recognisably itself: its hue and its mark.
    /// Two things, not one — hue alone can't tell apps apart for everyone.
    public struct Identity: Equatable, Sendable {
        public var name: String
        public var hue: Color
        /// SF Symbol name drawn inside the orb.
        public var mark: String

        public init(name: String, hue: Color, mark: String) {
            self.name = name
            self.hue = hue
            self.mark = mark
        }

        /// Used only until an app sets its own (previews, tests).
        public static let placeholder = Identity(name: "Microtool", hue: .indigo, mark: "circle")
    }

    // MARK: Ground

    /// What the whole screen is saying. The ground colour carries state so
    /// it can be read without reading: a glance, or the edge of your vision.
    public enum Stage: Equatable, Sendable {
        /// Waiting for you. The app's own hue.
        case ready
        /// Busy on your behalf. The app's hue, dimmed — never a different
        /// colour, because every other colour already means something.
        case working
        /// The microphone is live. Pink in every app.
        case listening
        /// Act now: something you set up has come due. Orange in every app.
        /// For things the user asked to be told about — never as a nag.
        case attention
    }

    public static func groundColors(hue: Color, stage: Stage) -> [Color] {
        switch stage {
        case .ready: [hue.opacity(0.85), .black]
        case .working: [hue.opacity(0.45), .black]
        case .listening: [Palette.listening.opacity(0.9), .purple, .black]
        case .attention: [Palette.attention.opacity(0.85), .black]
        }
    }

    // MARK: Colour

    /// State colours mean the same thing in every app. They are not
    /// decoration and are never used as an app's hue.
    public enum Palette {
        /// The microphone is live.
        public static let listening = Color.pink
        /// Act now.
        public static let attention = Color.orange
        /// It worked.
        public static let done = Color.green
        /// It didn't.
        public static let failed = Color.red
        /// Label on a main button.
        public static let ink = Color(red: 0.08, green: 0.09, blue: 0.17)
    }

    // MARK: Type

    /// The suite's type sizes. All of them follow the system text size.
    public enum TypeRole: CaseIterable, Sendable {
        /// The one big figure on a screen: a countdown, a duration.
        case number
        /// The one line that says what to do.
        case title
        /// A running clock. Monospaced digits so it doesn't jitter.
        case timer
        /// A supporting sentence.
        case line
        /// Reassurance and fine print.
        case note

        /// Point size at the default text size.
        public var baseSize: CGFloat {
            switch self {
            case .number: 72
            case .title: 36
            case .timer: 28
            case .line: 16
            case .note: 13
            }
        }

        public var textStyle: Font.TextStyle {
            switch self {
            case .number, .title: .largeTitle
            case .timer: .title
            case .line: .callout
            case .note: .footnote
            }
        }

        public var weight: Font.Weight {
            switch self {
            case .number: .bold
            case .title: .semibold
            case .timer: .medium
            case .line, .note: .regular
            }
        }

        /// Hero roles use the rounded face; running text uses the default.
        public var isRounded: Bool {
            switch self {
            case .number, .title, .timer: true
            case .line, .note: false
            }
        }
    }

    // MARK: Haptics

    /// One vocabulary of clicks, so the hand learns it once. These apps are
    /// used mid-walk and mid-conversation; the click is the confirmation.
    public enum Haptic: CaseIterable, Sendable {
        /// Something began (the mic went live, a timer was armed).
        case start
        /// It ended and is being dealt with.
        case stop
        /// It worked.
        case done
        /// It didn't.
        case failed

        public var feedback: SensoryFeedback {
            switch self {
            case .start: .impact(weight: .heavy)
            case .stop: .impact(flexibility: .soft)
            case .done: .success
            case .failed: .error
            }
        }
    }

    /// The live-recording clock, e.g. "1:15".
    public static func clock(_ elapsed: TimeInterval) -> String {
        let total = max(0, Int(elapsed))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - Environment

// Each app has its own defaults domain. Never override a system request
// for less movement or stronger contrast.
public extension Kit {
    struct Comfort: Equatable, Sendable {
        public let quiet: Bool
        public let reduceMotion: Bool
        public let strongerContrast: Bool
        public let largeControls: Bool
        public let haptics: Bool

        public init(quiet: Bool = false, systemReduceMotion: Bool = false,
                    systemContrast: Bool = false, largeControls: Bool = false,
                    haptics: Bool = true) {
            self.quiet = quiet
            reduceMotion = quiet || systemReduceMotion
            strongerContrast = quiet || systemContrast
            self.largeControls = largeControls
            self.haptics = haptics
        }
    }
}

private enum ComfortKey {
    static let quiet = "littlecatches.quiet"
    static let large = "littlecatches.largeControls"
    static let haptics = "littlecatches.haptics"
}

public extension EnvironmentValues {
    @Entry var kitComfort = Kit.Comfort()
}

private struct KitPreferences: ViewModifier {
    @AppStorage(ComfortKey.quiet) private var quiet = false
    @AppStorage(ComfortKey.large) private var large = false
    @AppStorage(ComfortKey.haptics) private var haptics = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        content.environment(\.kitComfort, Kit.Comfort(
            quiet: quiet, systemReduceMotion: reduceMotion, systemContrast: contrast == .increased,
            largeControls: large, haptics: haptics
        ))
    }
}

/// Existing apps embed this in their Settings navigation stack.
public struct KitAccessLink: View {
    private let settings: KitAccessSettings

    public init(phrase: String, shortcut: String, quickAccess: String, hasHaptics: Bool = true) {
        settings = KitAccessSettings(phrase: phrase, shortcut: shortcut, quickAccess: quickAccess, hasHaptics: hasHaptics)
    }

    public var body: some View {
        NavigationLink {
            settings
        } label: {
            Label("Accessibility & shortcuts", systemImage: "accessibility")
        }
    }
}

/// Both destinations are bundled. Help and the full policy work offline,
/// even when the public website is unavailable.
public struct KitGuideLinks: View {
    private let name: String
    private let firstStep: String
    private let recovery: String
    private let data: String
    private let sharing: String
    private let removal: String

    public init(name: String, firstStep: String, recovery: String, data: String,
                sharing: String, removal: String) {
        self.name = name
        self.firstStep = firstStep
        self.recovery = recovery
        self.data = data
        self.sharing = sharing
        self.removal = removal
    }

    private var contact: some View {
        Section("Contact") {
            Text("Include the app version and steps to repeat the problem. Leave out personal notes, recordings and screenshots with private information.")
            if let url = URL(string: "mailto:hello@littlecatches.com") {
                Link("hello@littlecatches.com", destination: url)
                    .foregroundStyle(.primary)
                    .underline()
                    .textSelection(.enabled)
            }
            let info = Bundle.main.infoDictionary
            let version = info?["CFBundleShortVersionString"] as? String ?? "–"
            let build = info?["CFBundleVersion"] as? String ?? "–"
            Text("\(name) \(version) (\(build))").textSelection(.enabled)
        }
    }

    public var body: some View {
        NavigationLink {
            List {
                Section("Try it") { Text(firstStep) }
                Section("If you get stuck") { Text(recovery) }
                contact
            }
            .navigationTitle("Quick help")
        } label: {
            Label("Quick help", systemImage: "questionmark.circle")
        }
        NavigationLink {
            List {
                Section("What stays on your device") { Text(data) }
                Section("Sharing and services") { Text(sharing) }
                Section("Keeping and deleting data") { Text(removal) }
                Section("Your choices") {
                    Text("No Little Catches account is required. We don’t sell your data or include ads or analytics. Your device backups may include app data. You can change permissions in Settings. Removing local data won’t erase copies you shared.")
                    Text("If you email support, we use your address and message to answer you. You can request deletion by email.")
                }
                Section { Text("Little Catches · C. Alex Young · December 18, 2026") }
                contact
            }
            .navigationTitle("Privacy policy")
        } label: {
            Label("Privacy policy", systemImage: "hand.raised")
        }
    }
}

/// Compact entry point for tools without a settings screen.
public struct KitAccessGear: View {
    @State private var presented = false
    private let settings: KitAccessSettings

    public init(phrase: String, shortcut: String, quickAccess: String, guide: KitGuideLinks? = nil) {
        settings = KitAccessSettings(phrase: phrase, shortcut: shortcut, quickAccess: quickAccess, guide: guide)
    }

    public var body: some View {
        KitGear { presented = true }
            .sheet(isPresented: $presented) {
                NavigationStack {
                    settings.toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { presented = false }
                        }
                    }
                }
            }
    }
}

public struct KitAccessSettings: View {
    @AppStorage(ComfortKey.quiet) private var quiet = false
    @AppStorage(ComfortKey.large) private var large = false
    @AppStorage(ComfortKey.haptics) private var haptics = true
    private let phrase: String
    private let shortcut: String
    private let quickAccess: String
    private let hasHaptics: Bool
    private let guide: KitGuideLinks?

    public init(phrase: String, shortcut: String, quickAccess: String, hasHaptics: Bool = true, guide: KitGuideLinks? = nil) {
        self.guide = guide
        self.phrase = phrase
        self.shortcut = shortcut
        self.quickAccess = quickAccess
        self.hasHaptics = hasHaptics
    }

    public var body: some View {
        Form {
            Section {
                Toggle("Quiet mode", isOn: $quiet)
                    .accessibilityHint("Reduces motion and hides shortcut tips.")
                Toggle("Larger controls", isOn: $large)
                if hasHaptics {
                    Toggle("Haptic feedback", isOn: $haptics)
                        .accessibilityHint("Controls taps from this app. System alerts are unchanged.")
                }
            } footer: {
                Text("Quiet mode reduces movement and hides tips. These choices apply only to this app. Your iPhone’s Reduce Motion and Increase Contrast settings still apply.")
            }

            if let guide { Section { guide } }

            Section("Siri & Shortcuts") {
                Text("Say “Siri, \(phrase)”")
                Text(shortcut)
                if let url = URL(string: "shortcuts://") {
                    Link("Open Shortcuts", destination: url)
                }
                DisclosureGroup("More ways to start") {
                    Text(quickAccess)
                    Text("If your iPhone has an Action button, go to Settings → Action Button, select Shortcut and choose your saved shortcut.")
                }
            }
        }
        .navigationTitle("Accessibility & shortcuts")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

private struct KitIdentityKey: EnvironmentKey {
    static let defaultValue = Kit.Identity.placeholder
}

public extension EnvironmentValues {
    var kitIdentity: Kit.Identity {
        get { self[KitIdentityKey.self] }
        set { self[KitIdentityKey.self] = newValue }
    }
}

public extension View {
    /// Tells the kit which app it is in. Set once, at the root. Sheets get
    /// their own environment, so pass it into those too.
    func kitIdentity(_ identity: Kit.Identity) -> some View {
        environment(\.kitIdentity, identity).modifier(KitPreferences())
    }

    /// Sets text in one of the suite's type roles.
    func kitFont(_ role: Kit.TypeRole) -> some View {
        modifier(KitFont(role: role))
    }
}

private struct KitFont: ViewModifier {
    let role: Kit.TypeRole
    @ScaledMetric private var size: CGFloat

    init(role: Kit.TypeRole) {
        self.role = role
        _size = ScaledMetric(wrappedValue: role.baseSize, relativeTo: role.textStyle)
    }

    func body(content: Content) -> some View {
        content
            .font(.system(size: size, weight: role.weight, design: role.isRounded ? .rounded : .default))
            .kitMonospacedDigit(role == .timer || role == .number)
    }
}

private extension View {
    @ViewBuilder
    func kitMonospacedDigit(_ on: Bool) -> some View {
        if on { self.monospacedDigit() } else { self }
    }
}

// MARK: - Ground

/// The full-screen background. Give it the stage; it fades between them.
public struct KitGround: View {
    @Environment(\.kitComfort) private var comfort
    private let stage: Kit.Stage
    @Environment(\.kitIdentity) private var identity

    public init(stage: Kit.Stage) {
        self.stage = stage
    }

    public var body: some View {
        LinearGradient(
            colors: Kit.groundColors(hue: identity.hue, stage: stage),
            startPoint: .top, endPoint: .bottom
        )
        .ignoresSafeArea()
        .overlay(Color.black.opacity(comfort.strongerContrast ? 0.46 : 0).ignoresSafeArea())
        .animation(comfort.reduceMotion ? nil : .easeInOut(duration: 0.4), value: stage)
        .accessibilityHidden(true)
    }
}

// MARK: - Orb

/// The app's mark in a glowing disc of its hue. Breathes slowly while the
/// app is waiting for you; perfectly still under Reduce Motion.
public struct KitOrb: View {
    @Environment(\.kitComfort) private var comfort
    private let diameter: CGFloat
    private let breathes: Bool
    private let markScale: CGFloat

    @Environment(\.kitIdentity) private var identity
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var inhale = false

    /// - Parameters:
    ///   - diameter: 132 for a screen's hero; about 64 when something else
    ///     (a number, an intention) is the hero.
    ///   - breathes: pass `false` wherever the orb is not the thing to look
    ///     at, so it never pulls the eye from what is.
    ///   - markScale: the mark's size as a share of the diameter. Leave it
    ///     alone on screen; the app icons use a larger mark so it reads at
    ///     home-screen size.
    public init(diameter: CGFloat = 132, breathes: Bool = true, markScale: CGFloat = 0.42) {
        self.diameter = diameter
        self.breathes = breathes
        self.markScale = markScale
    }

    /// Re-evaluated on every render, so turning Reduce Motion on while the
    /// orb is on screen stills it.
    private var isBreathing: Bool { breathes && !reduceMotion && !comfort.quiet }

    public var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [.white.opacity(0.55), identity.hue, identity.hue.opacity(0.55)],
                        center: UnitPoint(x: 0.35, y: 0.3),
                        startRadius: 0, endRadius: diameter * 0.75
                    )
                )
                .shadow(color: identity.hue.opacity(comfort.quiet ? 0 : 0.7), radius: diameter * 0.28)
            if ["catch", "hold", "ramp", "runway", "actual", "sweep", "snap", "faces"].contains(
                identity.name.lowercased())
            {
                KitEmblem(name: identity.name.lowercased())
                    .frame(width: diameter * markScale * 1.38, height: diameter * markScale * 1.38)
                    .accessibilityHidden(true)
            } else {
                Image(systemName: identity.mark)
                    .font(.system(size: diameter * markScale, weight: .semibold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: diameter, height: diameter)
        .scaleEffect(isBreathing && inhale ? 1.06 : 1)
        .animation(
            isBreathing ? .easeInOut(duration: 2).repeatForever(autoreverses: true) : nil,
            value: inhale
        )
        .onAppear { inhale = true }
        .accessibilityHidden(true)
    }
}

// MARK: - Listening

/// The live-microphone display: a disc that swells with your voice, rings
/// that pulse outward, and a clock. Under Reduce Motion the rings hold
/// still and the disc keeps its size — the pink ground and the clock
/// already say "recording".
public struct KitListening: View {
    @Environment(\.kitComfort) private var comfort
    private let level: Float
    private let elapsed: TimeInterval
    private let hint: String

    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    private var reduceMotion: Bool { systemReduceMotion || comfort.quiet }
    @State private var pulse = false

    /// - Parameters:
    ///   - level: 0…1 input level.
    ///   - hint: what a tap does now, e.g. "Tap anywhere to stop".
    public init(level: Float, elapsed: TimeInterval, hint: String) {
        self.level = level
        self.elapsed = elapsed
        self.hint = hint
    }

    private var swell: CGFloat { reduceMotion ? 0 : CGFloat(level) * 60 }

    public var body: some View {
        VStack(spacing: 28) {
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .stroke(Color.white.opacity(0.25), lineWidth: 2)
                        .scaleEffect(reduceMotion ? 1.15 + Double(i) * 0.2 : (pulse ? 1.6 + Double(i) * 0.2 : 1))
                        .opacity(reduceMotion ? 0.35 : (pulse ? 0 : 0.6))
                        .animation(
                            reduceMotion ? nil :
                                .easeOut(duration: 1.6).repeatForever(autoreverses: false).delay(Double(i) * 0.4),
                            value: pulse
                        )
                }
                Circle()
                    .fill(.white)
                    .frame(width: 140 + swell, height: 140 + swell)
                    .shadow(color: Kit.Palette.listening.opacity(0.6), radius: 30)
                    .animation(.easeOut(duration: 0.1), value: level)
                Image(systemName: "mic.fill")
                    .font(.system(size: 56, weight: .bold))
                    .foregroundStyle(Kit.Palette.listening)
            }
            .frame(width: 240, height: 240)
            .onAppear { pulse = true }
            .accessibilityHidden(true)

            Text(Kit.clock(elapsed))
                .kitFont(.timer)
                .foregroundStyle(.white)
                .accessibilityLabel("Recording, \(Int(elapsed)) seconds")
            Text(hint)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.85))
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Buttons

/// The one main action on a screen: full width, at thumb height, white with
/// a dark label. One per screen — if a second thing wants this style, one of
/// them is not the main action.
public struct KitMainButtonStyle: ButtonStyle {
    @Environment(\.kitComfort) private var comfort
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.semibold))
            .foregroundStyle(Kit.Palette.ink)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: comfort.largeControls ? 42 : 28)
            .padding(.vertical, 15)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white))
            .opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.35)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// The second-most-likely action when a screen really has one (Hold's
/// "Extend"): as wide and as easy to hit as the main button, but outlined,
/// so it never competes with it.
public struct KitSecondaryButtonStyle: ButtonStyle {
    @Environment(\.kitComfort) private var comfort
    @Environment(\.isEnabled) private var isEnabled

    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(.white)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, minHeight: comfort.largeControls ? 36 : 24)
            .padding(.vertical, 13)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(.white.opacity(configuration.isPressed ? 0.22 : 0.12))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(.white.opacity(comfort.strongerContrast ? 0.9 : 0.35), lineWidth: 1)
            )
            .opacity(isEnabled ? 1 : 0.35)
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// A secondary action: quiet to look at, but still comfortably readable
/// at arm's length and a full 44-point target to hit.
public struct KitQuietButtonStyle: ButtonStyle {
    @Environment(\.kitComfort) private var comfort
    private let isDestructive: Bool
    @Environment(\.isEnabled) private var isEnabled

    public init(isDestructive: Bool = false) {
        self.isDestructive = isDestructive
    }

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(isDestructive ? Kit.Palette.failed : Color.primary)
            .opacity(isEnabled ? (configuration.isPressed ? 0.5 : (comfort.strongerContrast ? 1 : 0.8)) : 0.3)
            .frame(minWidth: 44, minHeight: comfort.largeControls ? 56 : 44)
            .contentShape(Rectangle())
    }
}

public extension ButtonStyle where Self == KitMainButtonStyle {
    static var kitMain: KitMainButtonStyle { KitMainButtonStyle() }
}

public extension ButtonStyle where Self == KitSecondaryButtonStyle {
    static var kitSecondary: KitSecondaryButtonStyle { KitSecondaryButtonStyle() }
}

public extension ButtonStyle where Self == KitQuietButtonStyle {
    static var kitQuiet: KitQuietButtonStyle { KitQuietButtonStyle() }
    /// A quiet action that removes something. Coloured, and kept at the far
    /// end of its row — never beside the main button.
    static var kitQuietDestructive: KitQuietButtonStyle { KitQuietButtonStyle(isDestructive: true) }
}

/// The quiet actions that sit under a main button. Side by side when they
/// fit; stacked when they don't (large text sizes, long labels), so nothing
/// is ever squeezed or clipped.
public struct KitQuietRow<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 24) { content }.fixedSize(horizontal: true, vertical: false)
            VStack(spacing: 0) { content }
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Chip

/// A one-word choice you can switch on or off — a label for a timer, a kind
/// of task. Always optional: nothing in the suite makes you pick one.
public struct KitChip: View {
    @Environment(\.kitComfort) private var comfort
    private let title: String
    private let isSelected: Bool
    private let action: () -> Void

    public init(_ title: String, isSelected: Bool, action: @escaping () -> Void) {
        self.title = title
        self.isSelected = isSelected
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.medium))
                // A chip grows taller before it cuts its own word short:
                // two lines, then a slight shrink, never an ellipsis on a
                // one-word choice at large text sizes.
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .frame(minHeight: comfort.largeControls ? 56 : 44)
                .frame(maxWidth: .infinity)
                .background(Capsule().fill(.white.opacity(isSelected ? 0.9 : 0.12)))
                .foregroundStyle(isSelected ? Kit.Palette.ink : .white)
                .contentShape(Rectangle())
                .overlay(Capsule().strokeBorder(.white.opacity(comfort.strongerContrast ? 0.85 : 0)))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

// MARK: - Pill

/// Says what just happened, briefly, and offers the way back when there is
/// one. Every exit in every app ends in one of these.
public struct KitPill: View {
    @Environment(\.kitComfort) private var comfort
    public enum Kind: Equatable, Sendable {
        case done, failed, neutral

        public var fill: Color {
            switch self {
            case .done: Color(red: 0.02, green: 0.40, blue: 0.21)
            case .failed: Color(red: 0.66, green: 0.11, blue: 0.14)
            case .neutral: Color(white: 0.18).opacity(0.95)
            }
        }

        public var symbol: String? {
            switch self {
            case .done: "checkmark.circle.fill"
            case .failed: "exclamationmark.triangle.fill"
            case .neutral: nil
            }
        }
    }

    private let text: String
    @Environment(\.dynamicTypeSize) private var typeSize
    private let kind: Kind
    private let symbol: String?
    private let actionTitle: String?
    private let action: (() -> Void)?

    /// - Parameters:
    ///   - symbol: overrides the kind's own symbol (e.g. a trash can on
    ///     "Deleted").
    ///   - actionTitle: a trailing button such as "Undo"; shown only with
    ///     an `action`.
    public init(
        text: String,
        kind: Kind = .neutral,
        symbol: String? = nil,
        actionTitle: String? = nil,
        action: (() -> Void)? = nil
    ) {
        self.text = text
        self.kind = kind
        self.symbol = symbol
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        let stack = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 6))
                                                 : AnyLayout(HStackLayout(spacing: 10))
        stack {
            if let name = symbol ?? kind.symbol {
                Image(systemName: name)
                    .font(.body.weight(.semibold))
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(.footnote.weight(.medium))
                .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)
                .truncationMode(.middle)
            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.footnote.weight(.bold))
                    .buttonStyle(.plain)
                    .padding(.horizontal, 12)
                    .frame(minHeight: comfort.largeControls ? 56 : 44)
                    .background(Capsule().fill(.white.opacity(0.22)))
                    .contentShape(Rectangle())
            }
        }
        .foregroundStyle(.white)
        .padding(.leading, 14)
        .padding(.trailing, action == nil ? 14 : 8)
        .padding(.vertical, action == nil ? 10 : 6)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(comfort.strongerContrast ? Color(white: 0.12) : kind.fill)
                .shadow(color: .black.opacity(0.22), radius: 6, y: 2)
        )
        .accessibilityElement(children: .contain)
        #if os(iOS)
        .onChange(of: text, initial: true) { _, message in
            if UIAccessibility.isVoiceOverRunning {
                AccessibilityNotification.Announcement(message).post()
            }
        }
        #endif
    }
}

public extension AnyTransition {
    /// How a pill arrives and leaves: slides in from its edge, or simply
    /// fades when Reduce Motion is on.
    static func kitPill(from edge: Edge, reduceMotion: Bool) -> AnyTransition {
        reduceMotion ? .opacity : .move(edge: edge).combined(with: .opacity)
    }
}

// MARK: - Gear

/// Settings: the same icon, in the same corner, in every app.
public struct KitGear: View {
    @Environment(\.kitComfort) private var comfort
    private let action: () -> Void

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: comfort.largeControls ? 26 : 21, weight: .semibold))
                .foregroundStyle(.white.opacity(comfort.strongerContrast ? 1 : 0.8))
                .frame(width: comfort.largeControls ? 52 : 44, height: comfort.largeControls ? 52 : 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel("Settings")
    }
}

/// Include only after a useful result. Each app has its own defaults domain.
public struct KitShortcutTip: View {
    @Environment(\.kitComfort) private var comfort
    @AppStorage("littlecatches.shortcutTipHidden") private var hidden = false
    private let instructions: String

    public init(_ instructions: String) { self.instructions = instructions }

    public var body: some View {
        if !hidden && !comfort.quiet {
            DisclosureGroup("Start faster next time") {
                Text(instructions)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 6)
                Button("Got it") { hidden = true }
                    .buttonStyle(.borderless)
                    .frame(minHeight: 44)
            }
            .font(.footnote)
            .tint(.primary)
        }
    }
}

/// Keep short screens centered. Allow vertical scrolling when type or the
/// keyboard makes the content taller than the available space.
public struct KitAdaptiveScreen<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        GeometryReader { proxy in
            ScrollView {
                content
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }
}

/// Geometry in a 100 × 100 square. The floating seed is repeated across
/// the set. Use large negative spaces that survive tinted, thumbnail icons.
public struct KitEmblem: View {
    let name: String

    public init(name: String) { self.name = name }

    public var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 100, y: size.height / 100)
            let ink = GraphicsContext.Shading.color(.white)
            func seed(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
                context.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)), with: ink)
            }
            func line(_ points: [(CGFloat, CGFloat)], _ width: CGFloat = 8) {
                var path = Path()
                path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
                context.stroke(
                    path, with: ink, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            func curve(
                _ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat,
                _ c: CGFloat, _ d: CGFloat, _ u: CGFloat, _ v: CGFloat, _ width: CGFloat = 8
            ) {
                var path = Path()
                path.move(to: CGPoint(x: x, y: y))
                path.addCurve(
                    to: CGPoint(x: u, y: v), control1: CGPoint(x: a, y: b),
                    control2: CGPoint(x: c, y: d))
                context.stroke(path, with: ink, style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
            switch name {
            case "catch":  // A voice lands in a cupped hand.
                curve(12, 49, 20, 95, 79, 96, 88, 49, 10)
                line([(34, 36), (34, 47)])
                line([(50, 16), (50, 57)], 10)
                line([(66, 28), (66, 44)])
            case "hold":  // A seed tied in a loop.
                seed(51, 33, 12)
                curve(19, 36, 12, 88, 87, 30, 77, 73, 10)
                curve(82, 31, 90, 76, 23, 44, 26, 80, 10)
            case "ramp":  // A marble coming to a stop.
                curve(16, 29, 33, 28, 29, 74, 67, 74, 10)
                line([(82, 29), (82, 74)], 10)
                seed(55, 37, 12)
            case "runway":  // A lane converging on a rising sun.
                seed(50, 24, 12)
                line([(37, 45), (17, 77)], 10)
                line([(63, 45), (83, 77)], 10)
                line([(50, 52), (50, 57)], 5)
                line([(50, 73), (50, 82)], 7)
            case "actual":  // Two nested measures with different end points.
                curve(17, 54, 15, 11, 77, 6, 83, 48, 9)
                curve(17, 54, 20, 83, 52, 92, 72, 72, 9)
                curve(35, 51, 35, 32, 63, 29, 65, 50, 8)
                seed(49, 60, 8)
            case "sweep":  // Three loose ends swept into one.
                seed(22, 25, 7)
                seed(20, 47, 7)
                seed(40, 36, 7)
                curve(17, 66, 65, 80, 77, 35, 79, 22, 9)
                curve(37, 82, 63, 82, 79, 63, 84, 48, 8)
            case "snap":  // A folded corner with an ink stroke.
                line([(30, 79), (19, 26), (70, 16), (80, 57), (61, 76), (30, 82)])
                line([(58, 75), (54, 56), (76, 51)], 7)
                line([(36, 42), (57, 38)], 7)
            case "faces":  // Two people sharing a smile.
                seed(31, 33, 13)
                seed(69, 33, 13)
                curve(14, 55, 21, 85, 47, 84, 56, 59, 9)
                curve(44, 59, 53, 84, 79, 85, 86, 55, 9)
            default: break
            }
        }
    }
}
