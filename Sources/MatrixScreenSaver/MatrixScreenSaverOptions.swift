import AppKit
import ScreenSaver

struct MatrixScreenSaverOptions: Equatable {
    private enum Keys {
        static let neoMessageSceneEnabled = "NeoMessageSceneEnabled"
        static let neoMessageSpeedFactor = "NeoMessageSpeedFactor"
        static let name = "Name"
        static let neoMessageLines = "NeoMessageLines"
        static let cmdSceneEnabled = "CmdSceneEnabled"
        /// Separate key so the retired custom speed cannot become an output hold.
        static let cmdOutputHoldSeconds = "CmdOutputHoldSeconds"
        static let commands = "Commands"
        /// Preserves random playback for installations without a stored mode.
        static let commandsRunInSequence = "CommandsRunInSequence"
        /// Optional shuffle for whole-list playback; absent preserves the saved order.
        static let commandsShuffleSequence = "CommandsShuffleSequence"
        static let numberSceneEnabled = "NumberSceneEnabled"
        static let twinkleEnabled = "TwinkleEnabled"
        static let diffuseEnabled = "DiffuseEnabled"
        static let characterWidth = "CharacterWidth"
        static let characterHeight = "CharacterHeight"
        static let rainDensity = "RainDensity"
        static let rainFallSpeed = "RainFallSpeed"
        static let rainRunForever = "RainRunForever"
        static let rainDurationSeconds = "RainDurationSeconds"
        static let frameRate = "FrameRate"
        static let errorRate = "ErrorRate"
        static let characters = "Characters"
        /// Defaults key for the selected rain font families.
        static let rainFonts = "RainFonts"
        /// Independent of custom characters and fonts so switching presets preserves both.
        static let rainGlyphSet = "RainGlyphSet"
        static let scanLinesIntensity = "ScanLinesIntensity"
        static let scanLinesVertical = "ScanLinesVertical"
        /// Shared preference for desktop and lock-screen images, independent of legacy settings.
        static let useMatrixImageForLockScreen = "UseMatrixImageForLockScreen"
    }

    static let defaultNeoMessageSceneEnabled = true
    static let defaultNeoMessageSpeedFactor = 1.0
    static let defaultName = ""
    static let defaultNeoMessageLines: [String] = []
    static let defaultCmdSceneEnabled = false
    /// Post-exit reading time for each custom command.
    static let defaultCmdOutputHoldSeconds = 10.0
    static let defaultCommands: [String] = []
    /// Existing installations continue choosing one random command.
    static let defaultCommandsRunInSequence = false
    static let defaultNumberSceneEnabled = true
    static let defaultTwinkleEnabled = true
    static let defaultDiffuseEnabled = true
    /// Character cell width on fresh preferences or after restoring defaults.
    static let defaultCharacterWidth = 11
    /// Character cell height on fresh preferences or after restoring defaults.
    static let defaultCharacterHeight = 21
    static let defaultRainDensity = 1.0
    static let defaultRainRunForever = true
    static let defaultRainDurationSeconds = 300
    static let defaultFrameRate = 25.0
    static let defaultErrorRate = 1.0
    static let defaultCharacters = ""
    static let defaultScanLinesIntensity = 0.25
    static let defaultScanLinesVertical = true

    static let minimumRainDensity = MatrixRendererLimits.minimumRainDensity
    static let minimumFrameRate = MatrixRendererLimits.minimumFrameRate
    static let maximumFrameRate = MatrixRendererLimits.maximumFrameRate
    static let minimumErrorRate = MatrixRendererLimits.minimumErrorRate
    static let minimumNeoMessageSpeedFactor = MatrixRendererLimits.minimumNeoMessageSpeedFactor
    static let minimumCharacterWidth = 1
    static let minimumCharacterHeight = 1
    static let minNeoMessageLineCount = 1
    static let maxNeoMessageLineCount = 10
    static let maxNeoMessageLineLength = 256
    static let minimumRainDurationSeconds = 1
    static let maximumRainDurationSeconds = 9999
    static let maxCommandCount = 20
    static let maxCommandLength = 512

    static let neoMessageSceneDescription = "Show the Neo message intro. On by default."
    static let neoMessageSpeedFactorDescription =
        "Typing speed multiplier for Neo, custom commands and trace program. Default: 1.0."
    /// Output is immediate; this delay only starts after command completion.
    static let cmdOutputHoldSecondsDescription =
        "Seconds to keep output visible after the command finishes. 0 advances immediately. Default: 10."
    static let nameDescription =
        "Name used in the intro message (\"Wake up, {name}...\"). Empty = Neo."
    static let neoMessageLinesDescription =
        "Lines typed during the Neo message intro (0–10, max 256 chars). Leave empty to use the Name-based default message."
    static let cmdSceneDescription =
        "Execute custom commands and show its output as messages. Off by default."
    /// Retained in the editor where users enter commands that execute with host permissions.
    static let commandsSecurityWarning =
        "Commands run with the host's permissions; commands and output are visible even while the screen is locked."
    static let commandsDescription =
        "One shell command per row (up to 20, 512 characters each). Drag rows to change execution order. Overlong commands are ignored. Empty disables the scene."
    static let numberSceneDescription = "Show the trace program intro. On by default."
    static let diffuseDescription = "On by default."
    static let twinkleDescription = "On by default."
    /// Describes the character size slider and its default.
    static let characterSizeDescription =
        "Character cell size in pixels. Default: \(defaultCharacterWidth)×\(defaultCharacterHeight)."

    static let characterSizePairs: [(width: Int, height: Int)] = [
        (8, 15), (9, 17), (10, 19), (11, 21), (12, 23), (13, 24), (14, 26), (15, 28), (16, 30),
        (17, 32), (18, 34), (19, 36), (20, 38), (21, 40), (22, 42), (23, 44), (24, 46),
    ]
    /// The existing slider preset matching the default dimensions.
    static let defaultCharacterSizeIndex = characterSizePairs.firstIndex {
        $0.width == defaultCharacterWidth && $0.height == defaultCharacterHeight
    }!
    static let rainDensityDescription = "Rain density multiplier. Default: 1.0."
    static let rainDurationSecondsDescription =
        "How long rain keeps starting new falling lines (1–9999 seconds) before it winds down. Default: 300 (5 minutes)."
    static let frameRateDescription = "Target frame rate in fps, 1–1000. Default: 25."
    static let errorRateDescription = "Character change rate factor. Default: 1.0."
    /// Explains how to restore the current preset without changing settings.
    static let charactersDescription = "Leave empty to use the selected glyph set."
    /// Help text shown under the Font picker.
    static let rainFontsDescription = "Choose a font for the Custom glyph set."
    /// An empty font selection uses the system monospaced font for Custom.
    static let defaultRainFonts: [String] = []
    /// Rain preset for new preferences and Restore Defaults.
    static let defaultRainGlyphSet = RainGlyphSet.resurrections
    static let scanLinesDescription = "CRT scan line intensity (0–100%). Default: 25%."

    var neoMessageSceneEnabled = defaultNeoMessageSceneEnabled
    var neoMessageSpeedFactor = defaultNeoMessageSpeedFactor
    var name = defaultName
    var neoMessageLines = defaultNeoMessageLines
    var cmdSceneEnabled = defaultCmdSceneEnabled
    /// Seconds to keep completed output visible before the next command or scene.
    var cmdOutputHoldSeconds = defaultCmdOutputHoldSeconds
    var commands = defaultCommands
    /// Whether each scene entry runs the whole command list in order.
    var commandsRunInSequence = defaultCommandsRunInSequence
    /// Shuffles whole-list playback once per scene cycle using the shared display seed.
    var commandsShuffleSequence = false
    var numberSceneEnabled = defaultNumberSceneEnabled
    var twinkleEnabled = defaultTwinkleEnabled
    var diffuseEnabled = defaultDiffuseEnabled
    var characterWidth = defaultCharacterWidth
    var characterHeight = defaultCharacterHeight
    var rainDensity = defaultRainDensity
    /// Multiplier for falling stream movement, independent of rain density.
    var rainFallSpeed = MatrixRendererLimits.defaultRainFallSpeed
    var rainRunForever = defaultRainRunForever
    var rainDurationSeconds = defaultRainDurationSeconds
    var frameRate = defaultFrameRate
    var errorRate = defaultErrorRate
    var characters = defaultCharacters
    /// Zero or one selected font; the array format preserves existing saved preferences.
    var rainFonts = defaultRainFonts
    /// Bundled film glyphs or the existing configurable rain repertoire.
    var rainGlyphSet = defaultRainGlyphSet
    var scanLinesIntensity = defaultScanLinesIntensity
    var scanLinesVertical = defaultScanLinesVertical
    /// Updates images of the current Matrix scene by default unless the user turns it off.
    var useMatrixImageForLockScreen = true

    /// Identifies changes that rebuild the grid or alter the coordinated scene sequence.
    ///
    /// - Parameter previous: Configuration currently applied to the session.
    /// - Returns: Whether all displays must restart together rather than update in place.
    func requiresSceneRestart(comparedTo previous: MatrixScreenSaverOptions) -> Bool {
        characterWidth != previous.characterWidth || characterHeight != previous.characterHeight
            || neoMessageSceneEnabled != previous.neoMessageSceneEnabled
            || neoMessageSpeedFactor != previous.neoMessageSpeedFactor
            || neoMessageLines != previous.neoMessageLines
            || (neoMessageLines.isEmpty && name != previous.name)
            || cmdSceneEnabled != previous.cmdSceneEnabled || commands != previous.commands
            || cmdOutputHoldSeconds != previous.cmdOutputHoldSeconds
            || commandsRunInSequence != previous.commandsRunInSequence
            || commandsShuffleSequence != previous.commandsShuffleSequence
            || numberSceneEnabled != previous.numberSceneEnabled
            || rainRunForever != previous.rainRunForever
            || rainDurationSeconds != previous.rainDurationSeconds
    }

    /// Converts persisted options into the renderer configuration type.
    func rendererConfiguration(isPreview: Bool = false) -> NativeMatrixRenderer.Configuration {
        NativeMatrixRenderer.Configuration(
            neoMessageSceneEnabled: neoMessageSceneEnabled,
            neoMessageSpeedFactor: neoMessageSpeedFactor,
            cmdSceneEnabled: cmdSceneEnabled,
            cmdOutputHoldSeconds: cmdOutputHoldSeconds,
            commands: commands,
            commandsRunInSequence: commandsRunInSequence,
            commandsShuffleSequence: commandsShuffleSequence,
            numberSceneEnabled: numberSceneEnabled,
            twinkleEnabled: twinkleEnabled,
            diffuseEnabled: diffuseEnabled,
            rainDensity: rainDensity,
            rainFallSpeed: rainFallSpeed,
            rainRunForever: rainRunForever,
            rainDurationSeconds: rainDurationSeconds,
            frameRate: frameRate,
            errorRate: errorRate,
            characters: characters,
            rainFonts: Array(rainFonts.prefix(1)),
            rainGlyphSet: rainGlyphSet,
            neoMessageName: name,
            neoMessageLines: neoMessageLines,
            skipSyncDelay: isPreview
        )
    }

    /// Clamps persisted values to the supported ranges.
    func sanitized() -> MatrixScreenSaverOptions {
        let sanitizedLines: [String] = {
            let result =
                neoMessageLines
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .map { String($0.prefix(Self.maxNeoMessageLineLength)) }
                .filter { !$0.isEmpty }
            return Array(result.prefix(Self.maxNeoMessageLineCount))
        }()
        let sanitizedCommands: [String] =
            commands
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            // Clipping shell text can change which files or actions a command targets.
            .filter { !$0.isEmpty && $0.count <= Self.maxCommandLength && !$0.utf8.contains(0) }
            .prefix(Self.maxCommandCount)
            .map { $0 }
        return MatrixScreenSaverOptions(
            neoMessageSceneEnabled: neoMessageSceneEnabled,
            neoMessageSpeedFactor: max(neoMessageSpeedFactor, Self.minimumNeoMessageSpeedFactor),
            name: name.trimmingCharacters(in: .whitespacesAndNewlines),
            neoMessageLines: sanitizedLines,
            cmdSceneEnabled: cmdSceneEnabled,
            cmdOutputHoldSeconds: cmdOutputHoldSeconds.isFinite && cmdOutputHoldSeconds >= 0
                ? cmdOutputHoldSeconds : Self.defaultCmdOutputHoldSeconds,
            commands: sanitizedCommands,
            commandsRunInSequence: commandsRunInSequence,
            commandsShuffleSequence: commandsShuffleSequence,
            numberSceneEnabled: numberSceneEnabled,
            twinkleEnabled: twinkleEnabled,
            diffuseEnabled: diffuseEnabled,
            characterWidth: max(characterWidth, Self.minimumCharacterWidth),
            characterHeight: max(characterHeight, Self.minimumCharacterHeight),
            rainDensity: max(rainDensity, Self.minimumRainDensity),
            rainFallSpeed: MatrixRendererLimits.sanitizedRainFallSpeed(rainFallSpeed),
            rainRunForever: rainRunForever,
            rainDurationSeconds: min(
                max(rainDurationSeconds, Self.minimumRainDurationSeconds),
                Self.maximumRainDurationSeconds),
            frameRate: min(max(frameRate, Self.minimumFrameRate), Self.maximumFrameRate),
            errorRate: max(errorRate, Self.minimumErrorRate),
            characters: {
                var seen = Set<UnicodeScalar>()
                return
                    characters
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .unicodeScalars
                    .filter { s in
                        !s.properties.isDiacritic
                            && !CharacterSet.whitespacesAndNewlines.contains(s)
                            && !CharacterSet.controlCharacters.contains(s)
                            && seen.insert(s).inserted
                    }
                    .map { String($0) }
                    .joined()
            }(),
            rainFonts: Array(
                rainFonts
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                    .prefix(1)),
            rainGlyphSet: rainGlyphSet,
            scanLinesIntensity: max(0, min(1, scanLinesIntensity)),
            scanLinesVertical: scanLinesVertical,
            useMatrixImageForLockScreen: useMatrixImageForLockScreen
        )
    }

    /// Registers the default option values with the screen saver defaults store.
    static func registerDefaults(in defaults: ScreenSaverDefaults) {
        defaults.register(defaults: [
            Keys.neoMessageSceneEnabled: defaultNeoMessageSceneEnabled,
            Keys.neoMessageSpeedFactor: defaultNeoMessageSpeedFactor,
            Keys.name: defaultName,
            Keys.neoMessageLines: defaultNeoMessageLines,
            Keys.cmdSceneEnabled: defaultCmdSceneEnabled,
            Keys.cmdOutputHoldSeconds: defaultCmdOutputHoldSeconds,
            Keys.commands: defaultCommands,
            Keys.commandsRunInSequence: defaultCommandsRunInSequence,
            Keys.commandsShuffleSequence: false,
            Keys.numberSceneEnabled: defaultNumberSceneEnabled,
            Keys.twinkleEnabled: defaultTwinkleEnabled,
            Keys.diffuseEnabled: defaultDiffuseEnabled,
            Keys.characterWidth: defaultCharacterWidth,
            Keys.characterHeight: defaultCharacterHeight,
            Keys.rainDensity: defaultRainDensity,
            Keys.rainFallSpeed: MatrixRendererLimits.defaultRainFallSpeed,
            Keys.rainRunForever: defaultRainRunForever,
            Keys.rainDurationSeconds: defaultRainDurationSeconds,
            Keys.frameRate: defaultFrameRate,
            Keys.errorRate: defaultErrorRate,
            Keys.characters: defaultCharacters,
            Keys.rainFonts: defaultRainFonts,
            Keys.rainGlyphSet: defaultRainGlyphSet.rawValue,
            Keys.scanLinesIntensity: defaultScanLinesIntensity,
            Keys.scanLinesVertical: defaultScanLinesVertical,
            Keys.useMatrixImageForLockScreen: true,
        ])
    }

    /// Loads the persisted options from the screen saver defaults store.
    static func load(from defaults: ScreenSaverDefaults) -> MatrixScreenSaverOptions {
        MatrixScreenSaverOptions(
            neoMessageSceneEnabled: defaults.bool(forKey: Keys.neoMessageSceneEnabled),
            neoMessageSpeedFactor: defaults.double(forKey: Keys.neoMessageSpeedFactor),
            name: defaults.string(forKey: Keys.name) ?? defaultName,
            neoMessageLines: (defaults.array(forKey: Keys.neoMessageLines) as? [String])
                ?? defaultNeoMessageLines,
            cmdSceneEnabled: defaults.bool(forKey: Keys.cmdSceneEnabled),
            cmdOutputHoldSeconds: defaults.double(forKey: Keys.cmdOutputHoldSeconds),
            commands: (defaults.array(forKey: Keys.commands) as? [String]) ?? defaultCommands,
            commandsRunInSequence: defaults.bool(forKey: Keys.commandsRunInSequence),
            commandsShuffleSequence: defaults.bool(forKey: Keys.commandsShuffleSequence),
            numberSceneEnabled: defaults.bool(forKey: Keys.numberSceneEnabled),
            twinkleEnabled: defaults.bool(forKey: Keys.twinkleEnabled),
            diffuseEnabled: defaults.bool(forKey: Keys.diffuseEnabled),
            characterWidth: defaults.object(forKey: Keys.characterWidth) == nil
                ? defaultCharacterWidth : defaults.integer(forKey: Keys.characterWidth),
            characterHeight: defaults.object(forKey: Keys.characterHeight) == nil
                ? defaultCharacterHeight : defaults.integer(forKey: Keys.characterHeight),
            rainDensity: defaults.double(forKey: Keys.rainDensity),
            rainFallSpeed: defaults.object(forKey: Keys.rainFallSpeed) as? Double
                ?? MatrixRendererLimits.defaultRainFallSpeed,
            rainRunForever: defaults.bool(forKey: Keys.rainRunForever),
            rainDurationSeconds: defaults.integer(forKey: Keys.rainDurationSeconds),
            frameRate: defaults.double(forKey: Keys.frameRate),
            errorRate: defaults.double(forKey: Keys.errorRate),
            characters: defaults.string(forKey: Keys.characters) ?? defaultCharacters,
            rainFonts: (defaults.array(forKey: Keys.rainFonts) as? [String]) ?? defaultRainFonts,
            rainGlyphSet: RainGlyphSet(rawValue: defaults.string(forKey: Keys.rainGlyphSet) ?? "")
                ?? defaultRainGlyphSet,
            scanLinesIntensity: defaults.double(forKey: Keys.scanLinesIntensity),
            scanLinesVertical: defaults.bool(forKey: Keys.scanLinesVertical),
            useMatrixImageForLockScreen: defaults.object(forKey: Keys.useMatrixImageForLockScreen)
                as? Bool ?? true
        ).sanitized()
    }

    /// Saves the current options back to the screen saver defaults store.
    func save(to defaults: ScreenSaverDefaults) {
        let options = sanitized()
        defaults.set(options.neoMessageSceneEnabled, forKey: Keys.neoMessageSceneEnabled)
        defaults.set(options.neoMessageSpeedFactor, forKey: Keys.neoMessageSpeedFactor)
        defaults.set(options.name, forKey: Keys.name)
        defaults.set(options.neoMessageLines, forKey: Keys.neoMessageLines)
        defaults.set(options.cmdSceneEnabled, forKey: Keys.cmdSceneEnabled)
        defaults.set(options.cmdOutputHoldSeconds, forKey: Keys.cmdOutputHoldSeconds)
        defaults.set(options.commands, forKey: Keys.commands)
        defaults.set(options.commandsRunInSequence, forKey: Keys.commandsRunInSequence)
        defaults.set(options.commandsShuffleSequence, forKey: Keys.commandsShuffleSequence)
        defaults.set(options.numberSceneEnabled, forKey: Keys.numberSceneEnabled)
        defaults.set(options.twinkleEnabled, forKey: Keys.twinkleEnabled)
        defaults.set(options.diffuseEnabled, forKey: Keys.diffuseEnabled)
        defaults.set(options.characterWidth, forKey: Keys.characterWidth)
        defaults.set(options.characterHeight, forKey: Keys.characterHeight)
        defaults.set(options.rainDensity, forKey: Keys.rainDensity)
        defaults.set(options.rainFallSpeed, forKey: Keys.rainFallSpeed)
        defaults.set(options.rainRunForever, forKey: Keys.rainRunForever)
        defaults.set(options.rainDurationSeconds, forKey: Keys.rainDurationSeconds)
        defaults.set(options.frameRate, forKey: Keys.frameRate)
        defaults.set(options.errorRate, forKey: Keys.errorRate)
        defaults.set(options.characters, forKey: Keys.characters)
        defaults.set(options.rainFonts, forKey: Keys.rainFonts)
        defaults.set(options.rainGlyphSet.rawValue, forKey: Keys.rainGlyphSet)
        defaults.set(options.scanLinesIntensity, forKey: Keys.scanLinesIntensity)
        defaults.set(options.scanLinesVertical, forKey: Keys.scanLinesVertical)
        defaults.set(options.useMatrixImageForLockScreen, forKey: Keys.useMatrixImageForLockScreen)
        defaults.synchronize()
    }
}

/// Presents live settings in the native screen saver sheet or wallpaper window.
final class MatrixScreenSaverOptionsSheetController: NSObject,
    NSTextFieldDelegate, NSWindowDelegate, NSTabViewDelegate,
    NSTableViewDataSource, NSTableViewDelegate
{
    /// Lets Escape dismiss the options just like the window’s close button.
    private final class OptionsWindow: NSWindow {
        /// Uses the usual close path when no text field intercepts Escape.
        override func cancelOperation(_ sender: Any?) {
            (delegate as? MatrixScreenSaverOptionsSheetController)?.dismissOptions(sender)
        }
    }

    /// Delivers each distinct, validated settings change to the host.
    private let onApply: (MatrixScreenSaverOptions) -> Void
    /// The accepted values, independent of rounded displays and unfinished text edits.
    private var appliedOptions = MatrixScreenSaverOptions()
    /// Tracks the main-dialog field whose draft can outlive a debounce tick.
    private var editedField: NSTextField?
    /// Coalesces rapid typing before updating the renderer.
    private var textEditTimer: Timer?
    /// Coalesces rapid movement across both sliders before updating the hosts.
    private var sliderEditTimer: Timer?
    /// The latest scan line edit, if it differs from the accepted intensity.
    private var pendingScanLinesIntensity: Double?
    /// The latest size edit, leaving custom saved dimensions alone until the slider is used.
    private var pendingCharacterSize: (width: Int, height: Int)?
    /// Retains each numeric field’s original help while displaying a validation error.
    private var numericHelp: [NSTextField: (label: NSTextField, description: String)] = [:]

    /// Associates discrete controls with the setting they own.
    private lazy var checkboxOptions: [NSButton: WritableKeyPath<MatrixScreenSaverOptions, Bool>] =
        [
            neoMessageSceneCheckbox: \.neoMessageSceneEnabled,
            cmdSceneCheckbox: \.cmdSceneEnabled,
            numberSceneCheckbox: \.numberSceneEnabled,
            twinkleCheckbox: \.twinkleEnabled,
            diffuseCheckbox: \.diffuseEnabled,
            rainRunForeverCheckbox: \.rainRunForever,
            lockScreenImageCheckbox: \.useMatrixImageForLockScreen,
        ]

    /// Decimal inputs share a parser but retain their own bounds and recovery messages.
    private lazy var decimalOptions:
        [NSTextField: (
            key: WritableKeyPath<MatrixScreenSaverOptions, Double>, range: ClosedRange<Double>,
            help: String
        )] = [
            neoMessageSpeedFactorField: (
                \.neoMessageSpeedFactor, .leastNonzeroMagnitude ... .infinity,
                "Enter a positive typing speed."
            ),
            cmdOutputHoldSecondsField: (
                \.cmdOutputHoldSeconds, 0 ... .infinity,
                "Enter a non-negative number of seconds."
            ),
            rainDensityField: (
                \.rainDensity, .leastNonzeroMagnitude ... .infinity,
                "Enter a positive rain density."
            ),
            rainFallSpeedField: (
                \.rainFallSpeed,
                MatrixRendererLimits
                    .minimumRainFallSpeed...MatrixRendererLimits.maximumRainFallSpeed,
                "Enter a fall speed from 0.1 to 4."
            ),
            frameRateField: (
                \.frameRate, .leastNonzeroMagnitude...MatrixScreenSaverOptions.maximumFrameRate,
                "Enter a frame rate greater than 0 and at most 1000."
            ),
            errorRateField: (\.errorRate, 0 ... .infinity, "Enter a non-negative change rate."),
        ]

    var onClose: (() -> Void)?

    /// Handles the notice's install or select button on the main thread without applying edits.
    /// Set before updating the notice; the saver and preview omit it to keep the notice hidden.
    var onScreenSaverAction: (() -> Void)?
    /// Host-controlled notice above all tabs, removed when the saver is installed and selected.
    private let installationBanner = NSStackView()
    /// Explains whether the companion needs installation or selection without blocking settings edits.
    private let installationMessage = NSTextField(wrappingLabelWithString: "")
    /// Installation or selection action that never replaces the settings window's default OK button.
    private let installScreenSaverButton = NSButton(
        title: "Install Screen Saver", target: nil, action: nil)

    private let window: NSWindow
    private let rootStack = NSStackView()
    /// Keeps native tab selectors outside each page's scroll viewport.
    private let tabs = NSTabView(frame: NSRect(x: 0, y: 0, width: normalTabWidth, height: 64))
    /// Preferred width including native tab chrome, before accounting for narrow displays.
    private static let normalTabWidth: CGFloat = 640
    /// Inset from the native page viewport to the arranged controls.
    private static let pagePadding: CGFloat = 16
    /// Sizes the entire native tab frame, whose AppKit alignment rectangle is smaller.
    private lazy var tabContainer = NSView(frame: tabs.frame)
    private lazy var tabWidth = tabContainer.widthAnchor.constraint(
        equalToConstant: Self.normalTabWidth)
    private lazy var tabHeight = tabContainer.heightAnchor.constraint(
        equalToConstant: tabs.frame.height)
    private lazy var bannerWidth = installationBanner.widthAnchor.constraint(
        equalToConstant: Self.normalTabWidth)
    /// Prevents synchronous window notifications from starting another fit mid-resize.
    private var isFittingWindow = false
    private let neoMessageSceneCheckbox = NSButton(
        checkboxWithTitle: "Show Neo message", target: nil, action: nil)
    private let neoMessageSpeedFactorField = NSTextField(string: "")
    private let cmdOutputHoldSecondsField = NSTextField(string: "")
    private let nameField = NSTextField(string: "")
    private let linesTableView = NSTableView()
    private let linesScrollView = NSScrollView()
    private var editorLines: [String] = []
    private var linesScrollHeightConstraint: NSLayoutConstraint?
    private var linesEditorAddButton = NSButton(title: "+", target: nil, action: nil)
    private static let lineRowHeight: CGFloat = 24
    private static let dragPboardType = NSPasteboard.PasteboardType("matrixss.lineRow")
    private static let handleColumnID = NSUserInterfaceItemIdentifier("handle")
    private static let textColumnID = NSUserInterfaceItemIdentifier("lineText")
    private static let removeColumnID = NSUserInterfaceItemIdentifier("remove")
    private var linesEditorWindow: NSWindow?
    /// The shared list edits only one scene's values at a time.
    private var editingCommands = false
    /// Describes the active list's limits without sharing its persisted values.
    private var editorDescriptionLabel: NSTextField?
    /// Shell warning shown only while editing executable commands.
    private var editorSecurityWarning: NSTextField?
    /// Neo-only reset action hidden when editing commands.
    private let resetLinesButton = NSButton(title: "Reset lines", target: nil, action: nil)
    /// Commands may be empty; Neo retains at least one editable row.
    private var minimumEditorRows: Int {
        editingCommands ? 0 : MatrixScreenSaverOptions.minNeoMessageLineCount
    }
    /// Applies each scene's existing storage limit to the shared list.
    private var maximumEditorRows: Int {
        editingCommands
            ? MatrixScreenSaverOptions.maxCommandCount
            : MatrixScreenSaverOptions.maxNeoMessageLineCount
    }
    private let cmdSceneCheckbox = NSButton(
        checkboxWithTitle: "Run custom commands", target: nil, action: nil)
    /// Scene-owned editor buttons remain available only while their scene is enabled.
    private let commandsEditButton = NSButton(title: "Edit…", target: nil, action: nil)
    private let linesEditButton = NSButton(title: "Edit…", target: nil, action: nil)
    /// Radio controls share an action and parent so AppKit treats them as one group.
    private let commandsSequenceRadio = NSButton(
        radioButtonWithTitle: "In sequence", target: nil, action: nil)
    /// Selects a single command on every scene entry.
    private let commandsRandomRadio = NSButton(
        radioButtonWithTitle: "One random command", target: nil, action: nil)
    /// Runs the complete list in a newly shuffled order for each cycle.
    private let commandsShuffleRadio = NSButton(
        radioButtonWithTitle: "All commands in random order", target: nil, action: nil)
    private let numberSceneCheckbox = NSButton(
        checkboxWithTitle: "Show trace program", target: nil, action: nil)
    private let twinkleCheckbox = NSButton(
        checkboxWithTitle: "Twinkling effect", target: nil, action: nil)
    private let diffuseCheckbox = NSButton(
        checkboxWithTitle: "Glow effect", target: nil, action: nil)
    private let scanLinesSlider: NSSlider = {
        let s = NSSlider(
            value: MatrixScreenSaverOptions.defaultScanLinesIntensity * 100,
            minValue: 0, maxValue: 100,
            target: nil, action: nil)
        s.numberOfTickMarks = 0
        s.allowsTickMarkValuesOnly = false
        return s
    }()
    private let scanLinesValueLabel = NSTextField(labelWithString: "25%")
    private let scanLinesDirectionPopup: NSPopUpButton = {
        let popup = NSPopUpButton(frame: .zero, pullsDown: false)
        popup.addItems(withTitles: ["Vertical", "Horizontal"])
        popup.setContentHuggingPriority(.required, for: .horizontal)
        return popup
    }()
    private let characterSizeSlider: NSSlider = {
        let pairs = MatrixScreenSaverOptions.characterSizePairs
        let s = NSSlider(
            value: Double(MatrixScreenSaverOptions.defaultCharacterSizeIndex),
            minValue: 0, maxValue: Double(pairs.count - 1),
            target: nil, action: nil)
        s.numberOfTickMarks = pairs.count
        s.allowsTickMarkValuesOnly = true
        return s
    }()
    private let characterSizeValueLabel: NSTextField = {
        let pair = MatrixScreenSaverOptions.characterSizePairs[
            MatrixScreenSaverOptions.defaultCharacterSizeIndex]
        return NSTextField(labelWithString: "\(pair.width)×\(pair.height)")
    }()
    private let rainDensityField = NSTextField(string: "")
    private let rainFallSpeedField = NSTextField(string: "")
    private let rainRunForeverCheckbox = NSButton(
        checkboxWithTitle: "Run forever", target: nil, action: nil)
    private let rainDurationField = NSTextField(string: "")
    /// Shares the wallpaper menu's image preference without changing the screen saver's rendering.
    private let lockScreenImageCheckbox = NSButton(
        checkboxWithTitle: "Use Matrix Image on Lock Screen", target: nil, action: nil)
    private let frameRateField = NSTextField(string: "")
    private let errorRateField = NSTextField(string: "")
    private let charactersField = NSTextField(string: "")
    /// Clears the saved character override while the Custom preset is selected.
    private let glyphResetButton = NSButton(title: "Reset", target: nil, action: nil)
    /// Pull-down listing installed fonts with one selected entry.
    private let rainFontsButton = NSPopUpButton(frame: .zero, pullsDown: true)
    private let rainFontsResetButton = NSButton(title: "Reset", target: nil, action: nil)
    /// Radio buttons share a parent and action for native keyboard navigation.
    private let rainGlyphRadios = RainGlyphSet.allCases.map {
        NSButton(radioButtonWithTitle: $0.title, target: nil, action: nil)
    }
    /// Wrapping native text uses the same font fallback as the renderer.
    private let rainGlyphPreview = NSTextField(wrappingLabelWithString: "")
    private var didClose = false

    /// Creates native options UI with a host-owned apply action.
    ///
    /// - Parameters:
    ///   - onApply: Receives a snapshot when a valid setting changes.
    init(onApply: @escaping (MatrixScreenSaverOptions) -> Void) {
        self.onApply = onApply
        window = OptionsWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1, height: 1),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        super.init()
        buildWindow()
    }

    /// Updates all controls from the supplied options snapshot.
    func prepare(using options: MatrixScreenSaverOptions) {
        discardTextEdit()
        discardSliderEdits()
        appliedOptions = options.sanitized()
        let options = appliedOptions
        for field in numericHelp.keys { showNumericHelp(for: field) }
        neoMessageSceneCheckbox.state = options.neoMessageSceneEnabled ? .on : .off
        neoMessageSpeedFactorField.stringValue = Self.format(options.neoMessageSpeedFactor)
        cmdOutputHoldSecondsField.stringValue = Self.format(options.cmdOutputHoldSeconds)
        nameField.stringValue = options.name
        cmdSceneCheckbox.state = options.cmdSceneEnabled ? .on : .off
        commandsSequenceRadio.state =
            options.commandsRunInSequence && !options.commandsShuffleSequence ? .on : .off
        commandsRandomRadio.state = options.commandsRunInSequence ? .off : .on
        commandsShuffleRadio.state =
            options.commandsRunInSequence && options.commandsShuffleSequence ? .on : .off
        numberSceneCheckbox.state = options.numberSceneEnabled ? .on : .off
        twinkleCheckbox.state = options.twinkleEnabled ? .on : .off
        diffuseCheckbox.state = options.diffuseEnabled ? .on : .off
        scanLinesSlider.doubleValue = options.scanLinesIntensity * 100
        scanLinesValueLabel.stringValue = "\(Int((options.scanLinesIntensity * 100).rounded()))%"
        scanLinesDirectionPopup.selectItem(at: options.scanLinesVertical ? 0 : 1)
        let sizeIndex =
            MatrixScreenSaverOptions.characterSizePairs.firstIndex(where: {
                $0.width == options.characterWidth && $0.height == options.characterHeight
            }) ?? MatrixScreenSaverOptions.defaultCharacterSizeIndex
        characterSizeSlider.doubleValue = Double(sizeIndex)
        let pair = MatrixScreenSaverOptions.characterSizePairs[sizeIndex]
        characterSizeValueLabel.stringValue = "\(pair.width)×\(pair.height)"
        rainDensityField.stringValue = Self.format(options.rainDensity)
        rainFallSpeedField.stringValue = Self.format(options.rainFallSpeed)
        rainRunForeverCheckbox.state = options.rainRunForever ? .on : .off
        rainDurationField.stringValue = Self.format(options.rainDurationSeconds)
        rainDurationField.isEnabled = !options.rainRunForever
        frameRateField.stringValue = Self.format(options.frameRate)
        updateLockScreenImage(enabled: options.useMatrixImageForLockScreen)
        errorRateField.stringValue = Self.format(options.errorRate)
        charactersField.stringValue = options.characters
        updateRainGlyphControls()
        updateSceneControls()
        sizeWindowToFitContent()
    }

    /// Reflects an already persisted menu change without disturbing edits in progress.
    /// - Parameter enabled: The shared lock-screen image preference.
    func updateLockScreenImage(enabled: Bool) {
        appliedOptions.useMatrixImageForLockScreen = enabled
        lockScreenImageCheckbox.state = enabled ? .on : .off
    }

    /// Returns the native sheet window presented by ScreenSaver.framework.
    func configureSheet() -> NSWindow {
        return window
    }

    /// Updates the optional installation or selection notice without reloading or saving edited options.
    ///
    /// - Parameters:
    ///   - message: Host-provided explanation; `nil` hides the notice when Matrix is ready.
    ///   - actionTitle: The menu's current install, select, settings, or progress label.
    ///   - isEnabled: Whether an explicit click can start an operation; false while busy.
    func updateScreenSaverNotice(message: String?, actionTitle: String, isEnabled: Bool) {
        let hidden = onScreenSaverAction == nil || message == nil
        let text = message ?? ""
        let changedText =
            installationMessage.stringValue != text
            || installScreenSaverButton.title != actionTitle
        let refit = installationBanner.isHidden != hidden || (!hidden && changedText)
        installationBanner.isHidden = hidden
        installationMessage.stringValue = text
        installScreenSaverButton.title = actionTitle
        installScreenSaverButton.isEnabled = isEnabled
        if refit { sizeWindowToFitContent() }
    }

    /// Forwards an explicit install or select click to the wallpaper host without applying settings.
    @objc private func performScreenSaverAction(_ sender: Any?) {
        onScreenSaverAction?()
    }

    /// Applies an individual control change without rereading other controls.
    /// - Parameter edit: The mutation to apply to the last accepted snapshot.
    private func applyOptions(_ edit: (inout MatrixScreenSaverOptions) -> Void) {
        var options = appliedOptions
        edit(&options)
        options = options.sanitized()
        guard options != appliedOptions else { return }
        appliedOptions = options
        onApply(options)
    }

    /// Restarts the debounce only while there are slider edits to deliver.
    private func scheduleSliderApply() {
        sliderEditTimer?.invalidate()
        sliderEditTimer = nil
        guard pendingScanLinesIntensity != nil || pendingCharacterSize != nil else { return }
        let timer = Timer(timeInterval: 0.2, repeats: false) { [weak self] _ in
            self?.flushSliderEdits()
        }
        sliderEditTimer = timer
        // A pause should preview the latest value even while AppKit is tracking a drag.
        RunLoop.main.add(timer, forMode: .common)
    }

    /// Merges slider edits into the latest accepted snapshot before notifying the host once.
    private func flushSliderEdits() {
        let scanLinesIntensity = pendingScanLinesIntensity
        let characterSize = pendingCharacterSize
        discardSliderEdits()
        guard scanLinesIntensity != nil || characterSize != nil else { return }
        applyOptions {
            if let scanLinesIntensity { $0.scanLinesIntensity = scanLinesIntensity }
            if let characterSize {
                $0.characterWidth = characterSize.width
                $0.characterHeight = characterSize.height
            }
        }
    }

    /// Cancels slider delivery and clears both pending values.
    private func discardSliderEdits() {
        sliderEditTimer?.invalidate()
        sliderEditTimer = nil
        pendingScanLinesIntensity = nil
        pendingCharacterSize = nil
    }

    /// Dismisses the options after the active field has finished editing.
    @objc private func dismissOptions(_ sender: Any?) {
        finishTextEditing()
        if let sheetParent = window.sheetParent {
            sheetParent.endSheet(window, returnCode: .OK)
        }
        window.orderOut(nil)
        finishClosing()
    }

    /// Opens the repository URL in the default browser.
    @objc private func openRepository(_ sender: Any?) {
        if let url = URL(string: "https://github.com/patrickschaper/matrixScreenSaver") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Opens the project's donation page in the default browser.
    @objc private func openDonationPage(_ sender: Any?) {
        if let url = URL(string: "https://www.buymeacoffee.com/yesman82") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Restores and applies the complete default snapshot in one update.
    @objc private func resetToDefaults(_ sender: Any?) {
        discardTextEdit()
        discardSliderEdits()
        applyOptions { $0 = MatrixScreenSaverOptions() }
        prepare(using: appliedOptions)
    }

    /// Constructs the native AppKit options sheet content and layout.
    private func buildWindow() {
        window.title = "Matrix Options"
        window.isReleasedWhenClosed = false
        window.delegate = self

        characterSizeSlider.target = self
        characterSizeSlider.action = #selector(characterSizeSliderChanged(_:))
        characterSizeSlider.isContinuous = true
        for field in Array(decimalOptions.keys) + [rainDurationField, nameField, charactersField] {
            field.delegate = self
        }
        for checkbox in checkboxOptions.keys {
            checkbox.target = self
            checkbox.action = #selector(checkboxChanged(_:))
        }

        rootStack.orientation = .vertical
        rootStack.alignment = .leading
        rootStack.spacing = 16
        rootStack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        rootStack.translatesAutoresizingMaskIntoConstraints = false

        installationMessage.textColor = .secondaryLabelColor
        installationMessage.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        installationBanner.orientation = .horizontal
        installationBanner.alignment = .centerY
        installationBanner.spacing = 12
        installationBanner.isHidden = true
        installScreenSaverButton.bezelStyle = .rounded
        installScreenSaverButton.target = self
        installScreenSaverButton.action = #selector(performScreenSaverAction(_:))
        installScreenSaverButton.setContentHuggingPriority(.required, for: .horizontal)
        installScreenSaverButton.setContentCompressionResistancePriority(
            .required, for: .horizontal)
        installationBanner.addArrangedSubview(installationMessage)
        installationBanner.addArrangedSubview(installScreenSaverButton)
        rootStack.addArrangedSubview(installationBanner)
        bannerWidth.isActive = true

        let aboutButton = NSButton(
            title: "About the project", target: self, action: #selector(openRepository(_:)))
        aboutButton.bezelStyle = .inline
        aboutButton.isBordered = false
        aboutButton.contentTintColor = .linkColor
        aboutButton.font = .systemFont(ofSize: 13)

        tabs.addTabViewItem(
            makeOptionsTab(
                title: "General",
                views: [
                    makeDescriptionLabel(
                        "Changes apply automatically to the screen saver and animated wallpaper."),
                    makeOptionsGroup(
                        title: "Rendering",
                        views: [
                            makeCharacterSizeSection(),
                            makeNumericSection(
                                title: "Frame rate", field: frameRateField,
                                description: "Frames per second. Higher values use more energy."),
                        ]),
                    makeOptionsGroup(
                        title: "Shared effects",
                        views: [
                            makeScanLinesSection(),
                            makeCheckboxSection(
                                checkbox: twinkleCheckbox,
                                description:
                                    "Vary character brightness in the rain and trace program."),
                        ]),
                    makeOptionsGroup(
                        title: "Animated wallpaper",
                        views: [
                            makeCheckboxSection(
                                checkbox: lockScreenImageCheckbox,
                                description:
                                    "Uses the current Matrix frame for your desktop and lock screen."
                            )
                        ]),
                ]))
        tabs.addTabViewItem(
            makeOptionsTab(
                title: "Intro scenes",
                views: [
                    makeNumericSection(
                        title: "Typing speed", field: neoMessageSpeedFactorField,
                        description: "Speed multiplier for all intro scenes. 1 is normal speed."),
                    makeOptionsGroup(
                        title: "1. Neo message",
                        views: [
                            neoMessageSceneCheckbox,
                            makeTextSection(
                                title: "Name", field: nameField,
                                description: "Used in “Wake up, {name}…”. Leave empty for Neo."),
                            makeNeoMessageLinesButtonRow(),
                        ]),
                    makeOptionsGroup(
                        title: "2. Custom commands", views: [makeCustomShellCommandsSection()]),
                    makeOptionsGroup(title: "3. Trace program", views: [numberSceneCheckbox]),
                ]))
        glyphResetButton.target = self
        glyphResetButton.action = #selector(resetRainCharacters(_:))
        glyphResetButton.bezelStyle = .rounded
        glyphResetButton.controlSize = .small
        glyphResetButton.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        glyphResetButton.setAccessibilityLabel("Reset custom glyphs")
        glyphResetButton.toolTip = "Restore the selected glyph set"
        tabs.addTabViewItem(
            makeOptionsTab(
                title: "Rain",
                views: [
                    makeDescriptionLabel("The falling characters shown after the intro scenes."),
                    makeOptionsGroup(
                        title: "Characters",
                        views: [
                            makeRainGlyphSection(),
                            makeRainFontsSection(),
                            makeTextSection(
                                title: "Custom glyphs", field: charactersField,
                                description: MatrixScreenSaverOptions.charactersDescription,
                                trailingButton: glyphResetButton
                            ),
                        ]),
                    makeOptionsGroup(
                        title: "Animation",
                        views: [
                            makeNumericSection(
                                title: "Density", field: rainDensityField,
                                description: "Number of falling streams. 1 is normal density."),
                            makeNumericSection(
                                title: "Fall speed", field: rainFallSpeedField,
                                description: "Speed of falling streams. 1 is normal speed."),
                            makeRainDurationSection(),
                            makeNumericSection(
                                title: "Change rate", field: errorRateField,
                                description:
                                    "How often characters change. 0 keeps each character fixed."),
                        ]),
                    makeOptionsGroup(
                        title: "Effects",
                        views: [
                            makeCheckboxSection(
                                checkbox: diffuseCheckbox,
                                description: "Add a soft glow around falling characters.")
                        ]),
                ]))
        tabs.autoresizingMask = [.width, .height]
        tabContainer.addSubview(tabs)
        rootStack.addArrangedSubview(tabContainer)
        let groupWidth = -(rootStack.edgeInsets.left + rootStack.edgeInsets.right)
        NSLayoutConstraint.activate([
            tabContainer.widthAnchor.constraint(
                equalTo: rootStack.widthAnchor, constant: groupWidth),
            tabWidth, tabHeight,
        ])

        let okButton = NSButton(title: "OK", target: self, action: #selector(dismissOptions(_:)))
        okButton.bezelStyle = .rounded
        okButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 72).isActive = true

        let footer = NSStackView()
        footer.orientation = .horizontal
        footer.spacing = 8
        footer.alignment = .centerY
        footer.distribution = .fill
        footer.translatesAutoresizingMaskIntoConstraints = false

        let versionString =
            Bundle(for: MatrixScreenSaverOptionsSheetController.self)
            .infoDictionary?["CFBundleShortVersionString"] as? String ?? ""
        let versionLabel = NSTextField(
            labelWithString: versionString.isEmpty ? "" : "v\(versionString)")
        versionLabel.font = .systemFont(ofSize: 11)
        versionLabel.textColor = .secondaryLabelColor
        versionLabel.setContentHuggingPriority(.required, for: .horizontal)

        let coffeeButton = NSButton(
            title: "Buy Me a Coffee", target: self, action: #selector(openDonationPage(_:)))
        // Source: https://cdn.buymeacoffee.com/assets/homepage/meta/favicon-32x32.png
        coffeeButton.image = Bundle(for: MatrixScreenSaverOptionsSheetController.self).image(
            forResource: "BuyMeACoffee")
        coffeeButton.image?.size = NSSize(width: 16, height: 16)
        coffeeButton.image?.isTemplate = false
        coffeeButton.imagePosition = .imageLeft
        coffeeButton.bezelStyle = .inline
        coffeeButton.isBordered = false
        coffeeButton.controlSize = .small
        coffeeButton.contentTintColor = .linkColor
        coffeeButton.font = aboutButton.font
        coffeeButton.setContentHuggingPriority(.required, for: .horizontal)
        // The native centered title uses half the extra width as icon-to-label spacing.
        coffeeButton.widthAnchor.constraint(
            greaterThanOrEqualToConstant: coffeeButton.intrinsicContentSize.width + 8
        ).isActive = true

        let spacerRight = NSView()
        spacerRight.translatesAutoresizingMaskIntoConstraints = false
        spacerRight.setContentHuggingPriority(.defaultLow, for: .horizontal)
        spacerRight.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        let resetButton = NSButton(
            title: "Restore Defaults", target: self, action: #selector(resetToDefaults(_:)))
        resetButton.bezelStyle = .rounded
        resetButton.setContentHuggingPriority(.required, for: .horizontal)

        footer.addArrangedSubview(resetButton)
        footer.addArrangedSubview(spacerRight)
        footer.addArrangedSubview(okButton)

        let informationSpacer = NSView()
        informationSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let information = NSStackView(views: [
            aboutButton, versionLabel, informationSpacer, coffeeButton,
        ])
        information.alignment = .centerY
        information.spacing = 8
        rootStack.addArrangedSubview(information)
        information.widthAnchor.constraint(equalTo: tabContainer.widthAnchor).isActive = true
        let separator = NSBox()
        separator.boxType = .separator
        rootStack.addArrangedSubview(separator)
        separator.widthAnchor.constraint(equalTo: tabContainer.widthAnchor).isActive = true
        rootStack.setCustomSpacing(10, after: information)
        rootStack.setCustomSpacing(12, after: separator)
        rootStack.addArrangedSubview(footer)
        okButton.setContentHuggingPriority(.required, for: .horizontal)
        footer.widthAnchor.constraint(equalTo: rootStack.widthAnchor, constant: groupWidth)
            .isActive = true

        let contentView = NSView()
        contentView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rootStack)
        window.contentView = contentView
        window.defaultButtonCell = okButton.cell as? NSButtonCell

        NSLayoutConstraint.activate([
            rootStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            rootStack.topAnchor.constraint(equalTo: contentView.topAnchor),
            rootStack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            rootStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
        ])

        tabs.delegate = self
        NotificationCenter.default.addObserver(
            self, selector: #selector(screenParametersChanged(_:)),
            name: NSApplication.didChangeScreenParametersNotification, object: nil)
        sizeWindowToFitContent(resetScroll: true)
    }

    /// Groups controls by scope, using native borders and a readable section heading.
    private func makeOptionsGroup(title: String, views: [NSView]) -> NSBox {
        let box = NSBox()
        box.title = title
        box.titleFont = .systemFont(ofSize: NSFont.systemFontSize, weight: .semibold)
        box.contentViewMargins = NSSize(width: 12, height: 10)
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.translatesAutoresizingMaskIntoConstraints = false
        let content = box.contentView!
        content.addSubview(stack)
        NSLayoutConstraint.activate([
            // A single-checkbox group still needs room for the native box's content margins.
            box.heightAnchor.constraint(
                greaterThanOrEqualTo: stack.heightAnchor,
                constant: box.contentViewMargins.height * 2),
            stack.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            stack.topAnchor.constraint(equalTo: content.topAnchor),
            stack.bottomAnchor.constraint(equalTo: content.bottomAnchor),
        ])
        for view in views {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }
        return box
    }

    /// Refreshes editable controls without changing the scene's retained values or enable toggle.
    private func updateSceneControls() {
        cmdOutputHoldSecondsField.isEnabled = cmdSceneCheckbox.state == .on
        nameField.isEnabled = neoMessageSceneCheckbox.state == .on
        linesEditButton.isEnabled = neoMessageSceneCheckbox.state == .on
        for control in [
            commandsEditButton, commandsSequenceRadio, commandsRandomRadio, commandsShuffleRadio,
        ] {
            control.isEnabled = cmdSceneCheckbox.state == .on
        }
    }

    /// Applies the toggled preference and updates any controls that depend on it.
    @objc private func checkboxChanged(_ sender: NSButton) {
        guard let key = checkboxOptions[sender] else { return }
        if sender === neoMessageSceneCheckbox || sender === cmdSceneCheckbox
            || sender === rainRunForeverCheckbox
        {
            finishTextEditing()
        }
        applyOptions { $0[keyPath: key] = sender.state == .on }
        updateSceneControls()
        rainDurationField.isEnabled = !appliedOptions.rainRunForever
    }

    /// Groups shell command controls at their position in the intro sequence.
    private func makeCustomShellCommandsSection() -> NSView {
        commandsEditButton.target = self
        commandsEditButton.action = #selector(editCommands(_:))
        commandsEditButton.setAccessibilityLabel("Edit custom shell commands")
        let label = NSTextField(labelWithString: "Commands")
        label.font = .systemFont(ofSize: NSFont.systemFontSize)
        label.widthAnchor.constraint(equalToConstant: 100).isActive = true
        let heading = NSStackView(views: [label, commandsEditButton])
        heading.spacing = 12
        for radio in [commandsSequenceRadio, commandsRandomRadio, commandsShuffleRadio] {
            radio.target = self
            radio.action = #selector(commandModeChanged(_:))
        }
        let modes = NSStackView(views: [
            commandsSequenceRadio, commandsRandomRadio, commandsShuffleRadio,
        ])
        modes.orientation = .vertical
        modes.alignment = .leading
        modes.spacing = 4
        let stack = NSStackView(views: [
            cmdSceneCheckbox,
            heading, modes,
            makeNumericSection(
                title: "Output hold", field: cmdOutputHoldSecondsField,
                description:
                    "Seconds to show output after each command finishes. 0 continues immediately."),
        ])
        cmdOutputHoldSecondsField.setAccessibilityLabel("Command output hold in seconds")
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 6
        return stack
    }

    /// Keeps the command playback choices mutually exclusive.
    @objc private func commandModeChanged(_ sender: NSButton) {
        commandsSequenceRadio.state = sender === commandsSequenceRadio ? .on : .off
        commandsRandomRadio.state = sender === commandsRandomRadio ? .on : .off
        commandsShuffleRadio.state = sender === commandsShuffleRadio ? .on : .off
        applyOptions {
            $0.commandsRunInSequence = sender !== commandsRandomRadio
            $0.commandsShuffleSequence = sender === commandsShuffleRadio
        }
    }

    /// Opens a separate editor without changing the commands accepted by the main dialog.
    @objc private func editCommands(_ sender: Any?) {
        editingCommands = true
        openListEditor()
    }

    /// Builds the simple "Neo message lines [Edit…]" row shown in the main sheet.
    private func makeNeoMessageLinesButtonRow() -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.setHuggingPriority(.required, for: .vertical)

        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 12
        row.alignment = .centerY

        let label = NSTextField(labelWithString: "Lines")
        label.font = .systemFont(ofSize: NSFont.systemFontSize)
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.widthAnchor.constraint(equalToConstant: 100).isActive = true

        linesEditButton.target = self
        linesEditButton.action = #selector(editLines(_:))
        linesEditButton.setContentHuggingPriority(.required, for: .horizontal)
        linesEditButton.setAccessibilityLabel("Edit Neo message lines")

        row.addArrangedSubview(label)
        row.addArrangedSubview(linesEditButton)

        stack.addArrangedSubview(row)
        stack.addArrangedSubview(
            makeDescriptionLabel("Customize the intro message, or use the default greeting."))
        return stack
    }

    /// Builds the shared, reorderable scene list editor presented as a sheet.
    private func buildLinesEditorWindow() -> NSWindow {
        let editorWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1, height: 1),
            styleMask: [.titled],
            backing: .buffered,
            defer: false
        )
        editorWindow.title = "Neo Message Lines"
        editorWindow.isReleasedWhenClosed = false

        // --- table setup ---
        let handleCol = NSTableColumn(identifier: Self.handleColumnID)
        handleCol.title = ""
        handleCol.width = 18
        handleCol.minWidth = 18
        handleCol.maxWidth = 18
        handleCol.resizingMask = []

        let textCol = NSTableColumn(identifier: Self.textColumnID)
        textCol.title = "Line"
        textCol.resizingMask = .autoresizingMask
        textCol.minWidth = 200

        let removeCol = NSTableColumn(identifier: Self.removeColumnID)
        removeCol.title = ""
        removeCol.width = 28
        removeCol.minWidth = 28
        removeCol.maxWidth = 28
        removeCol.resizingMask = []

        linesTableView.addTableColumn(handleCol)
        linesTableView.addTableColumn(textCol)
        linesTableView.addTableColumn(removeCol)
        linesTableView.headerView = nil
        linesTableView.rowHeight = Self.lineRowHeight
        linesTableView.intercellSpacing = NSSize(width: 4, height: 2)
        linesTableView.usesAlternatingRowBackgroundColors = false
        linesTableView.allowsMultipleSelection = false
        linesTableView.allowsEmptySelection = true
        linesTableView.dataSource = self
        linesTableView.delegate = self
        linesTableView.registerForDraggedTypes([Self.dragPboardType])
        linesTableView.draggingDestinationFeedbackStyle = .gap

        linesScrollView.documentView = linesTableView
        linesScrollView.hasVerticalScroller = false
        linesScrollView.hasHorizontalScroller = false
        linesScrollView.autohidesScrollers = true
        linesScrollView.borderType = .lineBorder
        linesScrollView.translatesAutoresizingMaskIntoConstraints = false

        // --- buttons ---
        linesEditorAddButton = NSButton(title: "+", target: self, action: #selector(addLine(_:)))
        linesEditorAddButton.bezelStyle = .rounded

        resetLinesButton.target = self
        resetLinesButton.action = #selector(resetLines(_:))
        let cancelLinesButton = NSButton(
            title: "Cancel", target: self, action: #selector(cancelLines(_:)))
        let okLinesButton = NSButton(title: "OK", target: self, action: #selector(applyLines(_:)))
        okLinesButton.keyEquivalent = "\r"
        cancelLinesButton.keyEquivalent = "\u{1b}"

        let dialogButtons = NSStackView(views: [cancelLinesButton, okLinesButton])
        dialogButtons.orientation = .horizontal
        dialogButtons.spacing = 8

        let footer = NSStackView()
        footer.orientation = .horizontal
        footer.spacing = 8
        footer.alignment = .centerY
        let footerSpacer = NSView()
        footerSpacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        footerSpacer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        footer.addArrangedSubview(resetLinesButton)
        footer.addArrangedSubview(footerSpacer)
        footer.addArrangedSubview(dialogButtons)

        let editorStack = NSStackView()
        editorStack.orientation = .vertical
        editorStack.alignment = .leading
        editorStack.spacing = 12
        editorStack.edgeInsets = NSEdgeInsets(top: 20, left: 20, bottom: 20, right: 20)
        editorStack.translatesAutoresizingMaskIntoConstraints = false

        editorStack.addArrangedSubview(linesScrollView)
        editorStack.addArrangedSubview(linesEditorAddButton)
        let description = makeDescriptionLabel("")
        let warning = makeDescriptionLabel(MatrixScreenSaverOptions.commandsSecurityWarning)
        editorDescriptionLabel = description
        editorSecurityWarning = warning
        editorStack.addArrangedSubview(description)
        editorStack.addArrangedSubview(warning)
        editorStack.addArrangedSubview(footer)

        linesScrollView.widthAnchor.constraint(
            equalTo: editorStack.widthAnchor,
            constant: -(editorStack.edgeInsets.left + editorStack.edgeInsets.right)
        ).isActive = true
        footer.widthAnchor.constraint(
            equalTo: editorStack.widthAnchor,
            constant: -(editorStack.edgeInsets.left + editorStack.edgeInsets.right)
        ).isActive = true
        for label in [description, warning] {
            label.widthAnchor.constraint(equalTo: linesScrollView.widthAnchor).isActive = true
        }
        linesScrollView.widthAnchor.constraint(equalToConstant: 460).isActive = true

        let contentView = NSView()
        contentView.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(editorStack)
        editorWindow.contentView = contentView

        NSLayoutConstraint.activate([
            editorStack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            editorStack.topAnchor.constraint(equalTo: contentView.topAnchor),
            editorStack.trailingAnchor.constraint(lessThanOrEqualTo: contentView.trailingAnchor),
            editorStack.bottomAnchor.constraint(lessThanOrEqualTo: contentView.bottomAnchor),
        ])

        return editorWindow
    }

    /// Opens the lines editor as a sheet over the main options window.
    @objc private func editLines(_ sender: Any?) {
        editingCommands = false
        openListEditor()
    }

    /// Loads the selected scene's values without committing edits from the previous sheet.
    private func openListEditor() {
        let editor = linesEditorWindow ?? buildLinesEditorWindow()
        linesEditorWindow = editor
        editor.title = editingCommands ? "Custom Shell Commands" : "Neo Message Lines"
        editorDescriptionLabel?.stringValue =
            editingCommands
            ? MatrixScreenSaverOptions.commandsDescription
            : MatrixScreenSaverOptions.neoMessageLinesDescription
        editorSecurityWarning?.isHidden = !editingCommands
        resetLinesButton.isHidden = editingCommands
        linesTableView.setAccessibilityLabel(
            editingCommands ? "Custom commands" : "Neo message lines")
        linesEditorAddButton.setAccessibilityLabel(editingCommands ? "Add command" : "Add message")
        finishTextEditing()
        editorLines = editingCommands ? appliedOptions.commands : appliedOptions.neoMessageLines
        linesTableView.reloadData()
        refreshLinesSection()
        window.beginSheet(editor)
    }

    /// Commits the editor lines and closes the editor sheet.
    @objc private func applyLines(_ sender: Any?) {
        linesEditorWindow?.makeFirstResponder(nil)
        flushEditorLines()
        let key = editingCommands ? \MatrixScreenSaverOptions.commands : \.neoMessageLines
        applyOptions { $0[keyPath: key] = editorLines }
        window.endSheet(linesEditorWindow ?? window)
    }

    /// Discards editor changes and closes the editor sheet.
    @objc private func cancelLines(_ sender: Any?) {
        linesEditorWindow?.makeFirstResponder(nil)
        window.endSheet(linesEditorWindow ?? window)
    }

    /// Syncs visible text-field values back into `editorLines` before a reload.
    private func flushEditorLines() {
        for row in 0..<linesTableView.numberOfRows {
            guard
                let cell = linesTableView.view(atColumn: 1, row: row, makeIfNecessary: false)
                    as? NSTableCellView,
                let field = cell.textField
            else { continue }
            editorLines[row] = field.stringValue
        }
    }

    /// Adds a new empty line to the editor table.
    @objc private func addLine(_ sender: Any?) {
        guard editorLines.count < maximumEditorRows else { return }
        flushEditorLines()
        editorLines.append("")
        linesTableView.reloadData()
        refreshLinesSection()
        let newRow = editorLines.count - 1
        linesTableView.scrollRowToVisible(newRow)
        // Begin editing the new cell immediately
        linesTableView.editColumn(1, row: newRow, with: nil, select: true)
    }

    /// Removes the row whose "−" button was tapped.
    @objc private func removeLine(_ sender: NSButton) {
        let row = linesTableView.row(for: sender)
        guard row >= 0, editorLines.count > minimumEditorRows else { return }
        flushEditorLines()
        editorLines.remove(at: row)
        linesTableView.reloadData()
        refreshLinesSection()
    }

    /// Resets the editor table to the four default Neo message lines.
    @objc private func resetLines(_ sender: Any?) {
        editorLines = MatrixScreenSaverOptions.defaultNeoMessageLines
        linesTableView.reloadData()
        refreshLinesSection()
    }

    /// Updates button states and resizes the editor window to fit current row count.
    private func refreshLinesSection() {
        let count = editorLines.count
        linesEditorAddButton.isEnabled = count < maximumEditorRows
        linesScrollView.hasVerticalScroller = count > 10
        let tableHeight =
            CGFloat(max(1, min(count, 10)))
            * (Self.lineRowHeight + linesTableView.intercellSpacing.height)
        if let constraint = linesScrollHeightConstraint {
            constraint.constant = tableHeight
        } else {
            let c = linesScrollView.heightAnchor.constraint(equalToConstant: tableHeight)
            c.isActive = true
            linesScrollHeightConstraint = c
        }
        guard let editor = linesEditorWindow, let contentView = editor.contentView else { return }
        contentView.layoutSubtreeIfNeeded()
        if let editorStack = contentView.subviews.first as? NSStackView {
            let fittingSize = editorStack.fittingSize
            let contentSize = NSSize(
                width: ceil(fittingSize.width + editorStack.edgeInsets.right),
                height: ceil(fittingSize.height)
            )
            editor.setContentSize(contentSize)
            editor.contentMinSize = contentSize
        }
    }

    // MARK: – NSTableViewDataSource

    func numberOfRows(in tableView: NSTableView) -> Int { editorLines.count }

    func tableView(
        _ tableView: NSTableView,
        pasteboardWriterForRow row: Int
    ) -> (any NSPasteboardWriting)? {
        let item = NSPasteboardItem()
        item.setString("\(row)", forType: Self.dragPboardType)
        return item
    }

    func tableView(
        _ tableView: NSTableView,
        validateDrop info: any NSDraggingInfo,
        proposedRow row: Int,
        proposedDropOperation dropOperation: NSTableView.DropOperation
    ) -> NSDragOperation {
        return info.draggingSource as? NSTableView === tableView && dropOperation == .above
            ? .move : []
    }

    func tableView(
        _ tableView: NSTableView,
        acceptDrop info: any NSDraggingInfo,
        row: Int,
        dropOperation: NSTableView.DropOperation
    ) -> Bool {
        guard info.draggingSource as? NSTableView === tableView, dropOperation == .above,
            let srcStr = info.draggingPasteboard.string(forType: Self.dragPboardType),
            let srcRow = Int(srcStr), editorLines.indices.contains(srcRow),
            (0...editorLines.count).contains(row)
        else { return false }
        flushEditorLines()
        let item = editorLines.remove(at: srcRow)
        let dest = srcRow < row ? row - 1 : row
        editorLines.insert(item, at: dest)
        tableView.reloadData()
        return true
    }

    // MARK: – NSTableViewDelegate

    func tableView(
        _ tableView: NSTableView,
        viewFor tableColumn: NSTableColumn?,
        row: Int
    ) -> NSView? {
        guard let col = tableColumn else { return nil }

        switch col.identifier {
        case Self.handleColumnID:
            let cellView = NSTableCellView()
            let label = NSTextField(labelWithString: "⠿")
            label.font = .systemFont(ofSize: 14)
            label.textColor = .tertiaryLabelColor
            label.alignment = .center
            label.translatesAutoresizingMaskIntoConstraints = false
            cellView.addSubview(label)
            NSLayoutConstraint.activate([
                label.centerXAnchor.constraint(equalTo: cellView.centerXAnchor),
                label.centerYAnchor.constraint(equalTo: cellView.centerYAnchor),
            ])
            return cellView

        case Self.textColumnID:
            let identifier = NSUserInterfaceItemIdentifier("lineTextCell")
            let cellView: NSTableCellView
            if let reused = tableView.makeView(withIdentifier: identifier, owner: self)
                as? NSTableCellView
            {
                cellView = reused
            } else {
                cellView = NSTableCellView()
                cellView.identifier = identifier
                let field = NSTextField(string: "")
                field.isEditable = true
                field.delegate = self
                field.isBordered = false
                field.drawsBackground = false
                field.translatesAutoresizingMaskIntoConstraints = false
                cellView.addSubview(field)
                cellView.textField = field
                NSLayoutConstraint.activate([
                    field.leadingAnchor.constraint(equalTo: cellView.leadingAnchor),
                    field.trailingAnchor.constraint(equalTo: cellView.trailingAnchor),
                    field.centerYAnchor.constraint(equalTo: cellView.centerYAnchor),
                ])
            }
            cellView.textField?.stringValue = editorLines[row]
            cellView.textField?.font =
                editingCommands
                ? .monospacedSystemFont(ofSize: 12, weight: .regular) : .systemFont(ofSize: 13)
            cellView.textField?.setAccessibilityLabel(
                editingCommands ? "Command \(row + 1)" : "Message \(row + 1)")
            return cellView

        case Self.removeColumnID:
            let btn = NSButton(title: "−", target: self, action: #selector(removeLine(_:)))
            btn.bezelStyle = .rounded
            btn.font = .systemFont(ofSize: 13)
            btn.isEnabled = editorLines.count > minimumEditorRows
            btn.setAccessibilityLabel(
                editingCommands ? "Remove command \(row + 1)" : "Remove message \(row + 1)")
            return btn

        default:
            return nil
        }
    }

    func tableView(_ tableView: NSTableView, heightOfRow row: Int) -> CGFloat {
        Self.lineRowHeight
    }

    /// Keeps list drafts local and coalesces typing in the main dialog.
    func controlTextDidChange(_ notification: Notification) {
        guard let field = notification.object as? NSTextField else { return }
        if let linesEditorWindow, field.window === linesEditorWindow {
            let row = linesTableView.row(for: field)
            if editorLines.indices.contains(row) {
                editorLines[row] = field.currentEditor()?.string ?? field.stringValue
            }
            return
        }
        if field === charactersField { updateRainGlyphPreview() }
        showNumericHelp(for: field)
        editedField = field
        textEditTimer?.invalidate()
        textEditTimer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) {
            [weak self] _ in
            self?.applyTextEdit(finishing: false)
        }
    }

    /// Applies the final field value immediately when focus leaves it.
    func controlTextDidEndEditing(_ notification: Notification) {
        guard let field = notification.object as? NSTextField, field === editedField else { return }
        applyTextEdit(finishing: true)
    }

    /// Lets Escape close the dialog even when the main window’s field editor has focus.
    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector)
        -> Bool
    {
        guard control.window === window, !textView.hasMarkedText(),
            commandSelector == #selector(NSResponder.cancelOperation(_:))
        else { return false }
        dismissOptions(nil)
        return true
    }

    /// Prevents AppKit's text substitutions from rewriting executable shell syntax.
    func controlTextDidBeginEditing(_ notification: Notification) {
        guard editingCommands, let field = notification.object as? NSTextField,
            let linesEditorWindow, field.window === linesEditorWindow,
            let editor = field.currentEditor() as? NSTextView
        else { return }
        editor.isAutomaticQuoteSubstitutionEnabled = false
        editor.isAutomaticDashSubstitutionEnabled = false
        editor.isAutomaticSpellingCorrectionEnabled = false
    }

    /// Builds the scan lines slider row with a live percentage label.
    private func makeScanLinesSection() -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.setHuggingPriority(.required, for: .vertical)

        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 8
        row.alignment = .centerY

        let label = NSTextField(labelWithString: "Scan lines")
        label.font = .systemFont(ofSize: NSFont.systemFontSize)
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.widthAnchor.constraint(equalToConstant: 100).isActive = true
        scanLinesSlider.setAccessibilityLabel("Scan line intensity")
        scanLinesDirectionPopup.setAccessibilityLabel("Scan line direction")

        scanLinesSlider.target = self
        scanLinesSlider.action = #selector(scanLinesSliderChanged(_:))
        scanLinesSlider.isContinuous = true
        scanLinesDirectionPopup.target = self
        scanLinesDirectionPopup.action = #selector(scanLinesDirectionChanged(_:))
        scanLinesSlider.translatesAutoresizingMaskIntoConstraints = false
        scanLinesSlider.widthAnchor.constraint(equalToConstant: 120).isActive = true

        scanLinesValueLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        scanLinesValueLabel.textColor = .secondaryLabelColor
        scanLinesValueLabel.setContentHuggingPriority(.required, for: .horizontal)

        row.addArrangedSubview(label)
        row.addArrangedSubview(scanLinesSlider)
        row.addArrangedSubview(scanLinesValueLabel)
        row.addArrangedSubview(scanLinesDirectionPopup)

        stack.addArrangedSubview(row)
        stack.addArrangedSubview(
            makeDescriptionLabel("CRT texture across all scenes. Set to 0% to turn it off."))
        return stack
    }

    /// Updates the percentage label immediately and queues a distinct overlay intensity.
    @objc private func scanLinesSliderChanged(_ sender: NSSlider) {
        let percent = sender.doubleValue.rounded()
        scanLinesValueLabel.stringValue = "\(Int(percent))%"
        let intensity = percent / 100
        let applied = appliedOptions.scanLinesIntensity
        guard intensity != (pendingScanLinesIntensity ?? applied) else { return }
        pendingScanLinesIntensity = intensity == applied ? nil : intensity
        scheduleSliderApply()
    }

    /// Applies a change in the overlay’s direction.
    @objc private func scanLinesDirectionChanged(_ sender: NSPopUpButton) {
        applyOptions { $0.scanLinesVertical = sender.indexOfSelectedItem == 0 }
    }

    /// Builds a checkbox row with its explanatory description.
    private func makeCheckboxSection(checkbox: NSButton, description: String) -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.setHuggingPriority(.required, for: .vertical)

        checkbox.setButtonType(.switch)
        stack.addArrangedSubview(checkbox)
        stack.addArrangedSubview(makeDescriptionLabel(description))
        return stack
    }

    /// Builds a labeled numeric input row with its description.
    private func makeNumericSection(title: String, field: NSTextField, description: String)
        -> NSView
    {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.setHuggingPriority(.required, for: .vertical)

        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 12
        row.alignment = .centerY

        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: NSFont.systemFontSize)
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.widthAnchor.constraint(equalToConstant: 100).isActive = true
        field.setAccessibilityLabel(title)

        field.alignment = .left
        field.controlSize = .regular
        field.translatesAutoresizingMaskIntoConstraints = false
        field.widthAnchor.constraint(equalToConstant: Self.fourDigitFieldWidth).isActive = true

        row.addArrangedSubview(label)
        row.addArrangedSubview(field)

        stack.addArrangedSubview(row)
        let help = makeDescriptionLabel(description)
        numericHelp[field] = (help, description)
        stack.addArrangedSubview(help)
        return stack
    }

    /// Keeps the rain-only preset, sample, and customization guidance together.
    private func makeRainGlyphSection() -> NSView {
        let heading = NSTextField(labelWithString: "Glyph set")
        heading.font = .systemFont(ofSize: NSFont.systemFontSize)
        for (index, radio) in rainGlyphRadios.enumerated() {
            radio.tag = index
            radio.target = self
            radio.action = #selector(rainGlyphSetChanged(_:))
        }
        let row = NSStackView(views: rainGlyphRadios)
        row.spacing = 12
        rainGlyphPreview.drawsBackground = true
        rainGlyphPreview.backgroundColor = .black
        rainGlyphPreview.textColor = .green
        // Fonts can contain thousands of glyphs; the sample must not displace the settings below it.
        rainGlyphPreview.lineBreakMode = .byCharWrapping
        rainGlyphPreview.maximumNumberOfLines = 3
        rainGlyphPreview.heightAnchor.constraint(equalToConstant: 48).isActive = true
        rainGlyphPreview.setAccessibilityLabel("Rain glyph sample")
        let note = makeDescriptionLabel(
            "Resurrections and Classic use their bundled fonts and glyphs. Choose Custom to edit them."
        )
        let stack = NSStackView(views: [heading, row, rainGlyphPreview, note])
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8
        stack.setHuggingPriority(.required, for: .vertical)
        rainGlyphPreview.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        note.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        row.toolTip =
            "Resurrections and Classic keep their original fonts. Custom uses the Font setting below."
        return stack
    }

    /// Preserves glyph edits and starts Custom with the system font when switching presets.
    @objc private func rainGlyphSetChanged(_ sender: NSButton) {
        finishTextEditing()
        let glyphSet = RainGlyphSet.allCases[sender.tag]
        applyOptions {
            if glyphSet == .custom, $0.rainGlyphSet != .custom {
                $0.rainFonts = MatrixScreenSaverOptions.defaultRainFonts
            }
            $0.rainGlyphSet = glyphSet
        }
        updateRainGlyphControls()
    }

    /// Keeps custom font and glyph controls inactive while using a film preset.
    private func updateRainGlyphControls() {
        for (preset, radio) in zip(RainGlyphSet.allCases, rainGlyphRadios) {
            radio.state = preset == appliedOptions.rainGlyphSet ? .on : .off
        }
        let customEnabled = appliedOptions.rainGlyphSet == .custom
        rainFontsButton.isEnabled = customEnabled
        rainFontsResetButton.isEnabled = customEnabled
        charactersField.isEnabled = customEnabled
        glyphResetButton.isEnabled = customEnabled
        rebuildRainFontsMenu()
        updateRainGlyphPreview()
    }

    /// Clears the override so the preview returns to the selected preset's repertoire.
    @objc private func resetRainCharacters(_ sender: Any?) {
        if editedField === charactersField { discardTextEdit() }
        charactersField.abortEditing()
        charactersField.stringValue = ""
        applyOptions { $0.characters = "" }
        updateRainGlyphPreview()
    }

    /// Reads the renderer's actual repertoire so custom filtering and preset weighting stay consistent.
    private func updateRainGlyphPreview() {
        var options = MatrixScreenSaverOptions()
        options.rainGlyphSet = appliedOptions.rainGlyphSet
        options.rainFonts = appliedOptions.rainFonts
        options.characters = charactersField.currentEditor()?.string ?? charactersField.stringValue
        let renderer = NativeMatrixRenderer()
        renderer.updateConfiguration(options.sanitized().rendererConfiguration())
        let name = renderer.activeRainFonts.first
        rainGlyphPreview.font =
            name.flatMap { RainFontCatalog.font(named: $0, size: 12) }
            ?? NSFont.monospacedSystemFont(ofSize: 12, weight: .medium)
        rainGlyphPreview.stringValue = String(String.UnicodeScalarView(renderer.rainGlyphs))
        rainGlyphPreview.invalidateIntrinsicContentSize()
    }

    /// Builds the rain fonts picker with every discovered font family.
    private func makeRainFontsSection() -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.setHuggingPriority(.required, for: .vertical)

        let heading = NSTextField(labelWithString: "Font")
        heading.font = .systemFont(ofSize: NSFont.systemFontSize)
        heading.widthAnchor.constraint(equalToConstant: 100).isActive = true

        rainFontsButton.setAccessibilityLabel("Font")
        rainFontsButton.translatesAutoresizingMaskIntoConstraints = false
        rainFontsButton.widthAnchor.constraint(equalToConstant: 220).isActive = true
        (rainFontsButton.cell as? NSPopUpButtonCell)?.lineBreakMode = .byTruncatingTail

        let resetButton = rainFontsResetButton
        resetButton.target = self
        resetButton.action = #selector(resetRainFont(_:))
        resetButton.bezelStyle = .rounded
        resetButton.controlSize = .small
        resetButton.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        resetButton.setAccessibilityLabel("Reset font to default")
        resetButton.toolTip = "Use System Mono Font"
        let row = NSStackView(views: [heading, rainFontsButton, resetButton])
        row.orientation = .horizontal
        row.alignment = .centerY
        row.spacing = 12

        stack.addArrangedSubview(row)
        return stack
    }

    /// Shows the preset's bundled font or the saved Custom font in the picker.
    private func rebuildRainFontsMenu() {
        let menu = NSMenu()
        let systemTitle = "System Mono Font"
        let activeFont = appliedOptions.rainGlyphSet.fontName ?? appliedOptions.rainFonts.first
        let summary = activeFont ?? systemTitle
        menu.addItem(NSMenuItem(title: summary, action: nil, keyEquivalent: ""))

        let systemItem = NSMenuItem(
            title: systemTitle, action: #selector(selectRainFont(_:)), keyEquivalent: "")
        systemItem.target = self
        systemItem.state = activeFont == nil ? .on : .off

        let bundledFonts = RainGlyphSet.allCases.compactMap(\.fontName)
        let families = RainFontCatalog.families(alwaysInclude: appliedOptions.rainFonts).filter {
            !bundledFonts.contains($0)
        }
        for (index, group) in [bundledFonts, families].enumerated() {
            if index == 1 {
                menu.addItem(systemItem)
                menu.addItem(.separator())
            }
            for family in group {
                let item = NSMenuItem(
                    title: family, action: #selector(selectRainFont(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = family
                item.state = activeFont == family ? .on : .off
                menu.addItem(item)
            }
        }
        rainFontsButton.menu = menu
        rainFontsButton.selectItem(at: 0)
    }

    /// Selects one font; the system font uses the existing empty selection.
    @objc private func selectRainFont(_ sender: NSMenuItem) {
        let family = sender.representedObject as? String
        setSelectedRainFonts(family.map { [$0] } ?? [])
    }

    /// Restores the default font without changing the glyph set or custom characters.
    @objc private func resetRainFont(_ sender: Any?) {
        setSelectedRainFonts(MatrixScreenSaverOptions.defaultRainFonts)
    }

    /// Keeps the menu and glyph sample in sync with the selected font.
    private func setSelectedRainFonts(_ fonts: [String]) {
        applyOptions { $0.rainFonts = fonts }
        rebuildRainFontsMenu()
        updateRainGlyphPreview()
    }

    /// Builds a labeled text input row with its description and optional action.
    private func makeTextSection(
        title: String, field: NSTextField, description: String, trailingButton: NSButton? = nil
    ) -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.setHuggingPriority(.required, for: .vertical)

        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 12
        row.alignment = .centerY

        let label = NSTextField(labelWithString: title)
        label.font = .systemFont(ofSize: NSFont.systemFontSize)
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.widthAnchor.constraint(equalToConstant: 100).isActive = true
        field.setAccessibilityLabel(title)

        field.alignment = .left
        field.controlSize = .regular
        field.translatesAutoresizingMaskIntoConstraints = false
        field.widthAnchor.constraint(equalToConstant: Self.textFieldWidth).isActive = true

        row.addArrangedSubview(label)
        row.addArrangedSubview(field)
        if let trailingButton { row.addArrangedSubview(trailingButton) }

        stack.addArrangedSubview(row)
        stack.addArrangedSubview(makeDescriptionLabel(description))
        return stack
    }

    /// Builds the rain duration section with "Run forever" checkbox and optional seconds field.
    private func makeRainDurationSection() -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.setHuggingPriority(.required, for: .vertical)

        let checkboxRow = NSStackView()
        checkboxRow.orientation = .horizontal
        checkboxRow.spacing = 0
        checkboxRow.alignment = .centerY
        rainRunForeverCheckbox.setButtonType(.switch)
        checkboxRow.addArrangedSubview(rainRunForeverCheckbox)

        let secondsRow = NSStackView()
        secondsRow.orientation = .horizontal
        secondsRow.spacing = 12
        secondsRow.alignment = .centerY

        let secondsLabel = NSTextField(labelWithString: "Seconds")
        secondsLabel.font = .systemFont(ofSize: NSFont.systemFontSize)
        secondsLabel.setContentHuggingPriority(.required, for: .horizontal)
        secondsLabel.widthAnchor.constraint(equalToConstant: 100).isActive = true
        rainDurationField.setAccessibilityLabel("Rain duration in seconds")

        rainDurationField.alignment = .left
        rainDurationField.controlSize = .regular
        rainDurationField.translatesAutoresizingMaskIntoConstraints = false
        rainDurationField.widthAnchor.constraint(equalToConstant: Self.fourDigitFieldWidth)
            .isActive = true

        secondsRow.addArrangedSubview(secondsLabel)
        secondsRow.addArrangedSubview(rainDurationField)

        stack.addArrangedSubview(checkboxRow)
        stack.addArrangedSubview(secondsRow)
        let description =
            "When off, rain winds down after this many seconds, then the scene sequence repeats."
        let help = makeDescriptionLabel(description)
        numericHelp[rainDurationField] = (help, description)
        stack.addArrangedSubview(help)
        return stack
    }

    /// Builds the character size slider with a live size label.
    private func makeCharacterSizeSection() -> NSView {
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 4
        stack.setHuggingPriority(.required, for: .vertical)

        let row = NSStackView()
        row.orientation = .horizontal
        row.spacing = 8
        row.alignment = .centerY

        let titleLabel = NSTextField(labelWithString: "Character size")
        titleLabel.font = .systemFont(ofSize: NSFont.systemFontSize)
        titleLabel.setContentHuggingPriority(.required, for: .horizontal)
        titleLabel.widthAnchor.constraint(equalToConstant: 100).isActive = true
        characterSizeSlider.setAccessibilityLabel("Character size")

        characterSizeSlider.translatesAutoresizingMaskIntoConstraints = false
        characterSizeSlider.widthAnchor.constraint(equalToConstant: 120).isActive = true

        characterSizeValueLabel.font = .monospacedDigitSystemFont(ofSize: 12, weight: .regular)
        characterSizeValueLabel.textColor = .secondaryLabelColor
        characterSizeValueLabel.setContentHuggingPriority(.required, for: .horizontal)

        row.addArrangedSubview(titleLabel)
        row.addArrangedSubview(characterSizeSlider)
        row.addArrangedSubview(characterSizeValueLabel)

        stack.addArrangedSubview(row)
        stack.addArrangedSubview(
            makeDescriptionLabel("Character cell dimensions in pixels, used by every scene."))
        return stack
    }

    /// Updates the size label immediately and queues a distinct grid size.
    @objc private func characterSizeSliderChanged(_ sender: NSSlider) {
        let index = Int(sender.doubleValue.rounded())
        let pair = MatrixScreenSaverOptions.characterSizePairs[index]
        characterSizeValueLabel.stringValue = "\(pair.width)×\(pair.height)"
        let applied = (width: appliedOptions.characterWidth, height: appliedOptions.characterHeight)
        guard pair != (pendingCharacterSize ?? applied) else { return }
        pendingCharacterSize = pair == applied ? nil : pair
        scheduleSliderApply()
    }

    /// Builds a top-aligned tab page with full-width sections so help text wraps within the page.
    private func makeOptionsTab(title: String, views: [NSView]) -> NSTabViewItem {
        let item = NSTabViewItem(identifier: title)
        item.label = title
        let scroll = NSScrollView(frame: tabs.contentRect)
        scroll.borderType = .noBorder
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.autohidesScrollers = true
        scroll.scrollerStyle = .overlay
        scroll.setAccessibilityLabel("\(title) settings")
        let contentView = NSView(frame: NSRect(origin: .zero, size: scroll.contentSize))
        scroll.documentView = contentView
        item.view = scroll
        let stack = NSStackView(views: views)
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 12
        stack.setHuggingPriority(.required, for: .vertical)
        stack.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(
                equalTo: contentView.leadingAnchor, constant: Self.pagePadding),
            stack.trailingAnchor.constraint(
                equalTo: contentView.trailingAnchor, constant: -Self.pagePadding),
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Self.pagePadding),
        ])
        for view in views {
            view.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true
        }

        return item
    }

    /// Creates the smaller descriptive text used under each option row.
    private func makeDescriptionLabel(_ description: String) -> NSTextField {
        let label = NSTextField(wrappingLabelWithString: description)
        label.font = .systemFont(ofSize: NSFont.smallSystemFontSize)
        label.textColor = .secondaryLabelColor
        label.alignment = .left
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return label
    }

    /// Applies the current field if valid. Incomplete input only produces feedback when finished.
    /// - Parameter finishing: Whether the field is losing focus or the dialog is closing.
    private func applyTextEdit(finishing: Bool) {
        guard let field = editedField else { return }
        if finishing {
            textEditTimer?.invalidate()
            textEditTimer = nil
            editedField = nil
        }
        let editor = field.currentEditor() as? NSTextView
        if !finishing, editor?.hasMarkedText() == true { return }
        let text = finishing ? field.stringValue : (editor?.string ?? field.stringValue)
        if field === nameField {
            applyOptions { $0.name = text }
        } else if field === charactersField {
            applyOptions { $0.characters = text }
        } else {
            applyNumericEdit(text, in: field, finishing: finishing)
        }
    }

    /// Commits valid numbers or restores the last accepted value with inline help.
    private func applyNumericEdit(_ text: String, in field: NSTextField, finishing: Bool) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        if let setting = decimalOptions[field] {
            let normalized = trimmed.replacingOccurrences(of: ",", with: ".")
            if let value = Double(normalized), value.isFinite, setting.range.contains(value),
                !normalized.hasSuffix(".")
            {
                applyOptions { $0[keyPath: setting.key] = value }
                if finishing {
                    field.stringValue = Self.format(appliedOptions[keyPath: setting.key])
                }
            } else if finishing {
                field.stringValue = Self.format(appliedOptions[keyPath: setting.key])
                showNumericHelp(for: field, error: setting.help)
            }
        } else if field === rainDurationField {
            let range =
                MatrixScreenSaverOptions
                .minimumRainDurationSeconds...MatrixScreenSaverOptions.maximumRainDurationSeconds
            if let value = Int(trimmed), range.contains(value) {
                applyOptions { $0.rainDurationSeconds = value }
                if finishing { field.stringValue = Self.format(value) }
            } else if finishing {
                field.stringValue = Self.format(appliedOptions.rainDurationSeconds)
                showNumericHelp(for: field, error: "Enter a whole number from 1 to 9999 seconds.")
            }
        }
    }

    /// Reuses the field’s help row so an invalid value never opens another dialog.
    private func showNumericHelp(for field: NSTextField, error: String? = nil) {
        guard let help = numericHelp[field] else { return }
        let text = error ?? help.description
        let changed = help.label.stringValue != text
        help.label.stringValue = text
        help.label.textColor = error == nil ? .secondaryLabelColor : .systemRed
        field.setAccessibilityHelp(text)
        if changed && field.window === window { sizeWindowToFitContent() }
    }

    /// Finishes the active AppKit editor before closing or disabling its control.
    private func finishTextEditing() {
        guard editedField != nil else { return }
        window.makeFirstResponder(nil)
        applyTextEdit(finishing: true)
    }

    /// Drops pending text before replacing the entire settings snapshot.
    private func discardTextEdit() {
        textEditTimer?.invalidate()
        textEditTimer = nil
        let field = editedField
        editedField = nil
        field?.abortEditing()
    }

    /// Fits each newly selected tab and starts its viewport at the top.
    func tabView(_ tabView: NSTabView, didSelect tabViewItem: NSTabViewItem?) {
        sizeWindowToFitContent(resetScroll: true)
    }

    /// Uses the presenting display once the window or attached sheet is shown.
    func windowDidBecomeKey(_ notification: Notification) {
        sizeWindowToFitContent()
    }

    /// Refits when the window crosses to a different display.
    func windowDidChangeScreen(_ notification: Notification) {
        sizeWindowToFitContent()
    }

    /// Refits attached sheets when their parent moves the native sheet anchor.
    func windowDidMove(_ notification: Notification) {
        if window.sheetParent != nil { sizeWindowToFitContent() }
    }

    /// Keeps the viewport within the work area after display configuration changes.
    @objc private func screenParametersChanged(_ notification: Notification) {
        sizeWindowToFitContent()
    }

    /// Routes the native close button through the same dismissal path as OK.
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        dismissOptions(sender)
        return false
    }

    /// Finalizes any active edit if the window closes programmatically.
    func windowWillClose(_ notification: Notification) {
        finishTextEditing()
        finishClosing()
    }

    /// Delivers pending sliders before the one-time close callback.
    private func finishClosing() {
        guard !didClose else {
            return
        }
        didClose = true
        flushSliderEdits()
        onClose?()
    }

    /// Formats a decimal option for display in a text field.
    private static func format(_ value: Double) -> String {
        numberFormatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    /// Formats an integer option for display in a text field.
    private static func format(_ value: Int) -> String {
        "\(value)"
    }

    /// Sizes the document to its contents and limits only the viewport to the available space.
    /// - Parameter resetScroll: Whether selection changed and the page should start at its top leading edge.
    private func sizeWindowToFitContent(resetScroll: Bool = false) {
        guard !isFittingWindow, let content = window.contentView,
            let scroll = tabs.selectedTabViewItem?.view as? NSScrollView,
            let document = scroll.documentView, let stack = document.subviews.first as? NSStackView
        else { return }
        isFittingWindow = true
        defer { isFittingWindow = false }

        let visible = scroll.documentVisibleRect
        let rightToLeft = document.userInterfaceLayoutDirection == .rightToLeft
        let offsetFromLeading =
            rightToLeft
            ? document.bounds.maxX - visible.maxX : visible.minX - document.bounds.minX
        let offsetFromTop = document.bounds.maxY - visible.maxY
        let sheetParent = window.sheetParent
        let screen = sheetParent?.screen ?? window.screen ?? NSScreen.main
        let visibleFrame = screen?.visibleFrame
        let horizontalMargins = rootStack.edgeInsets.left + rootStack.edgeInsets.right
        let availableWidth = (visibleFrame?.width ?? .infinity) - horizontalMargins
        tabWidth.constant = min(Self.normalTabWidth, availableWidth)
        bannerWidth.constant = tabWidth.constant
        content.layoutSubtreeIfNeeded()

        // Keep fixed rows usable at their fitting width without widening the window.
        let tabRect = tabs.contentRect
        let normalPageWidth = Self.normalTabWidth - (tabs.bounds.width - tabRect.width)
        let minimumPageWidth = min(
            normalPageWidth, ceil(stack.fittingSize.width + 2 * Self.pagePadding))
        let documentWidth = max(scroll.contentSize.width, minimumPageWidth)
        scroll.hasHorizontalScroller = documentWidth > scroll.contentSize.width
        document.setFrameSize(NSSize(width: documentWidth, height: document.frame.height))
        document.layoutSubtreeIfNeeded()
        let documentHeight = ceil(stack.fittingSize.height + 2 * Self.pagePadding)
        document.setFrameSize(NSSize(width: documentWidth, height: documentHeight))

        let frame = window.frame
        let currentContentSize = window.contentRect(forFrameRect: frame).size
        let windowChrome = frame.height - currentContentSize.height
        let tabChrome = tabs.bounds.height - tabRect.height
        let fixedHeight =
            rootStack.fittingSize.height - tabHeight.constant + tabChrome + windowChrome
        var availableHeight = visibleFrame?.height ?? .infinity
        if sheetParent != nil, let visibleFrame {
            // AppKit grows attached sheets down from their parent's title bar.
            availableHeight = min(availableHeight, frame.maxY - visibleFrame.minY)
        }
        availableHeight -= fixedHeight
        tabHeight.constant = min(documentHeight, max(1, floor(availableHeight))) + tabChrome
        let fitting = rootStack.fittingSize
        let size = NSSize(width: ceil(fitting.width), height: ceil(fitting.height))
        if sheetParent != nil {
            if size != currentContentSize { window.setContentSize(size) }
        } else {
            // Grow down from the existing title bar, then keep the window on its display.
            let frameSize = window.frameRect(forContentRect: NSRect(origin: .zero, size: size)).size
            var origin = NSPoint(x: frame.minX, y: frame.maxY - frameSize.height)
            if let visibleFrame {
                origin.x = max(
                    visibleFrame.minX, min(origin.x, visibleFrame.maxX - frameSize.width))
                origin.y = max(
                    visibleFrame.minY, min(origin.y, visibleFrame.maxY - frameSize.height))
            }
            let fittedFrame = NSRect(origin: origin, size: frameSize)
            if fittedFrame != frame { window.setFrame(fittedFrame, display: true) }
        }
        content.layoutSubtreeIfNeeded()

        let leadingOffset = resetScroll ? 0 : max(0, offsetFromLeading)
        let topOffset = resetScroll ? 0 : max(0, offsetFromTop)
        let visibleLeft =
            rightToLeft
            ? document.bounds.maxX - scroll.contentSize.width - leadingOffset
            : document.bounds.minX + leadingOffset
        let visibleBottom = max(
            document.bounds.minY, document.bounds.maxY - topOffset - scroll.contentSize.height)
        let point = NSPoint(x: visibleLeft, y: visibleBottom)
        scroll.contentView.scroll(to: document.convert(point, to: scroll.contentView))
        scroll.reflectScrolledClipView(scroll.contentView)
    }

    private static let fourDigitFieldWidth: CGFloat = {
        let font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        let textWidth = ceil(("0000" as NSString).size(withAttributes: [.font: font]).width)
        return textWidth + 20
    }()

    private static let threeDigitFieldWidth: CGFloat = {
        let font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        let textWidth = ceil(("000" as NSString).size(withAttributes: [.font: font]).width)
        return textWidth + 20
    }()

    private static let textFieldWidth: CGFloat = {
        let font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
        let textWidth = ceil(
            ("MMMMMMMMMMMMMMMMMMMMMMMM" as NSString).size(withAttributes: [.font: font]).width)
        return textWidth + 20
    }()

    private static let numberFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.numberStyle = .decimal
        formatter.usesGroupingSeparator = false
        formatter.minimumFractionDigits = 0
        formatter.maximumFractionDigits = 6
        return formatter
    }()

}
