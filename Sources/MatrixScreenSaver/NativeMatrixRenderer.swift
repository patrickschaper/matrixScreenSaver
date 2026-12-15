import AppKit
import CoreText
import Foundation

/// Rain repertoires; film presets pair their original artwork with the matching bundled font.
enum RainGlyphSet: String, CaseIterable {
    /// Expanded Matrix Resurrections glyph artwork.
    case resurrections
    /// Original trilogy glyph artwork.
    case classic
    /// Existing configurable rain, stored under its original preference value.
    case custom = "default"

    /// Display label in the Rain options radio group.
    var title: String {
        switch self {
        case .resurrections: return "Resurrections"
        case .classic: return "Classic"
        case .custom: return "Custom"
        }
    }

    /// Bundled font resource name, also used as the rain cache's font identity.
    var fontName: String? {
        switch self {
        case .resurrections: return "Matrix-Resurrected"
        case .classic: return "Matrix-Code"
        case .custom: return nil
        }
    }

    /// Website atlas slots, including Classic's blank and repeated zero to preserve their probability.
    /// Mapping provenance is recorded in Resources/Fonts/README.md; glyph order.txt is only approximate.
    var scalars: [UnicodeScalar]? {
        switch self {
        case .resurrections:
            return (0xE900...0xE986).compactMap(UnicodeScalar.init)
        case .classic:
            return Array(
                "ホア3ウ セ¦:\"\u{E937}ミラリ╌ツテニハソ▪ー<>0|+*コシマムメモエヤキオカ7ケサスz152ヨタワ4ネヌナ98ヒ0".unicodeScalars)
        case .custom: return nil
        }
    }

    /// File-backed descriptors avoid globally registering or depending on installed font versions.
    static let fontDescriptors: [String: NSFontDescriptor] = {
        var fonts: [String: NSFontDescriptor] = [:]
        let bundle = Bundle(for: NativeMatrixRenderer.self)
        for preset in allCases {
            guard let name = preset.fontName,
                let url = bundle.url(
                    forResource: name, withExtension: "ttf", subdirectory: "Fonts"),
                let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL)
                    as? [CTFontDescriptor],
                let descriptor = descriptors.first
            else { continue }
            fonts[name] = descriptor as NSFontDescriptor
        }
        return fonts
    }()
}

final class NativeMatrixRenderer {
    struct Configuration: Equatable {
        var neoMessageSceneEnabled = true
        var neoMessageSpeedFactor = 1.0
        var cmdSceneEnabled = false
        /// Seconds to retain each command's output after exit.
        var cmdOutputHoldSeconds = 10.0
        var commands: [String] = []
        /// Runs every command in list order instead of choosing one per scene entry.
        var commandsRunInSequence = false
        /// Shuffles the full sequence deterministically for each shared scene seed.
        var commandsShuffleSequence = false
        var numberSceneEnabled = true
        var twinkleEnabled = true
        var diffuseEnabled = true
        var rainDensity = 1.0
        /// Live movement multiplier for falling rain streams.
        var rainFallSpeed = MatrixRendererLimits.defaultRainFallSpeed
        var rainRunForever = true
        var rainDurationSeconds = 300
        var frameRate = 25.0
        var errorRate = 1.0
        var characters = ""
        /// Installed font families used for the rain glyphs. Empty keeps the built-in glyphs and system font.
        var rainFonts: [String] = []
        /// Selects the base repertoire and any matching film font.
        var rainGlyphSet: RainGlyphSet = .custom
        var neoMessageName = ""
        var neoMessageLines: [String] = []
        /// When true the 10-second multi-screen sync delay is skipped so scenes
        /// start within one second of launch. Set for preview contexts where
        /// cross-display alignment is unnecessary.
        var skipSyncDelay = false

        /// Clamps runtime configuration values to the supported renderer ranges.
        func sanitized() -> Configuration {
            Configuration(
                neoMessageSceneEnabled: neoMessageSceneEnabled,
                neoMessageSpeedFactor: max(
                    neoMessageSpeedFactor, MatrixRendererLimits.minimumNeoMessageSpeedFactor),
                cmdSceneEnabled: cmdSceneEnabled,
                cmdOutputHoldSeconds: cmdOutputHoldSeconds.isFinite && cmdOutputHoldSeconds >= 0
                    ? cmdOutputHoldSeconds : 10,
                commands:
                    commands
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty },
                commandsRunInSequence: commandsRunInSequence,
                commandsShuffleSequence: commandsShuffleSequence,
                numberSceneEnabled: numberSceneEnabled,
                twinkleEnabled: twinkleEnabled,
                diffuseEnabled: diffuseEnabled,
                rainDensity: max(rainDensity, MatrixRendererLimits.minimumRainDensity),
                rainFallSpeed: MatrixRendererLimits.sanitizedRainFallSpeed(rainFallSpeed),
                rainRunForever: rainRunForever,
                rainDurationSeconds: max(rainDurationSeconds, 1),
                frameRate: min(
                    max(frameRate, MatrixRendererLimits.minimumFrameRate),
                    MatrixRendererLimits.maximumFrameRate),
                errorRate: max(errorRate, MatrixRendererLimits.minimumErrorRate),
                characters: characters,
                rainFonts: rainFonts,
                rainGlyphSet: rainGlyphSet,
                neoMessageName: neoMessageName.trimmingCharacters(in: .whitespacesAndNewlines),
                neoMessageLines: neoMessageLines.isEmpty
                    ? NeoMessageScene.lines(forName: neoMessageName) : neoMessageLines,
                skipSyncDelay: skipSyncDelay
            )
        }

        /// Whether the cmd capture scene should actually run this session. Enabling the
        /// scene with no commands configured would just flash through an empty capture
        /// with nothing to show, so an empty command list falls straight through to the
        /// trace program / rain instead.
        var shouldRunCmdScene: Bool {
            cmdSceneEnabled && !commands.isEmpty
        }
    }

    struct RenderCell: Equatable {
        var scalar: UnicodeScalar = Self.blankScalar
        var foregroundLevel: Int = 0
        var backgroundLevel: Int = 0
        var bold = false

        static let blankScalar = UnicodeScalar(" ")

        var hasForeground: Bool {
            scalar != Self.blankScalar && foregroundLevel > 0
        }

        var hasBackground: Bool {
            backgroundLevel > 0
        }

        var isVisible: Bool {
            hasForeground
        }

        var isRenderable: Bool {
            hasForeground || hasBackground
        }
    }

    private struct LayerCell {
        var scalar: UnicodeScalar = RenderCell.blankScalar
        var birth = 0
        var power = 0.0
        var decay = NativeMatrixRenderer.baseDecay
        var flags: UInt32 = 0
        var stage = 0.0
        var currentPower = 0.0

        var isBlank: Bool {
            scalar == RenderCell.blankScalar
        }
    }

    private struct RainThread {
        var x: Int
        var y: Int
        /// Accrued movement in legacy simulation steps, seeded with one interval for the first row.
        var movementBudget: Double
        /// The rounded, frame-rate-adjusted number of legacy steps required per row.
        let stepInterval: Double
        var power: Double
        var decay: Int
    }

    private enum Scene {
        case neoMessage
        case cmdCapture
        case numberIntro
        case rainForever
    }

    private struct Layer {
        /// Allows for roundoff from repeated fractional movement increments.
        private static let movementTolerance = 1e-9

        var columns = 0
        var rows = 0
        var content: [LayerCell] = []
        var threads: [RainThread] = []

        /// Resizes the layer storage to the active terminal grid.
        mutating func resize(columns: Int, rows: Int) {
            self.columns = columns
            self.rows = rows
            content = Array(repeating: LayerCell(), count: columns * rows)
            threads.removeAll(keepingCapacity: false)
        }

        /// Clears all layer content and active rain threads.
        mutating func clear() {
            content = Array(repeating: LayerCell(), count: columns * rows)
            threads.removeAll(keepingCapacity: false)
        }

        subscript(row: Int, column: Int) -> LayerCell {
            get { content[(row * columns) + column] }
            set { content[(row * columns) + column] = newValue }
        }

        /// Adds a newly spawned rain thread to the layer.
        mutating func addThread(_ thread: RainThread) {
            threads.append(thread)
        }

        /// Advances each rain thread and stamps glyphs into every row it reaches.
        /// - Parameters:
        ///   - now: Simulation step used as the new glyphs' birth time.
        ///   - fallSpeed: Movement to accrue for each existing thread this step.
        ///   - glyphProvider: Supplies a glyph for each stamped cell.
        mutating func stepThreads(now: Int, fallSpeed: Double, glyphProvider: () -> UnicodeScalar) {
            var writeIndex = 0
            var readIndex = 0
            while readIndex < threads.count {
                let thread = threads[readIndex]
                if thread.y >= 0 && thread.y < rows {
                    threads[writeIndex] = thread
                    writeIndex += 1
                }
                readIndex += 1
            }
            if writeIndex < threads.count {
                threads.removeLast(threads.count - writeIndex)
            }

            var index = 0
            while index < threads.count {
                if threads[index].y > 0 {
                    threads[index].movementBudget += fallSpeed
                }
                let stepInterval = threads[index].stepInterval
                while threads[index].y < rows
                    && threads[index].movementBudget + Self.movementTolerance >= stepInterval
                {
                    let x = threads[index].x
                    let y = threads[index].y
                    var cell = self[y, x]
                    cell.birth = now
                    cell.power = threads[index].power
                    cell.decay = threads[index].decay
                    cell.flags = 0
                    cell.scalar = glyphProvider()
                    self[y, x] = cell
                    threads[index].movementBudget =
                        max(0, threads[index].movementBudget - stepInterval)
                    threads[index].y += 1
                }
                index += 1
            }
        }

        /// Updates per-cell decay state and optional glyph corruption for the frame.
        mutating func resolveLevels(
            now: Int, errorRateModulo: Int, glyphProvider: () -> UnicodeScalar
        ) {
            guard columns > 0, rows > 0 else {
                return
            }

            var index = 0
            while index < content.count {
                guard !content[index].isBlank else {
                    index += 1
                    continue
                }

                let age = now - content[index].birth
                content[index].stage = 1.0 - (Double(age) / Double(content[index].decay))
                if content[index].stage < 0.0 {
                    content[index].scalar = RenderCell.blankScalar
                    index += 1
                    continue
                }

                content[index].currentPower = content[index].power * content[index].stage
                if errorRateModulo > 0 && Int.random(in: 0..<errorRateModulo) == 0 {
                    content[index].scalar = glyphProvider()
                }
                index += 1
            }
        }
    }

    private static let referenceFrameRate = 25.0
    private static let baseDecay = 100
    private static let defaultTwinkle = 0.2
    private static let baseSpeedTable = [2, 2, 2, 2, 3, 3, 6, 6, 6, 7, 7, 8, 8, 8]
    private static let baseErrorRateModulo = 20.0
    private static let numberIntroCursorBlinkPeriod: TimeInterval = 0.5  // matches NeoMessageScene
    private static let numberIntroCursorBlinkCount = 2  // 4 half-periods × 0.5 s ≈ 2 s
    private static let numberIntroTypingInterval: TimeInterval = 1.0 / 40.0
    private static let numberIntroBlackoutInterval: TimeInterval = 1.0
    private static let numberIntroBlackoutRounds = 10
    private static let numberIntroRowBlinkInterval: TimeInterval = 0.2
    private static let numberIntroRowBlinkCount = 3
    private static let numberIntroMargin = 2
    private static let maxBufferedSimulationSteps = 2.0
    private static let maxSimulationStepsPerTick = 2
    private static let disableBoldFlag: UInt32 = 0x1
    private static let blankRenderCell = RenderCell()
    /// Half-width katakana characters used by the built-in rain.
    private static let defaultKatakanaGlyphs = (0..<46).compactMap { UnicodeScalar(0xFF70 + $0) }

    private static let defaultGlyphPool: [UnicodeScalar] = {
        var glyphs = Array("0123456789".unicodeScalars)
        glyphs.append(contentsOf: defaultKatakanaGlyphs)
        glyphs.append(contentsOf: "<>*+.:=_|".unicodeScalars)
        // Printable ASCII for terminal text lines
        glyphs.append(contentsOf: (0x20..<0x7F).compactMap { UnicodeScalar($0) })
        // Block cursor used in number intro
        glyphs.append(UnicodeScalar(0x2588)!)
        return glyphs
    }()
    /// Glyph tables derived from the rain fonts the user selected.
    struct RainFontTables {
        /// Glyph keys per font, selected with equal probability across fonts.
        var pools: [[UnicodeScalar]] = []
        /// Font family each glyph key is drawn with.
        var fontByScalar: [UnicodeScalar: String] = [:]
        /// Private-use glyph key to the character drawn in its selected font.
        var sourceByScalar: [UnicodeScalar: UnicodeScalar] = [:]
        /// Upper bound on glyphs taken from one font, sampled evenly, to keep the glyph cache small.
        static let maximumGlyphsPerFont = 512
    }

    /// Samples a font's repertoire while retaining default or custom characters for macOS fallback.
    /// - Parameters:
    ///   - name: Installed font family or font name.
    ///   - characters: Custom rain characters; empty uses the font's BMP repertoire.
    /// - Returns: At most `maximumGlyphsPerFont` characters; missing glyphs are resolved at rasterization.
    static func glyphEntries(forFont name: String, characters: String = "") -> [UnicodeScalar] {
        guard let font = RainFontCatalog.font(named: name, size: 16) else { return [] }
        let cs = CTFontCopyCharacterSet(font) as CharacterSet
        let defaults = Set(defaultGlyphPool)
        var out = [UnicodeScalar]()
        let values =
            characters.isEmpty
            ? Array(UInt32(0x21)...UInt32(0xFFFF))
            : Array(Set(characters.unicodeScalars.map(\.value))).sorted()
        for v in values {
            guard let sc = UnicodeScalar(v),
                cs.contains(sc) || !characters.isEmpty || defaults.contains(sc),
                v != 0xA0, v != 0x2028, v != 0x2029, v != 0x2588,
                !CharacterSet.whitespacesAndNewlines.contains(sc),
                !CharacterSet.controlCharacters.contains(sc)
            else { continue }
            out.append(sc)
        }
        let limit = RainFontTables.maximumGlyphsPerFont
        guard out.count > limit else { return out }
        // Keep the default repertoire intact instead of sampling away characters that need fallback.
        let required = characters.isEmpty ? out.filter { defaults.contains($0) } : []
        let requiredSet = Set(required)
        let remaining = out.filter { !requiredSet.contains($0) }
        let count = limit - required.count
        let step = Double(remaining.count) / Double(count)
        return required + (0..<count).map { remaining[Int(Double($0) * step)] }
    }

    /// Builds the glyph tables for the selected rain fonts, skipping fonts that are not installed.
    /// - Parameters:
    ///   - fonts: Selected families, with duplicates ignored and at most eight used.
    ///   - characters: Optional repertoire for the Custom preset.
    ///   - glyphSet: Film presets supply their bundled repertoire regardless of custom characters.
    /// - Returns: Disjoint private-use keys for every font, including shared characters.
    static func makeRainTables(
        fonts: [String], characters: String = "", glyphSet: RainGlyphSet = .custom
    ) -> RainFontTables {
        var tables = RainFontTables()
        var seen = Set<String>()
        let names = fonts.filter { seen.insert($0).inserted }.prefix(8)
        let presetScalars = glyphSet.scalars
        for (fontIndex, name) in names.enumerated() {
            var pool = [UnicodeScalar]()
            let sources = presetScalars ?? glyphEntries(forFont: name, characters: characters)
            for (index, source) in sources.enumerated() {
                // Each font owns separate keys so shared glyphs cannot steal another font's weight.
                let key = UnicodeScalar(
                    0xF0000 + fontIndex * RainFontTables.maximumGlyphsPerFont + index)!
                pool.append(key)
                tables.fontByScalar[key] = name
                tables.sourceByScalar[key] = source
            }
            if !pool.isEmpty { tables.pools.append(pool) }
        }
        return tables
    }

    private static let palette = makePalette()

    /// Returns the glyph pool for the given characters string, deduplicating and falling back to the default pool when empty.
    private static func resolveGlyphPool(characters: String, fallback: [UnicodeScalar])
        -> [UnicodeScalar]
    {
        let trimmed = characters.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return fallback
        }
        var seen = Set<UnicodeScalar>()
        var pool = [UnicodeScalar]()
        for scalar in trimmed.unicodeScalars {
            guard !scalar.properties.isDiacritic,
                !CharacterSet.whitespacesAndNewlines.contains(scalar),
                !CharacterSet.controlCharacters.contains(scalar)
            else { continue }
            if seen.insert(scalar).inserted {
                pool.append(scalar)
            }
        }
        return pool.isEmpty ? fallback : pool
    }

    /// The content margin (in cells) used for the text row and columns in number/neo scenes.
    static var contentMargin: Int { numberIntroMargin }

    private(set) var columns = 0
    private(set) var rows = 0
    private(set) var levelColors = NativeMatrixRenderer.palette

    /// XORed into the rain RNG seed so each physical display gets independent
    /// rain animation while the scripted scenes (neo message, number intro)
    /// remain identical across displays.
    var seedOffset: UInt64 = 0

    /// When set, ``beginSceneSequence()`` uses this value instead of computing
    /// a start time from the current wall clock. The ``ScreenSyncCoordinator``
    /// sets this so every display begins its scene sequence at the exact same
    /// moment.
    var overrideSceneStartTime: TimeInterval?

    /// Stable scripted-content date supplied separately when a shared playback anchor was paused.
    var overrideSceneContentStartTime: TimeInterval?

    private var configuration = Configuration().sanitized()
    private var activeGlyphPool: [UnicodeScalar] = NativeMatrixRenderer.defaultGlyphPool
    /// Active rain characters in pool order, resolving private-use cache aliases for the options preview.
    var rainGlyphs: [UnicodeScalar] {
        activeGlyphPool.map { rainSourceByScalar[$0] ?? $0 }
    }

    /// When set, each rain glyph picks a selected font at random, then a glyph within it.
    private var activeMixPools: [[UnicodeScalar]]? = nil
    /// Glyph tables for the current `activeRainFonts`.
    private var rainTables = RainFontTables()
    /// Rain font families the glyph tables were built for.
    private(set) var activeRainFonts: [String] = []
    /// Font family to draw each rain glyph key with.
    private(set) var rainFontByScalar: [UnicodeScalar: String] = [:]
    /// Character actually drawn for aliased glyph keys.
    private(set) var rainSourceByScalar: [UnicodeScalar: UnicodeScalar] = [:]

    var supportedScalars: [UnicodeScalar] {
        let defaultSet = Set(Self.defaultGlyphPool)
        let extra = activeGlyphPool.filter { !defaultSet.contains($0) }
        return extra.isEmpty ? Self.defaultGlyphPool : Self.defaultGlyphPool + extra
    }

    private var neoScene = NeoMessageScene()
    private var cmdScene = CmdCaptureScene()
    /// Index of the command being revealed during sequential playback.
    private var commandIndex = 0
    /// The current command's cancellation handle; stopped renderers never own a capture.
    private var cmdCaptureTask: CmdCaptureTask?
    /// Results wait for an active frame so suspension cannot consume their display time.
    private var pendingCmdCaptureOutput: String?
    /// Last applied live snapshot; unchanged buffers do not rebuild the output rows.
    private var displayedCmdCaptureOutput: String?
    private let cmdCaptureQueue = DispatchQueue(label: "dev.patsch.MatrixScreenSaver.cmdCapture")
    private var layers = [Layer(), Layer(), Layer()]
    private var renderCells: [RenderCell] = []
    private var stagingRenderCells: [RenderCell] = []
    private var diffuseLevels: [Double] = []
    private var visibleCountByRow: [Int] = []
    private var dirtyRows: [Bool] = []
    private var dirtyRowCount = 0
    private var lastUpdateTime = Date.timeIntervalSinceReferenceDate
    private var pendingSimulationSteps = 0.0
    private var running = false
    private var now = 100
    private var frameIndex = 0
    private var activeScene: Scene = .numberIntro
    private var rainProducing = true
    private var restartRequested = false
    private var neoSceneDoneRequested = false
    private var cmdSceneDoneRequested = false
    private var numberSceneDoneRequested = false
    private enum NumberIntroPhase: Equatable {
        case cursorBlink, typingFirstLine, pauseAfterFirst, secondLine, pauseAfterSecond, rain
        case blinkCompletedRow(start: TimeInterval)
        case done
    }

    private struct NumberIntroSchedule {
        var typingText: String = ""
        var cursorBlinkEnd: TimeInterval = 1.8
        var charTimings: [TimeInterval] = []
        var typingEnd: TimeInterval = 3.8
        var pause1Duration: TimeInterval = 2.0
        var pause1End: TimeInterval = 5.8
        var pause2Duration: TimeInterval = 2.0
        var rainStart: TimeInterval = 7.8
        var blackoutRounds: [[Int]] = []
    }

    private var numberIntroPhase: NumberIntroPhase = .cursorBlink
    private var numberIntroCursorVisible = false
    /// Completed trace row shifts at the reference rate, independent of host FPS.
    private var numberIntroRainFrame = 0
    private var sceneStartTime: TimeInterval = 0  // 5-second-quantised anchor — shared across displays
    /// Immutable session date keeps scripted text identical when displays cross a phase barrier around a pause.
    private var sceneContentStartTime: TimeInterval = 0
    private var sceneSeed: UInt64 = 0  // seed derived from sceneStartTime
    private var numberSceneRNG: Xorshift64 = Xorshift64(seed: 1)
    private var rainRNG: Xorshift64 = Xorshift64(seed: 1)
    private var numberIntroAnchor: TimeInterval = 0
    private var numberIntroSchedule = NumberIntroSchedule()
    private var numberIntroBlackoutCount = 0
    private var numberIntroBlackedColumns = Set<Int>()
    private var rainStartTime: TimeInterval = 0  // wall-clock time when current rain phase began

    /// Allows wallpaper capture from any scene once it contains visible characters.
    var hasVisibleContent: Bool {
        running && visibleCountByRow.contains { $0 > 0 }
    }

    /// Returns the rendered cell content at the requested grid position.
    subscript(row: Int, column: Int) -> RenderCell {
        renderCells[(row * columns) + column]
    }

    /// Returns the number of visible cells currently present in a row.
    func visibleCount(in row: Int) -> Int {
        guard row >= 0, row < visibleCountByRow.count else {
            return 0
        }
        return visibleCountByRow[row]
    }

    /// Indicates whether a row changed in the most recent render pass.
    func isRowDirty(_ row: Int) -> Bool {
        guard row >= 0, row < dirtyRows.count else {
            return false
        }
        return dirtyRows[row]
    }

    /// Clears the dirty-row flags after the view has presented the current frame.
    func clearDirtyRows() {
        guard dirtyRowCount > 0 else {
            return
        }
        if let baseAddress = dirtyRows.withUnsafeMutableBufferPointer({ $0.baseAddress }) {
            baseAddress.update(repeating: false, count: dirtyRows.count)
        }
        dirtyRowCount = 0
    }

    /// Neo cursor drawn directly by both hosts, outside the frame buffer.
    var neoSceneCursor: (column: Int, visible: Bool)? {
        let state: NeoMessageRenderState
        if activeScene == .neoMessage, neoScene.phase != .done {
            state = neoScene.renderState
        } else {
            return nil
        }
        let m = Self.numberIntroMargin
        let textCount =
            state.currentLine.map { min(state.visibleCharCount, $0.unicodeScalars.count) } ?? 0
        return (column: m + textCount, visible: state.cursorVisible)
    }

    var preferredAnimationTimeInterval: TimeInterval {
        1.0 / max(configuration.frameRate, MatrixRendererLimits.minimumFrameRate)
    }

    /// Starts the renderer state for a new saver session.
    func start() {
        running = true
        restartRequested = false
        lastUpdateTime = Date.timeIntervalSinceReferenceDate
        pendingSimulationSteps = 0.0
        if columns > 0, rows > 0 {
            resetLayers()
            beginSceneSequence()
        }
    }

    /// Stops the renderer so no more simulation work is produced.
    func stop() {
        running = false
        cancelCmdCapture()
    }

    deinit {
        cmdCaptureTask?.cancel()
    }

    /// Invalidates both queued execution and results from the previous scene generation.
    private func cancelCmdCapture() {
        cmdCaptureTask?.cancel()
        cmdCaptureTask = nil
        pendingCmdCaptureOutput = nil
        displayedCmdCaptureOutput = nil
    }

    /// Excludes paused wall-clock time while retaining cells, random state, and scene progress.
    ///
    /// - Parameter duration: Shared suspension duration for all participating displays.
    func shiftTimeline(by duration: TimeInterval) {
        lastUpdateTime += duration
        sceneStartTime += duration
        numberIntroAnchor += duration
        rainStartTime += duration
        if let start = overrideSceneStartTime { overrideSceneStartTime = start + duration }
        neoScene.shiftTimeline(by: duration)
        cmdScene.shiftTimeline(by: duration)
    }

    /// Returns whether a restart has been requested (by `stepRainFrame()` when
    /// rain drains), then clears the flag. The View uses this to coordinate
    /// the restart across all displays via the ``ScreenSyncCoordinator``.
    func consumeRestartRequest() -> Bool {
        defer { restartRequested = false }
        return restartRequested
    }

    /// Returns whether the Neo scene has completed, then clears the flag.
    /// The View uses this to coordinate the scene transition across all displays
    /// via the ``ScreenSyncCoordinator``.
    func consumeNeoSceneDone() -> Bool {
        defer { neoSceneDoneRequested = false }
        return neoSceneDoneRequested
    }

    /// Returns whether the cmd capture scene has completed, then clears the flag.
    /// The View uses this to coordinate the scene transition across all displays
    /// via the ``ScreenSyncCoordinator``.
    func consumeCmdSceneDone() -> Bool {
        defer { cmdSceneDoneRequested = false }
        return cmdSceneDoneRequested
    }

    /// Returns whether the Number scene has completed, then clears the flag.
    /// The View uses this to coordinate the scene transition across all displays
    /// via the ``ScreenSyncCoordinator``.
    func consumeNumberSceneDone() -> Bool {
        defer { numberSceneDoneRequested = false }
        return numberSceneDoneRequested
    }

    /// Advances to the next scene in the sequence after a phase-advance barrier has resolved.
    /// The View calls this after coordinating with other displays via the ``ScreenSyncCoordinator``.
    func advanceToNextScene() {
        switch activeScene {
        case .neoMessage:
            transitionFromNeoMessage()
        case .cmdCapture:
            transitionFromCmdCapture()
        case .numberIntro:
            beginRainScene()
        case .rainForever:
            // Rain doesn't advance to another scene; it cycles via restart
            break
        }
    }

    /// Resizes the terminal grid and resets scene state to match it.
    func resize(to size: TerminalSize) {
        columns = max(size.columns, 1)
        rows = max(size.rows, 1)

        renderCells = Array(repeating: RenderCell(), count: columns * rows)
        stagingRenderCells = Array(repeating: RenderCell(), count: columns * rows)
        diffuseLevels = Array(repeating: 0.0, count: columns * rows)
        visibleCountByRow = Array(repeating: 0, count: rows)
        dirtyRows = Array(repeating: true, count: rows)
        dirtyRowCount = rows
        for index in layers.indices {
            layers[index].resize(columns: columns, rows: rows)
        }

        lastUpdateTime = Date.timeIntervalSinceReferenceDate
        pendingSimulationSteps = 0.0
        beginSceneSequence()
    }

    /// Applies an updated renderer configuration while preserving intent where possible.
    func updateConfiguration(_ configuration: Configuration) {
        let previousConfiguration = self.configuration
        let sanitizedConfiguration = configuration.sanitized()
        self.configuration = sanitizedConfiguration
        if !running {
            lastUpdateTime = Date.timeIntervalSinceReferenceDate
            pendingSimulationSteps = 0.0
        }

        let glyphsChanged =
            sanitizedConfiguration.rainFonts != previousConfiguration.rainFonts
            || sanitizedConfiguration.characters != previousConfiguration.characters
            || sanitizedConfiguration.rainGlyphSet != previousConfiguration.rainGlyphSet
        if glyphsChanged {
            activeRainFonts =
                sanitizedConfiguration.rainGlyphSet.fontName.map { [$0] }
                ?? sanitizedConfiguration.rainFonts
            rainTables = Self.makeRainTables(
                fonts: activeRainFonts,
                characters: sanitizedConfiguration.characters.trimmingCharacters(
                    in: .whitespacesAndNewlines),
                glyphSet: sanitizedConfiguration.rainGlyphSet)
            rainFontByScalar = rainTables.fontByScalar
            rainSourceByScalar = rainTables.sourceByScalar
        }
        let fontPoolUnion = rainTables.pools.flatMap { $0 }
        activeGlyphPool =
            fontPoolUnion.isEmpty
            ? Self.resolveGlyphPool(
                characters: sanitizedConfiguration.characters,
                fallback: Self.defaultGlyphPool
            ) : fontPoolUnion
        activeMixPools = rainTables.pools.count > 1 ? rainTables.pools : nil

        let shouldResetSceneSequence =
            columns > 0 && rows > 0
            && (previousConfiguration.neoMessageSceneEnabled
                != sanitizedConfiguration.neoMessageSceneEnabled
                || previousConfiguration.cmdSceneEnabled != sanitizedConfiguration.cmdSceneEnabled
                || previousConfiguration.cmdOutputHoldSeconds
                    != sanitizedConfiguration.cmdOutputHoldSeconds
                || previousConfiguration.commands != sanitizedConfiguration.commands
                || previousConfiguration.commandsRunInSequence
                    != sanitizedConfiguration.commandsRunInSequence
                || previousConfiguration.commandsShuffleSequence
                    != sanitizedConfiguration.commandsShuffleSequence
                || previousConfiguration.numberSceneEnabled
                    != sanitizedConfiguration.numberSceneEnabled
                || previousConfiguration.neoMessageLines != sanitizedConfiguration.neoMessageLines)

        if shouldResetSceneSequence || (!running && columns > 0 && rows > 0) {
            resetLayers()
            beginSceneSequence()
        } else if columns > 0, rows > 0, activeScene == .rainForever {
            if glyphsChanged {
                resetLayers()
            }
            constructRenderContent()
        }
        markAllRowsDirty()
    }

    /// Advances the renderer by the elapsed time and reports whether output changed.
    @discardableResult
    func advance() -> Bool {
        guard running, columns > 0, rows > 0 else {
            return false
        }

        let nowTime = Date.timeIntervalSinceReferenceDate
        let elapsed = nowTime - lastUpdateTime
        lastUpdateTime = nowTime

        pendingSimulationSteps += elapsed * configuration.frameRate
        pendingSimulationSteps = min(pendingSimulationSteps, Self.maxBufferedSimulationSteps)
        let availableSteps = Int(pendingSimulationSteps.rounded(.down))
        guard availableSteps > 0 else {
            return false
        }

        let steps = min(availableSteps, Self.maxSimulationStepsPerTick)
        pendingSimulationSteps -= Double(steps)

        for _ in 0..<steps {
            stepFrame()
        }
        return dirtyRowCount > 0
    }

    /// Dispatches the current frame tick to the active scene implementation.
    private func stepFrame() {
        switch activeScene {
        case .neoMessage:
            stepNeoMessageFrame()
        case .cmdCapture:
            stepCmdCaptureFrame()
        case .numberIntro:
            stepNumberIntroScene()
        case .rainForever:
            stepRainFrame()
        }
    }

    /// Initializes the rain scene state.
    private func beginRainScene(
        at wallClockTime: TimeInterval = Date.timeIntervalSinceReferenceDate
    ) {
        activeScene = .rainForever
        rainStartTime = wallClockTime
        rainProducing = true
    }

    /// Advances the continuous rain scene by one simulation step.
    private func stepRainFrame() {
        // Check if we need to stop producing new lines (wind-down)
        if !configuration.rainRunForever && rainProducing {
            let elapsedSeconds = Date.timeIntervalSinceReferenceDate - rainStartTime
            let durationSeconds = TimeInterval(configuration.rainDurationSeconds)
            if elapsedSeconds >= durationSeconds {
                rainProducing = false
            }
        }

        // Only spawn new lines if rain is actively producing
        if rainProducing && frameIndex % spawnModulo == 0 {
            addRandomThread()
        }
        frameIndex += 1
        now += 1

        // Lines continue falling and stamping regardless; only spawning is gated
        let fallSpeed = configuration.rainFallSpeed
        layers[0].stepThreads(now: now, fallSpeed: fallSpeed, glyphProvider: randomGlyph)
        layers[0].resolveLevels(
            now: now, errorRateModulo: errorRateModulo, glyphProvider: randomGlyph)

        layers[1].stepThreads(now: now, fallSpeed: fallSpeed, glyphProvider: randomGlyph)
        layers[1].resolveLevels(
            now: now, errorRateModulo: errorRateModulo, glyphProvider: randomGlyph)

        layers[2].stepThreads(now: now, fallSpeed: fallSpeed, glyphProvider: randomGlyph)
        layers[2].resolveLevels(
            now: now, errorRateModulo: errorRateModulo, glyphProvider: randomGlyph)

        constructRenderContent()

        // If winding down and all layers are empty, restart the scene sequence
        if !rainProducing && !configuration.rainRunForever {
            let allLayersEmpty = layers.allSatisfy { layer in
                layer.threads.isEmpty && layer.content.allSatisfy { $0.isBlank }
            }
            if allLayersEmpty && !restartRequested {
                if configuration.skipSyncDelay {
                    // Preview context: self-restart in place
                    resetLayers()
                    overrideSceneStartTime = nil
                    beginSceneSequence()
                } else {
                    // Engine context: hand off restart to View for coordinated timing
                    restartRequested = true
                }
            }
        }
    }

    // MARK: - Number intro scene

    /// Splits the content columns into ``numberIntroBlackoutRounds`` shuffled groups so the
    /// number-rain blackout finishes at the same time regardless of screen width.
    private func computeBlackoutRounds(rng: inout Xorshift64) -> [[Int]] {
        let margin = Self.numberIntroMargin
        let colStart = margin
        let colEnd = max(margin + 1, columns - margin)
        let contentColumns = colEnd - colStart
        let numRounds = Self.numberIntroBlackoutRounds
        let columnsPerRound =
            contentColumns > 0
            ? max(1, Int(ceil(Double(contentColumns) / Double(numRounds))))
            : 1
        var available = Array(colStart..<colEnd)
        var blackoutRounds: [[Int]] = []
        for _ in 0..<numRounds {
            let count = min(columnsPerRound, available.count)
            let chosen = count > 0 ? Array(available.shuffled(using: &rng).prefix(count)) : []
            blackoutRounds.append(chosen)
            let chosenSet = Set(chosen)
            available.removeAll { chosenSet.contains($0) }
        }
        return blackoutRounds
    }

    /// Initializes full trace content; custom playback supplies a fresh clock without changing shared content.
    /// - Parameter playbackAnchor: Trace playback start after custom output, or the original Neo-only anchor.
    private func initNumberIntroScene(playbackAnchor: TimeInterval? = nil) {
        numberSceneRNG = Xorshift64(seed: sceneSeed &+ 2)

        // Anchor: sceneStartTime + however long the Neo scene takes at the configured speed.
        // All displays use the same sceneStartTime and same seed → same anchor.
        let neoWallDuration: TimeInterval =
            configuration.neoMessageSceneEnabled
            ? neoScene.scheduledDuration
            : 0
        numberIntroAnchor = playbackAnchor ?? (sceneStartTime + neoWallDuration)

        let cursorBlinkEnd =
            Double(Self.numberIntroCursorBlinkCount * 2) * Self.numberIntroCursorBlinkPeriod

        let blinkEndDate = Date(
            timeIntervalSinceReferenceDate: sceneContentStartTime + neoWallDuration + cursorBlinkEnd
        )
        let formatter = DateFormatter()
        formatter.dateFormat = "MM-dd-yy"
        let dateString = formatter.string(from: blinkEndDate)
        formatter.dateFormat = "H:mm:ss"
        let timeString = formatter.string(from: blinkEndDate)
        let typingText = "Call trans opt: received. \(dateString) \(timeString) REC:Log>"

        let charTimings = Self.naturalTypingTimings(
            for: typingText,
            baseInterval: Self.numberIntroTypingInterval
                / max(configuration.neoMessageSpeedFactor, 1e-6),
            rng: &numberSceneRNG)
        let typingEnd = cursorBlinkEnd + (charTimings.last ?? 0)

        let pause1Duration = Double.random(in: 1...3, using: &numberSceneRNG)
        let pause1End = typingEnd + pause1Duration

        let pause2Duration = Double.random(in: 1...3, using: &numberSceneRNG)
        let rainStart = pause1End + pause2Duration

        let blackoutRounds = computeBlackoutRounds(rng: &numberSceneRNG)

        numberIntroSchedule = NumberIntroSchedule(
            typingText: typingText,
            cursorBlinkEnd: cursorBlinkEnd,
            charTimings: charTimings,
            typingEnd: typingEnd,
            pause1Duration: pause1Duration,
            pause1End: pause1End,
            pause2Duration: pause2Duration,
            rainStart: rainStart,
            blackoutRounds: blackoutRounds
        )

        numberIntroPhase = .cursorBlink
        numberIntroCursorVisible = true
        numberIntroRainFrame = 0
        numberIntroBlackoutCount = 0
        numberIntroBlackedColumns = []

        for i in renderCells.indices { renderCells[i] = Self.blankRenderCell }
        for i in visibleCountByRow.indices { visibleCountByRow[i] = 0 }
        setRow0(text: "", typedCount: 0, showCursor: true)
        markAllRowsDirty()
    }

    private func stepNumberIntroScene() {
        for _ in 0..<20 {
            guard activeScene == .numberIntro else { break }
            let previousPhase = numberIntroPhase
            let t = Date.timeIntervalSinceReferenceDate
            let sceneTime = t - numberIntroAnchor
            switch numberIntroPhase {
            case .cursorBlink: stepCursorBlink(sceneTime: sceneTime)
            case .typingFirstLine: stepTypingFirstLine(sceneTime: sceneTime)
            case .pauseAfterFirst: stepPauseAfterFirst(sceneTime: sceneTime)
            case .secondLine: commitSecondLine()
            case .pauseAfterSecond: stepPauseAfterSecond(sceneTime: sceneTime)
            case .rain: stepNumberRain(sceneTime: sceneTime)
            case .blinkCompletedRow(let start): stepCompletedRowBlink(elapsed: sceneTime - start)
            case .done: return
            }
            if numberIntroPhase == previousPhase { break }
        }
    }

    private func stepCursorBlink(sceneTime: TimeInterval) {
        let halfPeriod = Int(sceneTime / Self.numberIntroCursorBlinkPeriod)
        if halfPeriod >= Self.numberIntroCursorBlinkCount * 2 {
            numberIntroPhase = .typingFirstLine
            setRow0(text: "", typedCount: 0, showCursor: false)
            return
        }
        let visible = (halfPeriod % 2 == 0)
        if visible != numberIntroCursorVisible {
            numberIntroCursorVisible = visible
            setRow0(text: "", typedCount: 0, showCursor: visible)
        }
    }

    private func stepTypingFirstLine(sceneTime: TimeInterval) {
        let totalChars = numberIntroSchedule.charTimings.count
        let typingElapsed = sceneTime - numberIntroSchedule.cursorBlinkEnd
        let count = numberIntroSchedule.charTimings.prefix(while: { $0 <= typingElapsed }).count
        if count >= totalChars {
            numberIntroCursorVisible = true
            setRow0(text: numberIntroSchedule.typingText, typedCount: totalChars, showCursor: true)
            numberIntroPhase = .pauseAfterFirst
            return
        }
        let halfPeriod = Int(typingElapsed / Self.numberIntroCursorBlinkPeriod)
        setRow0(
            text: numberIntroSchedule.typingText, typedCount: count,
            showCursor: halfPeriod % 2 == 0)
    }

    private func stepPauseAfterFirst(sceneTime: TimeInterval) {
        let pauseElapsed = sceneTime - numberIntroSchedule.typingEnd
        let halfPeriod = Int(pauseElapsed / Self.numberIntroCursorBlinkPeriod)
        let visible = halfPeriod % 2 == 0
        if visible != numberIntroCursorVisible {
            numberIntroCursorVisible = visible
            setRow0(
                text: numberIntroSchedule.typingText,
                typedCount: numberIntroSchedule.charTimings.count,
                showCursor: visible)
        }
        if pauseElapsed >= numberIntroSchedule.pause1Duration {
            numberIntroPhase = .secondLine
        }
    }

    private func commitSecondLine() {
        let text = "Trace program: running"
        setRow0(text: text, typedCount: text.unicodeScalars.count, showCursor: false)
        numberIntroPhase = .pauseAfterSecond
    }

    private func stepPauseAfterSecond(sceneTime: TimeInterval) {
        let pauseElapsed = sceneTime - numberIntroSchedule.pause1End
        if pauseElapsed >= numberIntroSchedule.pause2Duration {
            fillNumberRain()
            numberIntroPhase = .rain
            numberIntroRainFrame = 0
        }
    }

    private func stepNumberRain(sceneTime: TimeInterval) {
        while numberIntroBlackoutCount < numberIntroSchedule.blackoutRounds.count {
            let expectedSceneTime =
                numberIntroSchedule.rainStart
                + Double(numberIntroBlackoutCount) * Self.numberIntroBlackoutInterval
            guard sceneTime >= expectedSceneTime else { break }
            blackoutColumns()
        }
        if numberIntroBlackoutCount == numberIntroSchedule.blackoutRounds.count {
            numberIntroPhase = .blinkCompletedRow(start: sceneTime)
            return
        }
        let expectedFrame = Int(
            max(0, sceneTime - numberIntroSchedule.rainStart) * Self.referenceFrameRate)
        // Higher host FPS must not accelerate whole-row scrolling or repeat unchanged frames.
        while numberIntroRainFrame < expectedFrame {
            scrollNumberRain()
            numberIntroRainFrame += 1
            self.now += 1
        }
    }

    /// Blinks the completed trace row before handing off to continuous rain.
    private func stepCompletedRowBlink(elapsed: TimeInterval) {
        let halfPeriod = Int(elapsed / Self.numberIntroRowBlinkInterval)
        let digitCount = numberIntroBlackedColumns.count
        let finished = halfPeriod >= Self.numberIntroRowBlinkCount * 2 || digitCount == 0
        let visible = !finished && halfPeriod.isMultiple(of: 2)
        let row = Self.numberIntroMargin
        if digitCount > 0, visible != (visibleCountByRow[row] > 0) {
            // Change only the intensity so every visible pulse uses the original digits.
            let level = visible ? max(levelColors.count / 2, 1) : 0
            for column in row..<(columns - row) {
                renderCells[row * columns + column].foregroundLevel = level
            }
            visibleCountByRow[row] = visible ? digitCount : 0
            markRowDirty(row)
        }

        guard finished else { return }
        numberIntroPhase = .done
        if configuration.skipSyncDelay {
            beginRainScene()
        } else {
            numberSceneDoneRequested = true
        }
    }

    /// Writes cursor / typed text into row 0 of the render grid.
    /// Writes cursor / typed text into the content area top-left (row m, col m).
    private func setRow0(text: String, typedCount: Int, showCursor: Bool) {
        let m = Self.numberIntroMargin
        let visibleText = String(String.UnicodeScalarView(text.unicodeScalars.prefix(typedCount)))
        setRow(
            m, text: visibleText,
            showCursor: showCursor && visibleText.unicodeScalars.count < columns - m * 2)
    }

    /// Writes a visible output row and optional block cursor within the content margins.
    private func setRow(_ row: Int, text: String, showCursor: Bool) {
        let m = Self.numberIntroMargin
        guard row >= 0, row < rows, columns > m * 2 else { return }
        let baseGreenLevel = max(levelColors.count / 2, 1)
        let scalars = Array(text.unicodeScalars)
        let offset = row * columns
        let colStart = m
        let colEnd = columns - m
        let textCount = min(scalars.count, colEnd - colStart)
        let cursorColumn = min(colStart + textCount, colEnd - 1)
        for col in colStart..<colEnd {
            let index = col - colStart
            var cell = Self.blankRenderCell
            if showCursor && col == cursorColumn {
                cell = RenderCell(
                    scalar: UnicodeScalar(0x2588)!, foregroundLevel: baseGreenLevel,
                    backgroundLevel: 0, bold: false)
            } else if index < textCount {
                cell = RenderCell(
                    scalar: scalars[index], foregroundLevel: baseGreenLevel,
                    backgroundLevel: 0, bold: false)
            }
            if renderCells[offset + col] != cell {
                renderCells[offset + col] = cell
                markRowDirty(row)
            }
        }
        visibleCountByRow[row] = max(textCount, showCursor ? cursorColumn - colStart + 1 : 0)
    }

    /// Instantly fills rows m+1..rows-m-1 with random numbers; row m stays empty.
    private func fillNumberRain() {
        let m = Self.numberIntroMargin
        guard rows > m * 2 + 1, columns > m * 2 else { return }
        let levelCount = max(levelColors.count, 1)
        let rowStart = m + 1
        let rowEnd = rows - m
        let colStart = m
        let colEnd = columns - m
        // ensure text row is blank
        let textOffset = m * columns
        for col in colStart..<colEnd { renderCells[textOffset + col] = Self.blankRenderCell }
        visibleCountByRow[m] = 0
        for row in rowStart..<rowEnd {
            let rowOffset = row * columns
            for col in colStart..<colEnd {
                renderCells[rowOffset + col] = RenderCell(
                    scalar: randomNumberGlyph(),
                    foregroundLevel: numberRainLevel(levelCount: levelCount),
                    backgroundLevel: 0, bold: false)
            }
            visibleCountByRow[row] = colEnd - colStart
        }
        markAllRowsDirty()
    }

    /// Shifts rows m+1..rows-m-1 down by one, fills the new row m+1; row m untouched.
    private func scrollNumberRain() {
        let m = Self.numberIntroMargin
        guard rows > m * 2 + 1, columns > m * 2 else { return }
        let levelCount = max(levelColors.count, 1)
        let rowStart = m + 1
        let rowEnd = rows - m
        let colStart = m
        let colEnd = columns - m
        for row in stride(from: rowEnd - 1, through: rowStart + 1, by: -1) {
            let dst = row * columns
            let src = (row - 1) * columns
            for col in colStart..<colEnd { renderCells[dst + col] = renderCells[src + col] }
            visibleCountByRow[row] = visibleCountByRow[row - 1]
            markRowDirty(row)
        }
        let newTopOffset = rowStart * columns
        for col in colStart..<colEnd {
            guard !numberIntroBlackedColumns.contains(col) else {
                renderCells[newTopOffset + col] = Self.blankRenderCell
                continue
            }
            renderCells[newTopOffset + col] = RenderCell(
                scalar: randomNumberGlyph(),
                foregroundLevel: numberRainLevel(levelCount: levelCount),
                backgroundLevel: 0, bold: false)
        }
        visibleCountByRow[rowStart] = colEnd - colStart - numberIntroBlackedColumns.count
        markRowDirty(rowStart)
    }

    /// Blacks out ~10 % of content columns: clears rows m+1..rowEnd, shows indicator at row m.
    private func blackoutColumns() {
        let chosen = numberIntroSchedule.blackoutRounds[numberIntroBlackoutCount]
        numberIntroBlackoutCount += 1
        let m = Self.numberIntroMargin
        guard rows > m * 2 + 1, columns > m * 2, !chosen.isEmpty else { return }
        let rowStart = m + 1
        let rowEnd = rows - m
        for row in m..<rowEnd { markRowDirty(row) }
        for row in rowStart..<rowEnd { visibleCountByRow[row] -= chosen.count }
        for col in chosen {
            for row in rowStart..<rowEnd { renderCells[row * columns + col] = Self.blankRenderCell }
            renderCells[m * columns + col] = RenderCell(
                scalar: randomNumberGlyph(),
                foregroundLevel: max(levelColors.count / 2, 1),
                backgroundLevel: 0, bold: false)
            numberIntroBlackedColumns.insert(col)
        }
        visibleCountByRow[m] = numberIntroBlackedColumns.count
    }

    /// Returns a random palette level with power clamped to 0.2–0.6.
    private func numberRainLevel(levelCount: Int) -> Int {
        if Double.random(in: 0...1, using: &rainRNG) < 0.001 { return levelCount - 1 }
        let power = Double.random(in: 0.2...0.6, using: &rainRNG)
        let fractional = interpolate(power, 0.6, Double(levelCount))
        return max(1, quantizedLevel(for: fractional, upperBound: levelCount - 1))
    }

    /// Decorrelates a seed via the splitmix64 finalizer, so seeds that are numerically
    /// close (e.g. derived from consecutive whole-second timestamps) still produce
    /// well-distributed ``Xorshift64`` output from their very first draw.
    static func mixSeed(_ x: UInt64) -> UInt64 {
        var z = x &+ 0x9E37_79B9_7F4A_7C15
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Returns cumulative character-appear times for natural-feeling typing.
    /// Adds random per-character variation, longer pauses at punctuation, and
    /// rare hesitations. All timings are in seconds.
    /// Computes per-character cumulative delays with natural variation for a typing sequence.
    /// Used by both the Neo message scene and the number intro scene.
    static func naturalTypingTimings(
        for text: String,
        baseInterval: TimeInterval,
        rng: inout Xorshift64
    ) -> [TimeInterval] {
        var timings: [TimeInterval] = []
        var t: TimeInterval = 0
        for ch in text {
            var delay = baseInterval * Double.random(in: 0.4...2.2, using: &rng)
            if ".,!?:>".contains(ch) {
                delay += baseInterval * Double.random(in: 1.0...3.5, using: &rng)
            } else if ch == " " {
                delay += baseInterval * Double.random(in: 0.3...1.2, using: &rng)
            }
            if Double.random(in: 0...1, using: &rng) < 0.04 {
                delay += Double.random(in: 0.12...0.35, using: &rng)
            }
            t += delay
            timings.append(t)
        }
        return timings
    }

    /// Advances the Neo message intro scene by one simulation step.
    private func stepNeoMessageFrame() {
        let previousCursorVisible = neoScene.renderState.cursorVisible
        neoScene.advance(now: Date.timeIntervalSinceReferenceDate)
        let state = neoScene.renderState
        // Never write the cursor to the frame buffer — the view draws it directly
        // via neoSceneCursor so it is guaranteed to appear in every phase.
        setRow0(
            text: state.currentLine ?? "", typedCount: state.visibleCharCount, showCursor: false)
        // Neo's cursor is composited outside the grid, but still needs a published frame.
        if state.cursorVisible != previousCursorVisible { markRowDirty(Self.numberIntroMargin) }
        if neoScene.phase == .done {
            if configuration.skipSyncDelay {
                // Preview context: self-transition immediately
                transitionFromNeoMessage()
            } else {
                // Engine context: signal completion and let View coordinate barrier
                neoSceneDoneRequested = true
            }
        }
    }

    /// Moves from the Neo message scene to the next scene in the sequence.
    private func transitionFromNeoMessage() {
        if configuration.shouldRunCmdScene {
            beginCmdCaptureScene()
        } else if configuration.numberSceneEnabled {
            activeScene = .numberIntro
            initNumberIntroScene()
        } else {
            beginRainScene()
            stepRainFrame()
        }
    }

    /// Starts full trace typing after custom messages clear, excluding capture runtime from its clock.
    private func transitionFromCmdCapture() {
        if configuration.numberSceneEnabled {
            activeScene = .numberIntro
            initNumberIntroScene(playbackAnchor: Date.timeIntervalSinceReferenceDate)
        } else {
            beginRainScene()
            stepRainFrame()
        }
    }

    private func beginCmdCaptureScene() {
        activeScene = .cmdCapture
        guard running else { return }
        cancelCmdCapture()
        for i in renderCells.indices { renderCells[i] = Self.blankRenderCell }
        for i in visibleCountByRow.indices { visibleCountByRow[i] = 0 }
        markAllRowsDirty()

        // Recreate the same selection/order on every display and command in this cycle.
        // sceneSeed only changes by a few seconds between consecutive launches, and
        // Xorshift64's first output is poorly mixed for numerically close seeds, so the
        // seed is passed through a splitmix64-style finalizer first to decorrelate it.
        var commandPickerRNG = Xorshift64(seed: Self.mixSeed(sceneSeed &+ 5))
        let commands =
            configuration.commandsShuffleSequence && configuration.commandsRunInSequence
            ? configuration.commands.shuffled(using: &commandPickerRNG) : configuration.commands
        let command =
            configuration.commandsRunInSequence
            ? commands[commandIndex]
            : commands.randomElement(using: &commandPickerRNG) ?? ""

        let playbackAnchor =
            commandIndex == 0
            ? sceneStartTime
                + (configuration.neoMessageSceneEnabled ? neoScene.scheduledDuration : 0)
            : Date.timeIntervalSinceReferenceDate
        cmdScene.reset(
            startTime: playbackAnchor, command: command,
            speedFactor: configuration.neoMessageSpeedFactor,
            seed: sceneSeed &+ UInt64(commandIndex) &+ 5,
            holdDuration: configuration.cmdOutputHoldSeconds,
            size: TerminalSize(
                columns: columns - Self.numberIntroMargin * 2,
                rows: rows - Self.numberIntroMargin * 2))
    }

    private func launchCmdCapture() {
        let task = CmdCaptureTask()
        cmdCaptureTask = task
        let command = cmdScene.command
        let size = TerminalSize(
            columns: max(columns - Self.numberIntroMargin * 2, 1),
            rows: max(rows - Self.numberIntroMargin * 2, 1))
        cmdCaptureQueue.async { [weak self] in
            let output = task.captureOutput(command: command, timeout: nil, size: size)
            DispatchQueue.main.async {
                guard let self, self.running, self.cmdCaptureTask === task else { return }
                self.pendingCmdCaptureOutput = output
            }
        }
    }

    /// Advances the cmd capture scene by one simulation step.
    private func stepCmdCaptureFrame() {
        let now = Date.timeIntervalSinceReferenceDate
        if let output = pendingCmdCaptureOutput {
            pendingCmdCaptureOutput = nil
            let m = Self.numberIntroMargin
            cmdScene.receiveCapture(
                output, maxLines: max(rows - m * 2, 1),
                maxColumns: max(columns - m * 2, 1), now: now)
        } else if let output = cmdCaptureTask?.outputSnapshot, output != displayedCmdCaptureOutput {
            displayedCmdCaptureOutput = output
            let m = Self.numberIntroMargin
            cmdScene.receiveCapture(
                output, maxLines: max(rows - m * 2, 1),
                maxColumns: max(columns - m * 2, 1), now: now, isComplete: false)
        }
        cmdScene.advance(now: now)
        if cmdScene.phase == .launching && cmdCaptureTask == nil { launchCmdCapture() }
        let state = cmdScene.renderState
        let m = Self.numberIntroMargin
        for row in m..<max(m, rows - m) {
            let index = row - m
            let line = index < state.lines.count ? state.lines[index] : ""
            let commandIsTyping = cmdScene.phase == .typingCommand || cmdScene.phase == .launching
            setRow(
                row, text: line,
                showCursor: state.cursorVisible && index == state.lines.count - 1
                    && (!commandIsTyping || line.unicodeScalars.count < columns - m * 2))
        }
        if cmdScene.phase == .done {
            if configuration.commandsRunInSequence
                && commandIndex + 1 < configuration.commands.count
            {
                commandIndex += 1
                beginCmdCaptureScene()
                return
            }
            if configuration.skipSyncDelay {
                transitionFromCmdCapture()
            } else {
                cmdSceneDoneRequested = true
            }
        }
    }

    /// Chooses and initializes the first scene for the current session.
    private func beginSceneSequence() {
        cancelCmdCapture()
        commandIndex = 0
        neoSceneDoneRequested = false
        cmdSceneDoneRequested = false
        numberSceneDoneRequested = false
        now = 100
        frameIndex = 0

        // When the ScreenSyncCoordinator provides a shared start time use it
        // directly so every display begins at the exact same moment. Otherwise
        // fall back to the legacy heuristics: skip the delay in preview contexts,
        // or quantise to a 10-second window in ScreenSaverEngine.
        let nowTime = Date.timeIntervalSinceReferenceDate
        if let override = overrideSceneStartTime {
            sceneStartTime = override
        } else if configuration.skipSyncDelay {
            sceneStartTime = nowTime + 1.0
        } else {
            let syncWindow: TimeInterval = 10.0
            sceneStartTime = floor(nowTime / syncWindow) * syncWindow + syncWindow
        }
        sceneContentStartTime = overrideSceneContentStartTime ?? sceneStartTime
        sceneSeed = UInt64(bitPattern: Int64(sceneContentStartTime))
        rainRNG = Xorshift64(seed: sceneSeed &+ 3 &+ seedOffset)

        guard columns > 0, rows > 0 else {
            if configuration.neoMessageSceneEnabled {
                activeScene = .neoMessage
            } else if configuration.shouldRunCmdScene {
                activeScene = .cmdCapture
            } else if configuration.numberSceneEnabled {
                activeScene = .numberIntro
            } else {
                activeScene = .rainForever
            }
            return
        }

        if configuration.neoMessageSceneEnabled {
            activeScene = .neoMessage
            neoScene.reset(
                startTime: sceneStartTime, seed: sceneSeed &+ 1,
                lines: configuration.neoMessageLines,
                speedFactor: configuration.neoMessageSpeedFactor)
            for i in renderCells.indices { renderCells[i] = Self.blankRenderCell }
            for i in visibleCountByRow.indices { visibleCountByRow[i] = 0 }
            markAllRowsDirty()
        } else if configuration.shouldRunCmdScene {
            beginCmdCaptureScene()
        } else if configuration.numberSceneEnabled {
            activeScene = .numberIntro
            initNumberIntroScene()
        } else {
            let nowTime = Date.timeIntervalSinceReferenceDate
            beginRainScene(at: nowTime)
            stepRainFrame()
        }
    }

    /// Clears all render layers back to a blank state.
    private func resetLayers() {
        for index in layers.indices {
            layers[index].clear()
        }
    }

    private var spawnModulo: Int {
        let density = max(configuration.rainDensity, MatrixRendererLimits.minimumRainDensity)
        let baseSpawnModulo = (150.0 / density) / Double(max(columns, 1))
        return max(1, Int(ceil(baseSpawnModulo * frameRateScale)))
    }

    /// Spawns a new falling thread on one of the renderer layers.
    private func addRandomThread() {
        let baseSpeed = Self.baseSpeedTable.randomElement(using: &rainRNG) ?? 6
        let stepInterval = max(1, (Double(baseSpeed) * frameRateScale).rounded())
        let thread = RainThread(
            x: Int.random(in: 0..<columns, using: &rainRNG),
            y: 0,
            movementBudget: stepInterval,
            stepInterval: stepInterval,
            power: 2.0 / Double(baseSpeed),
            decay: decay
        )
        let layerIndex = baseSpeed < 3 ? 0 : baseSpeed < 5 ? 1 : 2
        layers[layerIndex].addThread(thread)
    }

    /// Rebuilds the composed render grid from the three simulation layers.
    private func constructRenderContent() {
        let cellCount = columns * rows
        if renderCells.count != cellCount {
            renderCells = Array(repeating: Self.blankRenderCell, count: cellCount)
        }
        if stagingRenderCells.count != cellCount {
            stagingRenderCells = Array(repeating: Self.blankRenderCell, count: cellCount)
        }
        if diffuseLevels.count != cellCount {
            diffuseLevels = Array(repeating: 0.0, count: cellCount)
        }
        if visibleCountByRow.count != rows {
            visibleCountByRow = Array(repeating: 0, count: rows)
        }
        prepareDirtyRows()

        let layer0 = layers[0].content
        let layer1 = layers[1].content
        let layer2 = layers[2].content
        let levelCount = levelColors.count
        let diffuseEnabled = configuration.diffuseEnabled
        if diffuseEnabled,
            let baseAddress = diffuseLevels.withUnsafeMutableBufferPointer({ $0.baseAddress })
        {
            baseAddress.update(repeating: 0.0, count: diffuseLevels.count)
        }

        var row = 0
        while row < rows {
            let rowOffset = row * columns
            var renderableCount = 0
            var column = 0
            while column < columns {
                let index = rowOffset + column
                var sourceCell: LayerCell?
                var currentPower = 0.0

                let cell0 = layer0[index]
                if !cell0.isBlank {
                    sourceCell = cell0
                    currentPower = cell0.currentPower
                }

                let cell1 = layer1[index]
                if !cell1.isBlank {
                    if sourceCell == nil {
                        sourceCell = cell1
                    }
                    if cell1.currentPower > currentPower {
                        currentPower = cell1.currentPower
                    }
                }

                let cell2 = layer2[index]
                if !cell2.isBlank {
                    if sourceCell == nil {
                        sourceCell = cell2
                    }
                    if cell2.currentPower > currentPower {
                        currentPower = cell2.currentPower
                    }
                }

                guard let sourceCell else {
                    stagingRenderCells[index] = Self.blankRenderCell
                    column += 1
                    continue
                }

                var adjustedPower = currentPower
                if twinkleAmount > 0 {
                    adjustedPower -=
                        hypot(adjustedPower * twinkleAmount, 0.1) * Double.random(in: 0...1)
                }
                if adjustedPower < 0 {
                    adjustedPower = 0
                }

                let fractionalLevel = interpolate(adjustedPower, 0.6, Double(levelCount))
                let level = quantizedLevel(for: fractionalLevel, upperBound: levelCount - 1)

                guard level > 0 else {
                    stagingRenderCells[index] = Self.blankRenderCell
                    column += 1
                    continue
                }

                stagingRenderCells[index] = RenderCell(
                    scalar: sourceCell.scalar,
                    foregroundLevel: level,
                    backgroundLevel: 0,
                    bold: (sourceCell.flags & Self.disableBoldFlag) == 0 && sourceCell.stage > 0.5
                )
                renderableCount += 1

                if diffuseEnabled {
                    accumulateDiffuse(
                        into: &diffuseLevels, row: row, column: column, level: level,
                        levelCount: levelCount)
                }
                column += 1
            }
            visibleCountByRow[row] = renderableCount
            row += 1
        }

        if diffuseEnabled {
            applyDiffuseLevels(into: &stagingRenderCells, levelCount: levelCount)
        }

        row = 0
        while row < rows {
            let rowOffset = row * columns
            var rowDirty = false
            var column = 0
            while column < columns {
                let index = rowOffset + column
                let nextCell = stagingRenderCells[index]
                if renderCells[index] != nextCell {
                    renderCells[index] = nextCell
                    rowDirty = true
                }
                column += 1
            }
            if rowDirty {
                markRowDirty(row)
            }
            row += 1
        }
    }

    /// Returns a random glyph from the supported rain character pool.
    private func randomGlyph() -> UnicodeScalar {
        if let pools = activeMixPools,
            let pool = pools.randomElement(using: &rainRNG),
            let glyph = pool.randomElement(using: &rainRNG)
        {
            return glyph
        }
        return activeGlyphPool.randomElement(using: &rainRNG) ?? UnicodeScalar("0")
    }

    /// Returns a random ASCII numeral for the startup number scene.
    private func randomNumberGlyph() -> UnicodeScalar {
        UnicodeScalar(48 + Int.random(in: 0..<10, using: &rainRNG)) ?? UnicodeScalar("0")
    }

    private var frameRateScale: Double {
        configuration.frameRate / Self.referenceFrameRate
    }

    private var decay: Int {
        max(1, Int((Double(Self.baseDecay) * frameRateScale).rounded()))
    }

    private var errorRateModulo: Int {
        guard configuration.errorRate > 0 else {
            return 0
        }
        return max(
            1, Int((Self.baseErrorRateModulo * frameRateScale / configuration.errorRate).rounded()))
    }

    private var twinkleAmount: Double {
        configuration.twinkleEnabled ? Self.defaultTwinkle : 0.0
    }

    /// Accumulates diffuse glow contributions around a rendered foreground cell.
    private func accumulateDiffuse(
        into diffuseLevels: inout [Double], row: Int, column: Int, level: Int, levelCount: Int
    ) {
        guard levelCount > 1 else {
            return
        }

        let twinklePower = Double(level) / Double(levelCount - 1)
        let p0 = (1.0 / 0.22) * twinklePower
        let p1 = (1.0 / 0.25) * (twinklePower - 0.2)
        let p2 = (1.0 / 0.35) * (twinklePower - 0.45)

        addDiffuse(into: &diffuseLevels, row: row, column: column, value: p0)
        addDiffuse(into: &diffuseLevels, row: row, column: column - 1, value: p1)
        addDiffuse(into: &diffuseLevels, row: row, column: column + 1, value: p1)
        addDiffuse(into: &diffuseLevels, row: row - 1, column: column, value: p1)
        addDiffuse(into: &diffuseLevels, row: row + 1, column: column, value: p1)
        addDiffuse(into: &diffuseLevels, row: row - 1, column: column - 1, value: p2)
        addDiffuse(into: &diffuseLevels, row: row - 1, column: column + 1, value: p2)
        addDiffuse(into: &diffuseLevels, row: row + 1, column: column - 1, value: p2)
        addDiffuse(into: &diffuseLevels, row: row + 1, column: column + 1, value: p2)
    }

    /// Adds a single diffuse contribution to a valid neighboring cell.
    private func addDiffuse(
        into diffuseLevels: inout [Double], row: Int, column: Int, value: Double
    ) {
        guard row >= 0, row < rows, column >= 0, column < columns, value > 0 else {
            return
        }
        diffuseLevels[(row * columns) + column] += value
    }

    /// Converts accumulated diffuse values into background color levels.
    private func applyDiffuseLevels(into renderCells: inout [RenderCell], levelCount: Int) {
        guard levelCount > 1 else {
            return
        }

        let upperBound = levelCount - 1
        var index = 0
        while index < diffuseLevels.count {
            let diffuse = min(0.08 * diffuseLevels[index], 0.55)
            let backgroundLevel = min(max(Int(floor(Double(upperBound) * diffuse)), 0), upperBound)
            if backgroundLevel > 0, !renderCells[index].hasForeground {
                visibleCountByRow[index / columns] += 1
            }
            renderCells[index].backgroundLevel = backgroundLevel
            index += 1
        }
    }

    /// Resets all dirty-row bookkeeping before a new render pass.
    private func prepareDirtyRows() {
        if dirtyRows.count != rows {
            dirtyRows = Array(repeating: false, count: rows)
        } else if let baseAddress = dirtyRows.withUnsafeMutableBufferPointer({ $0.baseAddress }) {
            baseAddress.update(repeating: false, count: dirtyRows.count)
        }
        dirtyRowCount = 0
    }

    /// Marks a row as dirty if it changed during rendering.
    private func markRowDirty(_ row: Int) {
        guard row >= 0, row < rows, !dirtyRows[row] else {
            return
        }
        dirtyRows[row] = true
        dirtyRowCount += 1
    }

    /// Marks the entire grid dirty, usually after a full scene reset.
    private func markAllRowsDirty() {
        if dirtyRows.count != rows {
            dirtyRows = Array(repeating: true, count: rows)
        } else if let baseAddress = dirtyRows.withUnsafeMutableBufferPointer({ $0.baseAddress }) {
            baseAddress.update(repeating: true, count: dirtyRows.count)
        }
        dirtyRowCount = rows
    }

    /// Quantizes a fractional brightness value into a palette level.
    private func quantizedLevel(for fractionalLevel: Double, upperBound: Int) -> Int {
        let clampedLevel = max(0.0, fractionalLevel)
        let quantizedLevel: Int

        if configuration.twinkleEnabled {
            var level = Int(floor(clampedLevel))
            if Double.random(in: 0...1) < clampedLevel - Double(level) {
                level += 1
            }
            quantizedLevel = level
        } else {
            // Match upstream cxxmatrix: twinkle-off uses stable floor quantization.
            quantizedLevel = Int(floor(clampedLevel))
        }

        return min(max(quantizedLevel, 0), upperBound)
    }

    /// Linearly interpolates a value into the supplied output range.
    private func interpolate(_ value: Double, _ lower: Double, _ upper: Double) -> Double {
        lower + (upper - lower) * value
    }

    /// Converts normalized RGB values into an xterm-256 palette index.
    private static func color2index(_ red: Double, _ green: Double, _ blue: Double, levels: Int)
        -> Int
    {
        let r = Int(round(red * Double(levels - 1)))
        let g = Int(round(green * Double(levels - 1)))
        let b = Int(round(blue * Double(levels - 1)))
        return 16 + (r * levels + g) * levels + b
    }

    /// Converts an xterm-256 palette index back into an RGB color.
    private static func index2color(_ index: Int) -> TerminalColor {
        let r: Int
        let g: Int
        let b: Int

        if index < 16 {
            let maxValue = index < 8 ? 0x80 : 0xFF
            r = maxValue * (index & 1)
            g = maxValue * ((index / 2) & 1)
            b = maxValue * ((index / 4) & 1)
        } else if index < 232 {
            let adjusted = index - 16
            var rr = adjusted / 36
            var gg = (adjusted / 6) % 6
            var bb = adjusted % 6
            if rr != 0 { rr = rr * 40 + 55 }
            if gg != 0 { gg = gg * 40 + 55 }
            if bb != 0 { bb = bb * 40 + 55 }
            r = rr
            g = gg
            b = bb
        } else {
            let gray = 8 + 10 * (index - 232)
            r = gray
            g = gray
            b = gray
        }

        return TerminalColor(red: UInt8(r), green: UInt8(g), blue: UInt8(b))
    }

    /// Builds the green palette used for foreground and diffuse rendering levels.
    ///
    /// The xterm-256 color cube has no green values between 0 and 95, so two
    /// extra dark steps (≈32 and ≈63) are inserted directly after black to
    /// bridge that gap and provide a smoother fade trail at the dim end.
    private static func makePalette() -> [TerminalColor] {
        let base = index2color(47)

        let offset = 35
        let modulo = 40
        let levels = 6
        let colorCount = 256
        let edge = Double(levels - 1)

        let red = (Int(base.red) - offset) / modulo
        let green = (Int(base.green) - offset) / modulo
        let blue = (Int(base.blue) - offset) / modulo
        let maximum = max(red, green, blue)
        let minimum = min(red, green, blue)

        var indices: [Int] = []
        if maximum != minimum {
            for level in 0..<levels {
                let fraction = Double(level) / edge
                let r = (Double(red) / edge) * fraction
                let g = (Double(green) / edge) * fraction
                let b = (Double(blue) / edge) * fraction
                indices.append(color2index(r, g, b, levels: levels))
            }

            if minimum + 1 < levels {
                // The xterm cube quantizes each channel to 6 steps (0, 95, 135,
                // 175, 215, 255). A 0.95 cap still rounds back up to 255, so the
                // highlight must stay below 0.9 to avoid pure white.
                let highlightCap = 0.89
                for level in (minimum + 1)..<levels {
                    let remaining = Double(levels - 1 - level)
                    let denominator = Double(levels - 1 - minimum)
                    let r =
                        highlightCap - (highlightCap - Double(red) / edge)
                        * (remaining / denominator)
                    let g = 1.0 - (1.0 - Double(green) / edge) * (remaining / denominator)
                    let b =
                        highlightCap - (highlightCap - Double(blue) / edge)
                        * (remaining / denominator)
                    indices.append(color2index(r, g, b, levels: levels))
                }
            }
        } else {
            let grayStart = 16 + levels * levels * levels
            indices.append(16)
            for level in grayStart..<colorCount {
                indices.append(level)
            }
            indices.append(grayStart - 1)
        }

        var result = indices.map(index2color)
        // Insert two darker steps between black (index 0) and the first xterm
        // dim green (≈95), dividing the gap into thirds for a gradual fade-in.
        result.insert(TerminalColor(red: 0, green: 63, blue: 0), at: 1)
        result.insert(TerminalColor(red: 0, green: 32, blue: 0), at: 1)
        return result
    }
}

/// Lists installed font families and resolves them for rain rendering.
enum RainFontCatalog {
    /// File-backed families omitted by the system's selectable-font enumeration.
    private static var hiddenFonts: [String: NSFontDescriptor] = [:]
    /// Modification dates avoid reparsing font files on every menu click.
    private static var fontFileInventory: [URL: Date]?

    /// Discovers font metadata in the standard system, local, network, and user font folders.
    private static func refreshHiddenFonts() {
        let manager = FileManager.default
        let roots = manager.urls(for: .libraryDirectory, in: .allDomainsMask).map {
            $0.appendingPathComponent("Fonts")
        }
        let keys: [URLResourceKey] = [.isRegularFileKey, .contentModificationDateKey]
        var inventory: [URL: Date] = [:]
        for root in roots {
            guard
                let files = manager.enumerator(
                    at: root, includingPropertiesForKeys: keys, options: [.skipsPackageDescendants])
            else { continue }
            for case let url as URL in files {
                guard
                    ["ttf", "otf", "ttc", "otc", "dfont", "suit"].contains(
                        url.pathExtension.lowercased()),
                    let values = try? url.resourceValues(forKeys: Set(keys)),
                    values.isRegularFile == true
                else { continue }
                inventory[url] = values.contentModificationDate ?? .distantPast
            }
        }
        guard inventory != fontFileInventory else { return }
        let publicFamilies = Set(NSFontManager.shared.availableFontFamilies)
        var discovered: [String: NSFontDescriptor] = [:]
        for url in inventory.keys.sorted(by: { $0.path < $1.path }) {
            guard
                let descriptors = CTFontManagerCreateFontDescriptorsFromURL(url as CFURL)
                    as? [CTFontDescriptor]
            else { continue }
            for descriptor in descriptors {
                guard
                    let family = CTFontDescriptorCopyAttribute(
                        descriptor, kCTFontFamilyNameAttribute) as? String,
                    !publicFamilies.contains(family)
                else { continue }
                let candidate = descriptor as NSFontDescriptor
                if let current = discovered[family],
                    fontStyleScore(current) <= fontStyleScore(candidate)
                {
                    continue
                }
                discovered[family] = candidate
            }
        }
        hiddenFonts = discovered
        fontFileInventory = inventory
    }

    /// Prefers upright faces with weight nearest regular when a file contains multiple styles.
    /// - Parameter descriptor: File-backed face to rank.
    /// - Returns: A lower score for a more neutral style.
    private static func fontStyleScore(_ descriptor: NSFontDescriptor) -> Double {
        let traits = descriptor.object(forKey: .traits) as? [NSFontDescriptor.TraitKey: Any]
        let weight = (traits?[.weight] as? NSNumber)?.doubleValue ?? 0
        return abs(weight) + (descriptor.symbolicTraits.contains(.italic) ? 10 : 0)
    }

    /// Resolves a family, PostScript or full font name to a font.
    static func font(named name: String, size: CGFloat) -> NSFont? {
        if let descriptor = RainGlyphSet.fontDescriptors[name] {
            return NSFont(descriptor: descriptor, size: size)
        }
        if fontFileInventory == nil { refreshHiddenFonts() }
        if let descriptor = hiddenFonts[name] {
            // A descriptor retains the file URL; resolving a hidden name alone may substitute Times.
            return NSFont(descriptor: descriptor, size: size)
        }
        return NSFont(name: name, size: size)
            ?? NSFontManager.shared.font(withFamily: name, traits: [], weight: 5, size: size)
    }

    /// Lists installed font families, retaining selected names for deselection.
    /// - Parameter alwaysInclude: Selected families to keep available for deselection.
    /// - Returns: Unique family names in localized alphabetical order.
    static func families(alwaysInclude: [String]) -> [String] {
        refreshHiddenFonts()
        let all = Set(NSFontManager.shared.availableFontFamilies).union(hiddenFonts.keys)
        var names = all
        names.formUnion(alwaysInclude)
        return names.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending }
    }
}
