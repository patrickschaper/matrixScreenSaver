import AppKit
import ObjectiveC
import ScreenSaver

/// Verifies that a native control persists independently of the dismissal button.
private func liveOptionsTests() {
    var options = MatrixScreenSaverOptions()
    options.characterWidth = 19
    options.characterHeight = 35
    options.frameRate = 25.123456789
    var updates: [MatrixScreenSaverOptions] = []
    let controller = MatrixScreenSaverOptionsSheetController { updates.append($0) }
    controller.prepare(using: options)
    let window = controller.configureSheet()
    window.orderFront(nil)
    check(updates.isEmpty, "opening Options leaves saved settings alone")
    let controls = buttons(in: window.contentView!)
    controls.first { $0.title == "Twinkling effect" }?.performClick(nil)
    options.twinkleEnabled = false
    check(updates == [options], "a checkbox applies immediately without rounding other settings")
    let afterCheckbox = options
    let scanLines: NSSlider = stored("scanLinesSlider", in: controller)!
    let scanLabel: NSTextField = stored("scanLinesValueLabel", in: controller)!
    let size: NSSlider = stored("characterSizeSlider", in: controller)!
    let sizeLabel: NSTextField = stored("characterSizeValueLabel", in: controller)!
    moveOptionsSlider(scanLines, to: 42)
    moveOptionsSlider(scanLines, to: 61)
    moveOptionsSlider(size, to: 9)
    moveOptionsSlider(size, to: 10)
    moveOptionsSlider(size, to: 10)
    options.scanLinesIntensity = 0.61
    options.characterWidth = 18
    options.characterHeight = 34
    check(
        scanLines.isContinuous && size.isContinuous && scanLabel.stringValue == "61%"
            && sizeLabel.stringValue == "18×34" && updates == [afterCheckbox],
        "slider labels update immediately without applying intermediate values")
    check(
        eventually { updates.count >= 2 } && updates == [afterCheckbox, options],
        "one settled update contains both final slider values")
    controls.first { $0.title == "Restore Defaults" }?.performClick(nil)
    check(
        updates.count == 3 && updates.last == MatrixScreenSaverOptions(),
        "Restore Defaults writes the complete settings once")
    let ok = controls.first { $0.title == "OK" }
    check(
        ok != nil && window.defaultButtonCell === ok?.cell
            && !controls.contains { ["Apply", "Save", "Cancel"].contains($0.title) },
        "Options has a single default dismissal button")
    ok?.performClick(nil)
    check(!window.isVisible && updates.count == 3, "OK only closes; it does not apply again")
    window.orderOut(nil)

    let parent = NSWindow(
        contentRect: window.frame, styleMask: [.titled], backing: .buffered, defer: false)
    parent.isReleasedWhenClosed = false
    parent.center()
    parent.orderFront(nil)
    defer { parent.close() }
    let sheetController = MatrixScreenSaverOptionsSheetController { updates.append($0) }
    sheetController.prepare(using: options)
    let sheet = sheetController.configureSheet()
    var result: NSApplication.ModalResponse?
    parent.beginSheet(sheet) { result = $0 }
    let sheetTabs = descendants(of: sheet.contentView!).compactMap { $0 as? NSTabView }.first!
    let initialHeight = sheet.frame.height
    let parentFrame = parent.frame
    sheetTabs.selectTabViewItem(at: 2)
    let rainHeight = sheet.frame.height
    let rainViewport = sheetTabs.selectedTabViewItem?.view as? NSScrollView
    let rainScrolls =
        rainViewport.map { $0.contentSize.height < ($0.documentView?.bounds.height ?? 0) }
        == true
    sheetTabs.selectTabViewItem(at: 0)
    check(
        (rainHeight > initialHeight || rainHeight == initialHeight && rainScrolls)
            && sheet.frame.height == initialHeight
            && parent.attachedSheet === sheet && sheet.sheetParent === parent
            && parent.frame == parentFrame && abs(sheet.frame.midX - parent.frame.midX) <= 1,
        "choosing Rain grows and shrinks the attached sheet in place")
    if let visible = parent.screen?.visibleFrame {
        let anchor = visible.minY + rainHeight - 40
        parent.setFrameOrigin(
            NSPoint(x: parentFrame.minX, y: parentFrame.minY + anchor - sheet.frame.maxY))
        sheetTabs.selectTabViewItem(at: 2)
        let scroll = sheetTabs.selectedTabViewItem?.view as? NSScrollView
        check(
            sheet.frame.minY >= visible.minY - 1 && sheet.frame.maxY <= visible.maxY + 1
                && scroll.map { $0.contentSize.height < ($0.documentView?.bounds.height ?? 0) }
                    == true
                && parent.attachedSheet === sheet,
            "an attached sheet near the bottom of the display caps its page viewport")
    }
    sheet.cancelOperation(nil)
    check(
        parent.attachedSheet == nil && result == .OK && updates.count == 3,
        "Escape dismisses an AppKit sheet without applying or reverting settings")
}

/// Sends the native action for a slider position without waiting for the run loop.
private func moveOptionsSlider(_ slider: NSSlider, to position: Double) {
    slider.doubleValue = position
    slider.sendAction(slider.action, to: slider.target)
}

/// Exercises the debounce in tracking mode and with intervening non-slider changes.
private func sliderDebounceTests() {
    var updates: [MatrixScreenSaverOptions] = []
    let controller = MatrixScreenSaverOptionsSheetController { updates.append($0) }
    let scanLines: NSSlider = stored("scanLinesSlider", in: controller)!
    let size: NSSlider = stored("characterSizeSlider", in: controller)!
    var options = MatrixScreenSaverOptions()
    controller.prepare(using: options)

    moveOptionsSlider(scanLines, to: 42)
    let firstTimer: Timer? = stored("sliderEditTimer", in: controller)
    moveOptionsSlider(scanLines, to: 61)
    let latestTimer: Timer? = stored("sliderEditTimer", in: controller)
    moveOptionsSlider(scanLines, to: 61.2)
    let repeatedTimer: Timer? = stored("sliderEditTimer", in: controller)
    check(
        firstTimer?.isValid == false && latestTimer?.isValid == true
            && latestTimer === repeatedTimer && updates.isEmpty,
        "a new rounded slider value replaces the timer and a repeated value leaves it alone")
    let trackingDeadline = Date(timeIntervalSinceNow: 1)
    while updates.isEmpty && trackingDeadline.timeIntervalSinceNow > 0 {
        if !RunLoop.main.run(mode: .eventTracking, before: trackingDeadline) { break }
    }
    options.scanLinesIntensity = 0.61
    check(updates == [options], "settled slider edits apply in AppKit's event tracking mode")
    let firstSettled = options
    moveOptionsSlider(scanLines, to: 73)
    options.scanLinesIntensity = 0.73
    check(
        eventually { updates.count >= 2 } && updates == [firstSettled, options],
        "another drag in the same presentation applies after the first timer fires")

    updates.removeAll()
    options = MatrixScreenSaverOptions()
    controller.prepare(using: options)
    moveOptionsSlider(scanLines, to: 70)
    moveOptionsSlider(size, to: 10)
    moveOptionsSlider(scanLines, to: 25)
    moveOptionsSlider(size, to: Double(MatrixScreenSaverOptions.defaultCharacterSizeIndex))
    wait(0.35)
    check(updates.isEmpty, "returning both sliders to their starting values does not apply")

    options.scanLinesIntensity = 0.253
    controller.prepare(using: options)
    moveOptionsSlider(size, to: 9)
    moveOptionsSlider(size, to: 10)
    options.characterWidth = 18
    options.characterHeight = 34
    check(
        eventually { !updates.isEmpty } && updates == [options],
        "size changes preserve untouched scan line precision")

    updates.removeAll()
    options.characterWidth = 19
    options.characterHeight = 35
    options.frameRate = 25.123456789
    controller.prepare(using: options)
    moveOptionsSlider(scanLines, to: 61)
    let twinkle: NSButton = stored("twinkleCheckbox", in: controller)!
    twinkle.state = .off
    twinkle.sendAction(twinkle.action, to: twinkle.target)
    options.twinkleEnabled = false
    let afterCheckbox = options
    controller.updateLockScreenImage(enabled: false)
    check(
        updates == [afterCheckbox], "a checkbox applies immediately while a slider edit is pending")
    options.scanLinesIntensity = 0.61
    options.useMatrixImageForLockScreen = false
    check(
        eventually { updates.count >= 2 } && updates == [afterCheckbox, options],
        "a pending slider edit preserves intervening changes and untouched custom values")
}

/// Verifies that closing delivers pending values and replacing the snapshot discards them.
private func sliderLifecycleTests() {
    let closeActions: [(name: String, close: (NSWindow) -> Void)] = [
        (
            "OK",
            { window in
                let ok = buttons(in: window.contentView!).first { $0.title == "OK" }!
                ok.sendAction(ok.action, to: ok.target)
            }
        ),
        (
            "Escape on a sheet",
            { sheet in
                let parent = NSWindow(
                    contentRect: sheet.frame, styleMask: [.titled], backing: .buffered, defer: false
                )
                parent.isReleasedWhenClosed = false
                parent.orderFront(nil)
                parent.beginSheet(sheet)
                sheet.cancelOperation(nil)
                check(parent.attachedSheet == nil, "Escape dismisses the sheet")
                parent.close()
            }
        ),
        ("native close button", { $0.performClose(nil) }),
        ("programmatic close", { $0.close() }),
    ]
    for (name, close) in closeActions {
        var updates: [MatrixScreenSaverOptions] = []
        var closeCounts: [Int] = []
        let controller = MatrixScreenSaverOptionsSheetController { updates.append($0) }
        controller.onClose = { closeCounts.append(updates.count) }
        var expected = MatrixScreenSaverOptions()
        controller.prepare(using: expected)
        let window = controller.configureSheet()
        if name != "Escape on a sheet" { window.orderFront(nil) }
        let scanLines: NSSlider = stored("scanLinesSlider", in: controller)!
        let size: NSSlider = stored("characterSizeSlider", in: controller)!
        moveOptionsSlider(scanLines, to: 61)
        moveOptionsSlider(size, to: 10)
        check(updates.isEmpty, "slider values are pending before \(name)")
        close(window)
        expected.scanLinesIntensity = 0.61
        expected.characterWidth = 18
        expected.characterHeight = 34
        check(updates == [expected] && closeCounts == [1], "\(name) applies once before onClose")
        wait(0.35)
        check(updates == [expected] && closeCounts == [1], "\(name) leaves no delayed callback")
        withExtendedLifetime(controller) {}
    }

    var updates: [MatrixScreenSaverOptions] = []
    let controller = MatrixScreenSaverOptionsSheetController { updates.append($0) }
    let size: NSSlider = stored("characterSizeSlider", in: controller)!
    let scanLines: NSSlider = stored("scanLinesSlider", in: controller)!
    let scanLabel: NSTextField = stored("scanLinesValueLabel", in: controller)!
    let window = controller.configureSheet()
    let restore = buttons(in: window.contentView!).first { $0.title == "Restore Defaults" }!
    let defaults = MatrixScreenSaverOptions()
    var nonDefaults = defaults
    nonDefaults.scanLinesIntensity = 0.52
    for initial in [nonDefaults, defaults] {
        updates.removeAll()
        controller.prepare(using: initial)
        moveOptionsSlider(size, to: 10)
        restore.sendAction(restore.action, to: restore.target)
        let expected = initial == defaults ? [] : [defaults]
        check(updates == expected, "Restore Defaults discards queued edits before applying")
        wait(0.35)
        check(updates == expected, "Restore Defaults leaves no delayed callback")
    }

    moveOptionsSlider(scanLines, to: 61)
    controller.prepare(using: defaults)
    wait(0.35)
    check(
        updates.isEmpty && scanLabel.stringValue == "25%",
        "preparing the same snapshot clears edits")
    moveOptionsSlider(scanLines, to: 61)
    controller.prepare(using: nonDefaults)
    wait(0.35)
    check(
        updates.isEmpty && scanLabel.stringValue == "52%", "preparing options clears pending edits")
    moveOptionsSlider(size, to: 10)
    nonDefaults.characterWidth = 18
    nonDefaults.characterHeight = 34
    check(
        eventually { !updates.isEmpty } && updates == [nonDefaults],
        "slider edits after preparation use the replacement snapshot")
    window.close()
    check(updates == [nonDefaults], "closing after a settled edit does not apply twice")
}

/// Exercises the renderer restart used by a size edit while a real saver sheet stays open.
private func saverOptionsRestartTests() {
    let frame = NSRect(x: 0, y: 0, width: 640, height: 360)
    let parent = NSWindow(
        contentRect: frame, styleMask: [.titled], backing: .buffered, defer: false)
    parent.isReleasedWhenClosed = false
    let saver = MatrixScreenSaverView(frame: frame, isPreview: true)!
    parent.contentView = saver
    parent.orderFront(nil)
    defer {
        saver.stopAnimation()
        parent.close()
    }
    saver.startAnimation()
    let sheet = saver.configureSheet!
    let controller: MatrixScreenSaverOptionsSheetController? = stored(
        "optionsSheetController", in: saver)
    parent.beginSheet(sheet)
    saver.stopAnimation()
    saver.startAnimation()
    check(
        saver.isAnimating && parent.attachedSheet === sheet && controller != nil
            && controller === stored("optionsSheetController", in: saver),
        "a saver renderer restart keeps the open Options sheet connected")
    sheet.cancelOperation(nil)
    check(
        parent.attachedSheet == nil
            && stored(
                "optionsSheetController", in: saver,
                as: MatrixScreenSaverOptionsSheetController.self) == nil,
        "dismissing clears the saver's options controller")
}

/// Replaces text through AppKit’s field editor, including normal edit notifications.
/// - Returns: Whether the field could be edited.
@discardableResult
func replaceOptionsText(_ field: NSTextField, with text: String) -> Bool {
    if field.currentEditor() == nil { field.window?.makeFirstResponder(field) }
    guard let editor = field.currentEditor() as? NSTextView else { return false }
    editor.setSelectedRange(NSRange(location: 0, length: editor.string.utf16.count))
    editor.insertText(text, replacementRange: editor.selectedRange())
    return true
}

/// Exercises the shared view and options controller through their hosting boundaries.
func sharedSaverTests() {
    liveOptionsTests()
    sliderDebounceTests()
    sliderLifecycleTests()
    saverOptionsRestartTests()
    optionsNoticeLayoutTests()
    narrowOptionsLayoutTests()
    glyphCacheTests()
    rainFontResetTests()
    rainGlyphOptionsTests()
    firstSceneSynchronizationTests()
    guard let screen = NSScreen.main,
        let first = MatrixScreenSaverView(frame: screen.frame, isPreview: false),
        let second = MatrixScreenSaverView(frame: screen.frame, isPreview: false)
    else {
        check(false, "shared saver views can be created")
        return
    }
    first.isWallpaperHost = true
    second.isWallpaperHost = true
    let firstWindow = DesktopWindow(screen: screen, saverView: first)
    let secondWindow = DesktopWindow(screen: screen, saverView: second)
    let additionalWindows = NSScreen.screens.dropFirst(2).map { screen -> DesktopWindow in
        let saver = MatrixScreenSaverView(frame: screen.frame, isPreview: false)!
        saver.isWallpaperHost = true
        return DesktopWindow(screen: screen, saverView: saver)
    }
    secondWindow.setFrame(
        NSRect(x: screen.frame.minX, y: screen.frame.minY, width: 960, height: 600), display: false)
    firstWindow.orderBack(nil)
    secondWindow.orderBack(nil)
    let beforeStartup = Date.timeIntervalSinceReferenceDate
    first.startAnimation()
    second.startAnimation()
    for window in additionalWindows {
        window.orderBack(nil)
        (window.contentView as! ScreenSaverView).startAnimation()
    }
    check(
        ScreenSyncCoordinator.shared.registeredCount == 2 + additionalWindows.count,
        "wallpaper hosts register for coordinated scenes")
    let startup = ScreenSyncCoordinator.shared.resolvedStartTime()
    check(
        startup != nil && startup! >= beforeStartup
            && startup! - Date.timeIntervalSinceReferenceDate <= 0.1,
        "wallpaper hosts resolve a shared start without the screensaver's one-second lead-in")
    check(
        first.bounds.size != second.bounds.size,
        "coordinated hosts retain their individual canvas sizes")
    wait(2)
    check(
        ScreenSyncCoordinator.shared.resolvedStartTime() != nil,
        "wallpaper participants share a resolved start")
    let sharedStart = ScreenSyncCoordinator.shared.resolvedStartTime()
    var liveOptions = MatrixScreenSaverView.loadSaverOptions()
    liveOptions.frameRate = 42
    liveOptions.characters = "ATGC"
    first.applyWallpaperOptions(liveOptions)
    second.applyWallpaperOptions(liveOptions)
    check(
        first.animationTimeInterval == 1.0 / 42 && second.animationTimeInterval == 1.0 / 42,
        "live options update frame scheduling across wallpaper views")
    check(
        ScreenSyncCoordinator.shared.resolvedStartTime() == sharedStart,
        "live options preserve the coordinated scene anchor")
    for name in ["com.apple.screensaver.willstop", "com.apple.screensaver.didstop"] {
        DistributedNotificationCenter.default().postNotificationName(
            Notification.Name(name), object: nil, userInfo: nil, deliverImmediately: true)
    }
    wait(0.2)
    check(
        first.isAnimating && second.isAnimating,
        "saver-stop notifications do not disable wallpaper-host views")
    firstWindow.orderOut(nil)
    wait(0.1)
    check(
        first.isAnimating, "temporarily hidden wallpaper retains animation for automatic resumption"
    )
    firstWindow.orderBack(nil)
    first.stopAnimation()
    second.stopAnimation()
    for window in additionalWindows {
        (window.contentView as! ScreenSaverView).stopAnimation()
        window.close()
    }
    check(
        ScreenSyncCoordinator.shared.registeredCount == 0,
        "stopping all hosts removes synchronization membership")
    firstWindow.close()
    secondWindow.close()

    // Keep real saver preferences untouched while exercising persistence and the live native options.
    let domain = "dev.patsch.MatrixWallpaper.tests.\(UUID().uuidString)"
    let defaults = ScreenSaverDefaults(forModuleWithName: domain)!
    defer {
        defaults.removePersistentDomain(forName: domain)
        defaults.synchronize()
    }
    let unregistered = MatrixScreenSaverOptions.load(from: defaults)
    check(
        defaults.object(forKey: "CharacterWidth") == nil
            && defaults.object(forKey: "CharacterHeight") == nil
            && defaults.object(forKey: "RainFallSpeed") == nil
            && unregistered.characterWidth == 11 && unregistered.characterHeight == 21
            && unregistered.rendererConfiguration().rainFallSpeed == 1,
        "missing character size and fall speed use 11×21 and 1 before registration")
    MatrixScreenSaverOptions.registerDefaults(in: defaults)
    let registered = MatrixScreenSaverOptions.load(from: defaults)
    check(
        registered.characterWidth == 11 && registered.characterHeight == 21
            && defaults.object(forKey: "RainFallSpeed") as? Double == 1,
        "registered character size and fall speed default to 11×21 and 1")
    defaults.set(0, forKey: "RainFallSpeed")
    check(
        MatrixScreenSaverOptions.load(from: defaults).rendererConfiguration().rainFallSpeed == 0.1,
        "explicitly saved fall speed is clamped instead of treated as missing")
    defaults.removeObject(forKey: "RainFallSpeed")
    defaults.set(16, forKey: "CharacterWidth")
    defaults.set(30, forKey: "CharacterHeight")
    var options = MatrixScreenSaverOptions.load(from: defaults)
    check(
        options.characterWidth == 16 && options.characterHeight == 30,
        "an explicitly saved 16×30 character size is retained")
    check(
        !options.commandsShuffleSequence, "existing command playback defaults to unshuffled order")
    defaults.set(40, forKey: "CmdTypingSpeedFactor")
    check(
        options.cmdOutputHoldSeconds == 10 && MatrixScreenSaverOptions().cmdOutputHoldSeconds == 10
            && NativeMatrixRenderer.Configuration().cmdOutputHoldSeconds == 10
            && MatrixScreenSaverOptions.load(from: defaults).cmdOutputHoldSeconds == 10,
        "output hold defaults to ten without interpreting the retired custom speed as a duration")
    options.cmdOutputHoldSeconds = 0
    options.save(to: defaults)
    check(
        MatrixScreenSaverOptions.load(from: defaults).cmdOutputHoldSeconds == 0,
        "output hold preserves an explicitly saved zero")
    options.frameRate = 42
    options.neoMessageLines = ["Shared options"]
    options.name = "Trinity"
    options.neoMessageSceneEnabled = false
    options.cmdSceneEnabled = true
    options.numberSceneEnabled = false
    options.commands = ["printf first", "printf second"]
    options.commandsRunInSequence = true
    options.commandsShuffleSequence = true
    options.neoMessageSpeedFactor = 2
    options.cmdOutputHoldSeconds = 4.5
    var writes = 0
    let controller = MatrixScreenSaverOptionsSheetController { edited in
        edited.save(to: defaults)
        writes += 1
    }
    controller.prepare(using: options)
    let shuffleRadio: NSButton? = stored("commandsShuffleRadio", in: controller)
    check(shuffleRadio?.state == .on, "options restores the shuffled command playback choice")
    let randomRadio: NSButton? = stored("commandsRandomRadio", in: controller)
    let sequenceRadio: NSButton? = stored("commandsSequenceRadio", in: controller)
    randomRadio?.performClick(nil)
    check(
        randomRadio?.state == .on && shuffleRadio?.state == .off && sequenceRadio?.state == .off,
        "one random command clears both whole-list playback choices")
    shuffleRadio?.performClick(nil)
    check(
        shuffleRadio?.state == .on && randomRadio?.state == .off && sequenceRadio?.state == .off,
        "shuffled playback is mutually exclusive with the existing modes")
    let writesFromRadios = writes
    checkOptionsLayout(in: controller.configureSheet())
    check(writes == writesFromRadios + 2, "tab selection does not apply or reload settings")
    check(
        buttons(in: controller.configureSheet().contentView!).first {
            $0.action == NSSelectorFromString("openRepository:")
        }?.title == "About the project", "options project link uses the requested label")
    let donationButton = buttons(in: controller.configureSheet().contentView!).first {
        $0.action == NSSelectorFromString("openDonationPage:")
    }
    check(
        donationButton?.title == "Buy Me a Coffee" && donationButton?.imagePosition == .imageLeft
            && donationButton?.image?.size == NSSize(width: 16, height: 16)
            && donationButton?.image?.isTemplate == false,
        "options donation button uses the full-color favicon at 16 points before its title")
    check(
        donationButton.map { $0.frame.width >= $0.intrinsicContentSize.width + 8 } == true,
        "options donation button leaves extra space between its icon and centered label")
    let loaded = MatrixScreenSaverOptions.load(from: defaults)
    check(
        writesFromRadios == 2 && loaded.frameRate == 42
            && loaded.neoMessageLines == ["Shared options"]
            && !loaded.numberSceneEnabled && loaded.name == "Trinity",
        "changing command mode persists immediately and preserves unrelated settings")
    check(
        loaded.cmdSceneEnabled && loaded.commands == options.commands
            && !loaded.neoMessageSceneEnabled && loaded.commandsRunInSequence
            && loaded.neoMessageSpeedFactor == 2
            && loaded.rendererConfiguration().cmdOutputHoldSeconds == 4.5
            && loaded.rendererConfiguration().commandsShuffleSequence,
        "live scene settings survive persistence and reach the renderer configuration")
    checkSceneOptions(
        controller, options: options,
        readOptions: {
            MatrixScreenSaverOptions.load(from: defaults)
        })
    let window = controller.configureSheet()
    var closeCount = 0
    controller.onClose = { closeCount += 1 }
    window.makeKeyAndOrderFront(nil)
    let controls = buttons(in: window.contentView!)
    let frameRate: NSTextField = stored("frameRateField", in: controller)!
    check(replaceOptionsText(frameRate, with: "48,5"), "frame rate accepts native field editing")
    check(
        eventually { MatrixScreenSaverOptions.load(from: defaults).frameRate == 48.5 }
            && window.isVisible && closeCount == 0,
        "valid numeric typing applies after a pause while Options stays open")
    let beforeInvalid = writes
    replaceOptionsText(frameRate, with: "60,")
    wait(0.35)
    check(writes == beforeInvalid, "an unfinished decimal does not apply while typing")
    replaceOptionsText(frameRate, with: "invalid")
    controls.first { $0.title == "Twinkling effect" }?.performClick(nil)
    window.makeFirstResponder(nil)
    check(
        writes == beforeInvalid + 1 && window.attachedSheet == nil
            && frameRate.stringValue == "48.5"
            && frameRate.accessibilityHelp()?.contains("1000") == true
            && !MatrixScreenSaverOptions.load(from: defaults).twinkleEnabled,
        "an invalid number restores the last valid value with inline help and does not block a toggle"
    )
    replaceOptionsText(frameRate, with: "60")
    let beforeClosing = writes
    controls.first { $0.title == "OK" }?.performClick(nil)
    check(
        !window.isVisible && closeCount == 1 && writes == beforeClosing + 1
            && MatrixScreenSaverOptions.load(from: defaults).frameRate == 60,
        "OK closes and preserves the final edit without a duplicate write")
    let reopened = MatrixScreenSaverOptionsSheetController { edited in
        edited.save(to: defaults)
        writes += 1
    }
    let beforeSpeed = MatrixScreenSaverOptions.load(from: defaults)
    reopened.prepare(using: beforeSpeed)
    let savedFrameRate: NSTextField? = stored("frameRateField", in: reopened)
    check(savedFrameRate?.stringValue == "60", "reopening Options shows the live saved value")
    let rainWindow = reopened.configureSheet()
    rainWindow.makeKeyAndOrderFront(nil)
    let rainTabs = descendants(of: rainWindow.contentView!).compactMap { $0 as? NSTabView }.first!
    let rainTab = rainTabs.tabViewItems.first { $0.label == "Rain" }!
    rainTabs.selectTabViewItem(rainTab)
    let fallSpeed = descendants(of: rainTab.view!).compactMap { $0 as? NSTextField }.first {
        $0.accessibilityLabel() == "Fall speed"
    }
    check(
        fallSpeed?.stringValue == "1"
            && fallSpeed?.accessibilityHelp() == "Speed of falling streams. 1 is normal speed.",
        "Rain opens with the default fall speed and accessible help")
    if let fallSpeed {
        let beforeSpeedWrite = writes
        check(replaceOptionsText(fallSpeed, with: "2,5"), "fall speed accepts native editing")
        check(
            eventually { writes == beforeSpeedWrite + 1 },
            "a valid fall speed applies while the field is still being edited")
        let adjusted = MatrixScreenSaverOptions.load(from: defaults)
        check(
            adjusted.rendererConfiguration().rainFallSpeed == 2.5
                && !adjusted.requiresSceneRestart(comparedTo: beforeSpeed),
            "live fall speed persists, reaches the renderer, and preserves the scene")
        replaceOptionsText(fallSpeed, with: "4.1")
        rainWindow.makeFirstResponder(nil)
        check(
            writes == beforeSpeedWrite + 1 && fallSpeed.stringValue == "2.5"
                && fallSpeed.accessibilityHelp() == "Enter a fall speed from 0.1 to 4.",
            "out-of-range fall speed restores the accepted value with inline help")
    }
    buttons(in: rainWindow.contentView!).first { $0.title == "Restore Defaults" }?.performClick(nil)
    let restored = MatrixScreenSaverOptions.load(from: defaults)
    let restoredSize: NSSlider? = stored("characterSizeSlider", in: reopened)
    check(
        restored.characterWidth == 11 && restored.characterHeight == 21
            && restoredSize?.intValue == 3 && restored.rendererConfiguration().rainFallSpeed == 1
            && fallSpeed?.stringValue == "1",
        "Restore Defaults saves 11×21 and 1 and resets the existing controls")
    rainWindow.orderOut(nil)
    options.frameRate = -10
    options.save(to: defaults)
    check(
        MatrixScreenSaverOptions.load(from: defaults).frameRate > 0,
        "shared persistence retains option sanitization")

    var fontOptions = MatrixScreenSaverOptions()
    check(fontOptions.rainFonts.isEmpty, "Custom defaults to System Mono Font")
    fontOptions.rainFonts =
        ["  Matrix-Code ", "Matrix-Code", "", "Matrix-Resurrected"] + (1...10).map { "Font \($0)" }
    let cleanFonts = fontOptions.sanitized().rainFonts
    check(
        cleanFonts == ["Matrix-Code"],
        "rain font sanitizing retains only the first nonempty trimmed name")
    defaults.set(["", " Menlo ", "Hiragino Sans"], forKey: "RainFonts")
    check(
        MatrixScreenSaverOptions.load(from: defaults).rainFonts == ["Menlo"],
        "existing multi-font preferences migrate to the first nonempty font")
    fontOptions.rainFonts = ["Matrix-Code", "Matrix-Resurrected"]
    fontOptions.save(to: defaults)
    check(
        MatrixScreenSaverOptions.load(from: defaults).rainFonts == ["Matrix-Code"],
        "only one rain font persists through save and load")
    check(
        fontOptions.rendererConfiguration(isPreview: false).rainFonts == ["Matrix-Code"],
        "only one selected font reaches the renderer configuration")

    let original = MatrixScreenSaverOptions()
    var commandOptions = original
    commandOptions.commands = [
        String(repeating: "x", count: 513), "printf safe", "printf bad\0ignored",
    ]
    check(
        commandOptions.sanitized().commands == ["printf safe"],
        "command sanitization rejects invalid text instead of executing a clipped command")
    for value in [Double.nan, .infinity, -1] {
        commandOptions.cmdOutputHoldSeconds = value
        var configuration = NativeMatrixRenderer.Configuration()
        configuration.cmdOutputHoldSeconds = value
        check(
            commandOptions.sanitized().cmdOutputHoldSeconds == 10
                && configuration.sanitized().cmdOutputHoldSeconds == 10,
            "output hold rejects nonfinite and negative durations in persistence and renderer configuration"
        )
    }
    commandOptions = original
    commandOptions.cmdOutputHoldSeconds = 100
    check(
        commandOptions.requiresSceneRestart(comparedTo: original),
        "output hold changes restart all participating displays")
    var live = original
    live.twinkleEnabled.toggle()
    live.diffuseEnabled.toggle()
    live.rainDensity = 2
    live.frameRate = 42
    live.errorRate = 2
    live.characters = "ATGC"
    live.scanLinesIntensity = 0.5
    live.scanLinesVertical.toggle()
    check(
        !live.requiresSceneRestart(comparedTo: original),
        "visual and rain rendering settings apply without scene restart")
    let structuralChanges: [(String, (inout MatrixScreenSaverOptions) -> Void)] = [
        ("character size", { $0.characterWidth += 1 }),
        ("character height", { $0.characterHeight += 1 }),
        ("Neo enablement", { $0.neoMessageSceneEnabled.toggle() }),
        ("intro speed", { $0.neoMessageSpeedFactor = 2 }),
        ("Neo lines", { $0.neoMessageLines = ["Changed intro"] }),
        ("Neo name", { $0.name = "Trinity" }),
        ("command enablement", { $0.cmdSceneEnabled.toggle() }),
        ("command list", { $0.commands = ["printf hello"] }),
        ("command shuffle", { $0.commandsShuffleSequence = true }),
        ("number intro", { $0.numberSceneEnabled.toggle() }),
        ("rain cycle mode", { $0.rainRunForever.toggle() }),
        ("rain cycle duration", { $0.rainDurationSeconds += 1 }),
    ]
    for (name, change) in structuralChanges {
        var changed = original
        change(&changed)
        check(
            changed.requiresSceneRestart(comparedTo: original),
            "\(name) requests a coordinated scene restart")
    }
    var custom = original
    custom.neoMessageLines = ["Custom intro"]
    var renamed = custom
    renamed.name = "Trinity"
    check(
        !renamed.requiresSceneRestart(comparedTo: custom),
        "unused Neo name does not restart custom intro lines")
}

/// Every first scene must wait for the shared clock, not just Neo's own message timeline.
private func firstSceneSynchronizationTests() {
    for scene in ["custom", "trace", "rain"] {
        let participant = NSObject()
        let coordinator = ScreenSyncCoordinator.shared
        coordinator.register(
            ObjectIdentifier(participant), expectedCount: max(NSScreen.screens.count, 2) + 1,
            startupDelay: 0.5)
        let views = (0..<max(NSScreen.screens.count, 2)).map { _ in
            MatrixScreenSaverView(
                frame: NSRect(x: 0, y: 0, width: 640, height: 360), isPreview: false)!
        }
        var options = MatrixScreenSaverOptions()
        options.neoMessageSceneEnabled = false
        options.cmdSceneEnabled = scene == "custom"
        options.numberSceneEnabled = scene == "trace"
        options.commands = ["printf synchronized"]
        for view in views {
            view.isWallpaperHost = true
            view.rendersWallpaperWhileHidden = true
            view.startAnimation()
            view.applyWallpaperOptions(options)
        }
        let start = coordinator.resolvedStartTime()!
        for view in views { view.animateOneFrame() }
        check(
            Date.timeIntervalSinceReferenceDate < start
                && views.allSatisfy {
                    let renderer: NativeMatrixRenderer = stored("nativeRenderer", in: $0)!
                    return stored("pendingSync", in: $0, as: Bool.self) == true
                        && stored("running", in: renderer, as: Bool.self) == false
                }, "\(scene) first play waits on every display with Neo disabled")
        wait(max(0, start - Date.timeIntervalSinceReferenceDate) + 0.05)
        for view in views { view.animateOneFrame() }
        check(
            views.allSatisfy {
                let renderer: NativeMatrixRenderer = stored("nativeRenderer", in: $0)!
                return stored("pendingSync", in: $0, as: Bool.self) == false
                    && stored("running", in: renderer, as: Bool.self) == true
                    && stored("overrideSceneStartTime", in: renderer, as: TimeInterval.self)
                        == start
            }, "\(scene) first play starts every display on the shared clock")
        for view in views { view.stopAnimation() }
        coordinator.unregister(ObjectIdentifier(participant))
    }
}

/// Checks that the font reset updates the menu and accepted options without resetting other settings.
private func rainFontResetTests() {
    var applied: MatrixScreenSaverOptions?
    let controller = MatrixScreenSaverOptionsSheetController { applied = $0 }
    var options = MatrixScreenSaverOptions()
    options.rainGlyphSet = .custom
    options.rainFonts = ["Menlo", "Hiragino Sans"]
    options.characters = "ATGC"
    options.frameRate = 42
    controller.prepare(using: options)
    let window = controller.configureSheet()
    let tabs = descendants(of: window.contentView!).compactMap { $0 as? NSTabView }.first!
    tabs.selectTabViewItem(tabs.tabViewItems.first { $0.label == "Rain" }!)
    window.contentView!.layoutSubtreeIfNeeded()
    let picker: NSPopUpButton? = stored("rainFontsButton", in: controller)
    let reset: NSButton? = stored("rainFontsResetButton", in: controller)
    let bundledNames = ["Matrix-Resurrected", "Matrix-Code"]
    let items = picker?.menu?.items ?? []
    check(
        items.count > 4
            && Array(items.dropFirst().prefix(3).map(\.title)) == bundledNames + [
                "System Mono Font"
            ]
            && items[4].isSeparatorItem
            && bundledNames.allSatisfy { name in
                items.filter { $0.representedObject as? String == name }.count == 1
            },
        "the font menu starts with the two bundled fonts followed by System Mono Font")
    buttons(in: window.contentView!).first { $0.title == "Custom" }?.performClick(nil)
    check(
        reset?.controlSize == .small && picker?.title == "Menlo"
            && picker?.menu?.items.filter { $0.state == .on }.count == 1,
        "opening Options on Custom and reselecting it preserve the saved font")
    for _ in 0..<2 {
        if let menu = picker?.menu,
            let index = menu.items.firstIndex(where: {
                $0.representedObject as? String == "Hiragino Sans"
            })
        {
            menu.performActionForItem(at: index)
        }
        check(
            picker?.title == "Hiragino Sans"
                && picker?.menu?.items.filter { $0.state == .on }.count == 1
                && picker?.menu?.items.first { $0.title == "Menlo" }?.state == .off,
            "choosing a font replaces the previous selection and selecting it again keeps it selected"
        )
    }
    if let menu = picker?.menu,
        let system = menu.items.firstIndex(where: { $0.title == "System Mono Font" })
    {
        menu.performActionForItem(at: system)
    }
    check(
        picker?.title == "System Mono Font" && picker?.menu?.items[3].state == .on,
        "System Mono Font is selectable independently from Reset")
    for name in bundledNames {
        if let menu = picker?.menu,
            let index = menu.items.firstIndex(where: { $0.representedObject as? String == name })
        {
            menu.performActionForItem(at: index)
        }
        check(
            picker?.title == name && picker?.menu?.items.filter { $0.state == .on }.count == 1,
            "bundled font \(name) can be selected from the dropdown")
    }
    reset?.performClick(nil)
    check(
        picker?.title == "System Mono Font" && picker?.menu?.items[3].state == .on
            && picker?.menu?.items.filter { $0.state == .on }.count == 1,
        "font reset selects System Mono Font")
    check(
        applied?.rainFonts.isEmpty == true && applied?.characters == "ATGC",
        "font reset applies the default font without changing other options")
}

/// Exercises live preset persistence, exclusive radio selection and retained customization.
private func rainGlyphOptionsTests() {
    let domain = "dev.patsch.MatrixWallpaper.glyph-tests.\(UUID().uuidString)"
    let defaults = ScreenSaverDefaults(forModuleWithName: domain)!
    defer {
        defaults.removePersistentDomain(forName: domain)
        defaults.synchronize()
    }
    MatrixScreenSaverOptions.registerDefaults(in: defaults)
    let fresh = MatrixScreenSaverOptions.load(from: defaults)
    check(
        fresh.rainGlyphSet == .resurrections && fresh.rainFonts.isEmpty,
        "fresh preferences load Resurrections and default Custom to System Mono Font")
    let renderer = NativeMatrixRenderer()
    renderer.updateConfiguration(fresh.rendererConfiguration())
    check(
        renderer.activeRainFonts == ["Matrix-Resurrected"] && renderer.rainGlyphs.count == 135,
        "fresh preferences activate the bundled Resurrections font and glyphs")
    defaults.set("unknown-preset", forKey: "RainGlyphSet")
    check(
        MatrixScreenSaverOptions.load(from: defaults).rainGlyphSet == .resurrections,
        "unknown persisted glyph sets fall back to Resurrections")
    defaults.set("default", forKey: "RainGlyphSet")
    defaults.set([String](), forKey: "RainFonts")
    let legacy = MatrixScreenSaverOptions.load(from: defaults)
    check(
        legacy.rainGlyphSet.title == "Custom" && legacy.rainFonts.isEmpty,
        "the saved Default glyph set and system font are preserved as Custom")
    var options = MatrixScreenSaverOptions()
    options.characters = "ATGC"
    options.rainFonts = ["Menlo"]
    for preset in RainGlyphSet.allCases {
        options.rainGlyphSet = preset
        options.save(to: defaults)
        let loaded = MatrixScreenSaverOptions.load(from: defaults)
        check(
            loaded.rainGlyphSet == preset && loaded.rendererConfiguration().rainGlyphSet == preset
                && loaded.characters == "ATGC" && loaded.rainFonts == ["Menlo"],
            "\(preset.title) persists and reaches the renderer without overwriting customization")
    }
    options.rainGlyphSet = .resurrections
    options.save(to: defaults)
    var applied: MatrixScreenSaverOptions?
    let controller = MatrixScreenSaverOptionsSheetController { applied = $0 }
    controller.prepare(using: options)
    let window = controller.configureSheet()
    let tabs = descendants(of: window.contentView!).compactMap { $0 as? NSTabView }.first!
    let rainTab = tabs.tabViewItems.first { $0.label == "Rain" }!
    tabs.selectTabViewItem(rainTab)
    let controls = buttons(in: rainTab.view!)
    let radios = controls.filter {
        ["Resurrections", "Classic", "Custom"].contains($0.title)
    }.sorted { $0.frame.minX < $1.frame.minX }
    check(
        radios.map(\.title) == ["Resurrections", "Classic", "Custom"],
        "Rain lays out Resurrections, Classic, and Custom in that order")
    // Exercise each preset by title so a layout regression does not change preview expectations.
    let systemFontName = NSFont.monospacedSystemFont(ofSize: 12, weight: .medium).fontName
    let systemGlyphCount = NativeMatrixRenderer().rainGlyphs.count
    let presets = [
        ("Resurrections", 135, "Matrix-Resurrected"), ("Classic", 57, "Matrix-Code"),
        ("Custom", systemGlyphCount, systemFontName),
    ]
    let picker: NSPopUpButton? = stored("rainFontsButton", in: controller)
    let characters: NSTextField? = stored("charactersField", in: controller)
    let fontReset: NSButton? = stored("rainFontsResetButton", in: controller)
    let glyphReset = controls.first { $0.accessibilityLabel() == "Reset custom glyphs" }
    let preview: NSTextField? = stored("rainGlyphPreview", in: controller)
    window.contentView!.layoutSubtreeIfNeeded()
    check(
        glyphReset?.title == "Reset" && glyphReset?.superview === characters?.superview
            && (glyphReset?.frame.minX ?? 0) > (characters?.frame.maxX ?? 0),
        "the glyph Reset button sits after the custom glyphs field")
    check(
        radios.first { $0.title == "Resurrections" }?.state == .on && picker?.isEnabled == false
            && picker?.title == "Matrix-Resurrected",
        "Rain restores Resurrections and displays its bundled font in the disabled picker")
    guard radios.count == 3 else { return }
    for (title, expectedCount, expectedFont) in presets {
        guard let radio = radios.first(where: { $0.title == title }) else { continue }
        characters?.stringValue = "ATGC"
        radio.performClick(nil)
        check(
            radios.allSatisfy { $0.state == ($0 === radio ? .on : .off) },
            "\(radio.title) is mutually exclusive with the other glyph presets")
        let custom = title == "Custom"
        check(
            picker?.isEnabled == custom && fontReset?.isEnabled == custom,
            "\(radio.title) enables font controls only for Custom")
        let expectedMenuTitle = custom ? "System Mono Font" : expectedFont
        check(
            picker?.title == expectedMenuTitle
                && picker?.menu?.items.filter { $0.state == .on }.map(\.title) == [
                    expectedMenuTitle
                ],
            "Switching to \(radio.title) shows its active font in the picker")
        check(
            characters?.isEnabled == custom && glyphReset?.isEnabled == custom,
            "\(radio.title) enables the custom glyphs field and Reset only for Custom")
        if custom {
            check(
                Set(preview?.stringValue.unicodeScalars ?? "".unicodeScalars)
                    == Set("ATGC".unicodeScalars),
                "Custom previews the saved custom glyphs")
            glyphReset?.performClick(nil)
            check(
                characters?.stringValue.isEmpty == true && radio.state == .on,
                "Reset clears the custom glyphs and keeps Custom selected")
        }
        check(
            preview?.stringValue.unicodeScalars.count == expectedCount
                && preview?.drawsBackground == true && preview?.backgroundColor == .black
                && preview?.textColor == .green,
            "\(radio.title) previews every active glyph in green on black")
        check(
            preview?.font?.fontName == expectedFont,
            "\(radio.title) preview uses its current rendering font")
    }
    window.contentView!.layoutSubtreeIfNeeded()
    if let scroll = rainTab.view as? NSScrollView, let document = scroll.documentView {
        let controls = descendants(of: document).compactMap { $0 as? NSControl }
        check(
            preview?.maximumNumberOfLines == 3 && !controls.isEmpty
                && controls.allSatisfy {
                    document.bounds.contains($0.convert($0.bounds, to: document))
                },
            "film glyph samples and all Rain settings fit inside the scrollable document")
        if let visible = (window.screen ?? NSScreen.main)?.visibleFrame,
            visible.width >= 680, visible.height > 850
        {
            check(
                abs(scroll.documentVisibleRect.height - document.bounds.height) <= 1,
                "on a tall display the Rain viewport shows all film glyph settings without scrolling"
            )
        }
    } else {
        check(false, "Rain glyph settings have a dedicated scroll viewport")
    }
    controller.prepare(using: options)
    radios.first { $0.title == "Classic" }?.performClick(nil)
    radios.first { $0.title == "Resurrections" }?.performClick(nil)
    check(
        applied?.rainGlyphSet == .resurrections && applied?.characters == "ATGC",
        "selecting a film preset preserves the custom font and glyphs")
    radios.first { $0.title == "Custom" }?.performClick(nil)
    glyphReset?.performClick(nil)
    check(
        applied?.rainGlyphSet == .custom && applied?.characters.isEmpty == true
            && applied?.rainFonts.isEmpty == true,
        "live glyph reset saves System Mono Font and the cleared override for Custom")
    window.orderFront(nil)
    if let characters, replaceOptionsText(characters, with: "XYZ") {
        radios.first { $0.title == "Classic" }?.performClick(nil)
        radios.first { $0.title == "Custom" }?.performClick(nil)
        check(
            characters.stringValue == "XYZ" && applied?.characters == "XYZ",
            "switching presets applies and preserves in-progress glyph edits")
    } else {
        check(false, "the custom glyphs field receives editing focus")
    }

    controller.prepare(using: options)
    radios.first { $0.title == "Custom" }?.performClick(nil)
    check(
        characters?.stringValue == "ATGC" && picker?.title == "System Mono Font",
        "switching from Resurrections to Custom selects System Mono Font and keeps custom glyphs")
    characters?.stringValue = "XYZ"
    controller.controlTextDidChange(
        Notification(name: NSControl.textDidChangeNotification, object: characters))
    check(
        preview?.stringValue == "XYZ",
        "editing custom characters refreshes the glyph preview immediately")
    if let menu = picker?.menu,
        let index = menu.items.firstIndex(where: {
            $0.representedObject as? String == "Hiragino Sans"
        })
    {
        menu.performActionForItem(at: index)
    }
    check(
        preview?.font?.familyName == "Hiragino Sans",
        "choosing another font refreshes the preview typeface")
    fontReset?.performClick(nil)
    check(
        preview?.font?.fontName
            == NSFont.monospacedSystemFont(ofSize: 12, weight: .medium).fontName,
        "font Reset restores the system monospaced font in the preview")
    characters?.stringValue = ""
    controller.controlTextDidChange(
        Notification(name: NSControl.textDidChangeNotification, object: characters))
    if let menu = picker?.menu,
        let index = menu.items.firstIndex(where: {
            $0.representedObject as? String == "Hiragino Sans"
        })
    {
        menu.performActionForItem(at: index)
    }
    window.contentView!.layoutSubtreeIfNeeded()
    check(
        (preview?.stringValue.count ?? 0) > 135 && preview?.maximumNumberOfLines == 3
            && preview?.bounds.height == 48,
        "large font repertoires keep the glyph preview at three lines")
    if let scroll = rainTab.view as? NSScrollView, let document = scroll.documentView {
        let controls = descendants(of: document).compactMap { $0 as? NSControl }
        check(
            !controls.isEmpty
                && controls.allSatisfy {
                    document.bounds.contains($0.convert($0.bounds, to: document))
                },
            "all Rain settings remain inside the scrollable document with a large glyph sample")
    } else {
        check(false, "Rain glyph settings have a dedicated scroll viewport")
    }
    tabs.selectTabViewItem(at: 0)
    buttons(in: window.contentView!).first { $0.title == "OK" }?.performClick(nil)
}

/// Checks raster reuse through layout and option updates, retaining images to compare identity safely.
private func glyphCacheTests() {
    let view = MatrixScreenSaverView(
        frame: NSRect(x: 0, y: 0, width: 640, height: 360), isPreview: true)!
    func glyph(_ scalar: UnicodeScalar, bold: Bool = false) -> CGImage? {
        let name = bold ? "nativeBoldGlyphsByLevel" : "nativeRegularGlyphsByLevel"
        let levels: [[UnicodeScalar: CGImage]]? = stored(name, in: view)
        return levels?.last?[scalar]
    }
    let original = glyph("A")
    let originalBold = glyph("A", bold: true)
    view.setFrameSize(NSSize(width: 800, height: 480))
    view.layout()
    view.startAnimation()
    check(
        original != nil && original === glyph("A") && originalBold === glyph("A", bold: true),
        "layout, canvas resize, and animation startup reuse unchanged glyph rasters")
    var options = MatrixScreenSaverView.loadSaverOptions()
    options.frameRate = 42
    view.applyWallpaperOptions(options)
    check(original === glyph("A"), "frame-rate changes preserve glyph rasters")
    // These checks exercise plain scalar keys, independent of the user's saved font selection.
    options.rainFonts = []
    options.rainGlyphSet = .custom
    options.characters = "☃"
    view.applyWallpaperOptions(options)
    check(
        glyph("☃") != nil && glyph("☃", bold: true) != nil,
        "custom characters populate both glyph caches")
    let custom = glyph("☃")
    options.characterWidth += 2
    view.applyWallpaperOptions(options)
    check(
        custom != nil && custom !== glyph("☃") && glyph("☃")?.width == custom!.width + 2
            && glyph("☃")?.height == custom!.height,
        "character-width changes regenerate glyphs at the new width")
    let wider = glyph("☃")
    options.characterHeight += 2
    view.applyWallpaperOptions(options)
    check(
        wider !== glyph("☃") && glyph("☃")?.height == wider!.height + 2,
        "character-height changes regenerate glyphs at the new height")
    view.stopAnimation()
    view.startAnimation()
    check(
        glyph("A") != nil && glyph("A", bold: true) != nil,
        "restarting after resource cleanup recreates usable glyph caches")
    view.stopAnimation()
    options.rainFonts = ["Menlo"]
    options.characters = "A"
    view.applyWallpaperOptions(options)
    let rainKey = UnicodeScalar(0xF0000)!
    let rainA = glyph(rainKey)
    let regularLevels: [[UnicodeScalar: CGImage]] =
        stored("nativeRegularGlyphsByLevel", in: view) ?? []
    let boldLevels: [[UnicodeScalar: CGImage]] = stored("nativeBoldGlyphsByLevel", in: view) ?? []
    check(
        !regularLevels.isEmpty && regularLevels.count == boldLevels.count
            && zip(regularLevels, boldLevels).allSatisfy { regular, bold in
                regular[rainKey] != nil && regular[rainKey] === bold[rainKey] && regular["A"] != nil
                    && bold["A"] != nil && regular["A"] !== bold["A"]
            },
        "selected-font rasters share every weight-cache level while system bold stays separate")
    options.characters = "B"
    view.applyWallpaperOptions(options)
    check(
        rainA != nil && glyph(rainKey) != nil && rainA !== glyph(rainKey),
        "editing custom rain characters refreshes rasters even when alias keys stay unchanged")
    options.characters = "ｱ"
    view.applyWallpaperOptions(options)
    let fallbackImage = glyph(rainKey)
    let selectedFonts: [String: NSFont] = stored("rainFonts", in: view) ?? [:]
    let selectedFont = selectedFonts["Menlo"]!
    let line = CTLineCreateWithAttributedString(
        NSAttributedString(string: "ｱ", attributes: [.font: selectedFont]))
    let runs = CTLineGetGlyphRuns(line) as! [CTRun]
    let usesFallback = runs.contains { run in
        let font = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont
        var glyphID: CGGlyph = 0
        CTRunGetGlyphs(run, CFRange(location: 0, length: 1), &glyphID)
        return CTFontCopyFamilyName(font) != CTFontCopyFamilyName(selectedFont) && glyphID != 0
    }
    let hasFallbackInk =
        fallbackImage.map { image in
            let bitmap = NSBitmapImageRep(cgImage: image)
            return (0..<bitmap.pixelsHigh).contains { y in
                (0..<bitmap.pixelsWide).contains { x in
                    (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0
                }
            }
        } ?? false
    check(
        usesFallback && hasFallbackInk,
        "missing selected-font katakana resolves to a real fallback glyph and a visible cached raster"
    )
    view.applyWallpaperOptions(options)
    check(
        fallbackImage != nil && fallbackImage === glyph(rainKey),
        "unchanged options reuse the fallback raster without resolving fonts again")
    options.rainFonts = ["Hiragino Sans"]
    options.characters = "カ"
    options.characterWidth = 16
    options.characterHeight = 30
    view.applyWallpaperOptions(options)
    if let image = glyph(rainKey) {
        let bitmap = NSBitmapImageRep(cgImage: image)
        // Core Text antialiasing can reach past its measured ink bounds; solid strokes must not.
        let edgesHaveNoSolidInk = (0..<bitmap.pixelsHigh).allSatisfy { y in
            (bitmap.colorAt(x: 0, y: y)?.alphaComponent ?? 0) < 0.5
                && (bitmap.colorAt(x: bitmap.pixelsWide - 1, y: y)?.alphaComponent ?? 0) < 0.5
        }
        let hasInk = (0..<bitmap.pixelsHigh).contains { y in
            (0..<bitmap.pixelsWide).contains { x in
                (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0
            }
        }
        check(
            edgesHaveNoSolidInk && hasInk,
            "wide selected-font glyphs fit inside the cell without cutting solid strokes")
    } else {
        check(false, "wide selected-font glyphs fit inside the cell without cutting solid strokes")
    }
    options.characters = ""
    for (preset, count) in [(RainGlyphSet.classic, 57), (.resurrections, 135)] {
        let previousRaster = glyph(rainKey)
        options.rainGlyphSet = preset
        view.applyWallpaperOptions(options)
        let renderer: NativeMatrixRenderer = stored("nativeRenderer", in: view)!
        let resolved: [String: NSFont] = stored("rainFonts", in: view) ?? [:]
        let font = resolved[preset.fontName!]
        let usesOriginalFont =
            font.map { CTFontCopyPostScriptName($0) as String == preset.fontName } ?? false
        check(
            usesOriginalFont && renderer.rainSourceByScalar.count == count
                && renderer.rainSourceByScalar.keys.allSatisfy { glyph($0) != nil }
                && previousRaster !== glyph(rainKey),
            "\(preset.title) rebuilds all preset rasters using the original bundled font")
        let cached = glyph(rainKey)
        view.applyWallpaperOptions(options)
        check(
            cached != nil && cached === glyph(rainKey) && cached === glyph(rainKey, bold: true),
            "\(preset.title) reuses cached artwork across unchanged options and font weights")
    }
    options.rainGlyphSet = .custom
    options.characters = "カ"
    view.applyWallpaperOptions(options)
    check(
        glyph(UnicodeScalar(0xF0001)!) == nil && glyph(rainKey) != nil,
        "returning to custom rain removes stale film-preset glyphs")
    var capturedOptions = MatrixScreenSaverOptions()
    capturedOptions.neoMessageSceneEnabled = false
    capturedOptions.cmdSceneEnabled = true
    capturedOptions.numberSceneEnabled = false
    capturedOptions.commands = ["printf '\\303\\251'"]
    capturedOptions.neoMessageSpeedFactor = 100
    capturedOptions.scanLinesIntensity = 0
    capturedOptions.rainGlyphSet = .custom
    capturedOptions.rainFonts = ["Menlo"]
    let container = NSView(frame: view.frame)
    container.addSubview(view)
    defer { view.removeFromSuperview() }
    view.startAnimation()
    view.applyWallpaperOptions(capturedOptions)
    let renderer: NativeMatrixRenderer? = stored("nativeRenderer", in: view)
    let captured = eventually(8) {
        view.animateOneFrame()
        return renderer?[NativeMatrixRenderer.contentMargin, NativeMatrixRenderer.contentMargin]
            .scalar == "é"
    }
    check(captured, "command output reaches the active native view before raster comparison")
    let fallbackPixels = pixels(of: view)
    capturedOptions.characters = "é"
    view.applyWallpaperOptions(capturedOptions)
    check(
        captured && fallbackPixels != nil && fallbackPixels == pixels(of: view),
        "captured Unicode text matches glyphs explicitly included in the rain character cache")
    view.stopAnimation()
}

/// Checks the active document, native tabs and footer at each tab's fitting size.
private func checkOptionsLayout(in window: NSWindow) {
    let content = window.contentView!
    content.layoutSubtreeIfNeeded()
    guard let tabs = descendants(of: content).compactMap({ $0 as? NSTabView }).first else {
        check(false, "options organize settings into native tabs")
        return
    }
    check(
        tabs.tabViewItems.map(\.label) == ["General", "Intro scenes", "Rain"],
        "options retain all three native tabs")
    let general = tabs.tabViewItems[0].view!
    let rain = tabs.tabViewItems[2].view!
    check(
        buttons(in: general).contains { $0.title == "Twinkling effect" }
            && !buttons(in: rain).contains { $0.title == "Twinkling effect" },
        "twinkle belongs to shared settings because it affects rain and trace")
    check(
        !descendants(of: general).contains { $0.accessibilityLabel() == "Font" }
            && descendants(of: rain).contains { $0.accessibilityLabel() == "Font" }
            && descendants(of: rain).contains { $0.accessibilityLabel() == "Custom glyphs" },
        "rain owns its font and custom glyph controls")
    let ok = buttons(in: content).first { $0.title == "OK" }
    let reset = buttons(in: content).first { $0.title == "Restore Defaults" }
    check(window.defaultButtonCell === ok?.cell, "OK uses the standard Return shortcut")
    check(!window.styleMask.contains(.resizable), "options size adjusts without manual resizing")
    var windowHeights: [CGFloat] = []
    var documentHeights: [CGFloat] = []
    var viewportHeights: [CGFloat] = []
    for item in tabs.tabViewItems {
        tabs.selectTabViewItem(item)
        content.layoutSubtreeIfNeeded()
        let scroll = item.view as? NSScrollView
        let page = scroll?.documentView ?? item.view!
        let stack = page.subviews.first as? NSStackView
        let controls = descendants(of: page).compactMap { $0 as? NSControl }
        windowHeights.append(window.frame.height)
        documentHeights.append(page.bounds.height)
        viewportHeights.append(scroll?.contentSize.height ?? page.bounds.height)
        check(
            tabs.enclosingScrollView == nil && scroll?.frame == tabs.contentRect
                && page.bounds.width >= tabs.contentRect.width - 1
                && scroll?.hasHorizontalScroller
                    == (page.bounds.width > tabs.contentRect.width + 0.5)
                && scroll?.accessibilityLabel()?.contains(item.label) == true,
            "\(item.label) keeps scrolling inside its labeled native viewport")
        check(
            !controls.isEmpty
                && controls.allSatisfy { page.bounds.contains($0.convert($0.bounds, to: page)) },
            "\(item.label) keeps every control and help label inside its document")
        if let stack {
            let stackFrame = stack.convert(stack.bounds, to: page)
            let top = page.isFlipped ? stackFrame.minY : page.bounds.maxY - stackFrame.maxY
            let bottom = page.isFlipped ? page.bounds.maxY - stackFrame.maxY : stackFrame.minY
            check(
                abs(top - 16) <= 1 && abs(bottom - 16) <= 1,
                "\(item.label) document fits its content with consistent top and bottom padding")
            let sections = stack.arrangedSubviews
            check(
                zip(sections, sections.dropFirst()).allSatisfy {
                    stack.isFlipped
                        ? $0.frame.maxY <= $1.frame.minY : $0.frame.minY >= $1.frame.maxY
                },
                "\(item.label) sections do not overlap")
        }
        if let scroll {
            let viewport = scroll.documentVisibleRect
            check(
                (page.isFlipped ? abs(viewport.minY) : abs(page.bounds.maxY - viewport.maxY)) <= 1
                    && viewport.height <= page.bounds.height + 1,
                "\(item.label) starts at the top with a viewport no taller than its document")
        }
        check(
            [ok, reset].allSatisfy { button in
                button.map {
                    $0.enclosingScrollView == nil
                        && content.bounds.contains($0.convert($0.bounds, to: content))
                } == true
            } && reset?.superview === ok?.superview
                && (reset?.frame.maxX ?? .infinity) <= (ok?.frame.minX ?? 0),
            "\(item.label) keeps Restore Defaults and OK visible below the tabs")
    }
    let screen = window.screen ?? NSScreen.main
    let fixedHeight = windowHeights[0] - viewportHeights[0]
    if let screen, screen.visibleFrame.height >= (documentHeights.max() ?? 0) + fixedHeight {
        check(
            windowHeights[2] > windowHeights[0] && windowHeights[1] > windowHeights[0]
                && abs(
                    (windowHeights[2] - windowHeights[0])
                        - (documentHeights[2] - documentHeights[0])) <= 2,
            "General is shorter than Intro scenes and Rain; height follows the active content")
    }
    if let screen {
        check(
            abs(tabs.frame.width - min(640, screen.visibleFrame.width - 40)) <= 1
                && (windowHeights.max() ?? .infinity) <= screen.visibleFrame.height + 1,
            "the dialog retains the 640-point tab width where it fits and stays within the display")
    }
    if let forever = buttons(in: rain).first(where: { $0.title == "Run forever" }),
        let seconds = descendants(of: rain).compactMap({ $0 as? NSTextField }).first(where: {
            $0.accessibilityLabel() == "Rain duration in seconds"
        })
    {
        forever.performClick(nil)
        check(seconds.isEnabled, "rain duration becomes editable when Run forever is off")
        forever.performClick(nil)
        check(!seconds.isEnabled, "rain duration is disabled again when Run forever is on")
    }
    tabs.selectTabViewItem(at: 0)
}

/// Forces overflow with a wrapping wallpaper notice on the current display and checks recovery.
private func optionsNoticeLayoutTests() {
    var updates: [MatrixScreenSaverOptions] = []
    let controller = MatrixScreenSaverOptionsSheetController { updates.append($0) }
    controller.onScreenSaverAction = {}
    controller.prepare(using: MatrixScreenSaverOptions())
    let window = controller.configureSheet()
    window.center()
    window.makeKeyAndOrderFront(nil)
    defer { window.close() }
    guard let screen = window.screen ?? NSScreen.main, let content = window.contentView,
        let tabs = descendants(of: content).compactMap({ $0 as? NSTabView }).first,
        let notice: NSTextField = stored("installationMessage", in: controller),
        let speed: NSTextField = stored("rainFallSpeedField", in: controller)
    else {
        check(false, "wallpaper options show native tabs and the installation notice")
        return
    }
    tabs.selectTabViewItem(at: 2)
    let compactHeight = window.frame.height
    check(
        replaceOptionsText(speed, with: "2,5"), "Rain starts editing before the banner is resized")
    let editor = speed.currentEditor() as? NSTextView
    let selection = NSRange(location: 1, length: 1)
    editor?.setSelectedRange(selection)
    controller.updateScreenSaverNotice(
        message: "Screen saver isn’t installed.", actionTitle: "Install Screen Saver",
        isEnabled: true)
    let viewport = tabs.selectedTabViewItem?.view as? NSScrollView
    let shortHeight = window.frame.height
    let shortNoticeHeight = notice.frame.height
    let shortViewportHeight = viewport?.contentSize.height ?? 0
    let extraLines = max(6, Int((screen.visibleFrame.height - shortHeight) / 17) + 8)
    let longNotice = Array(repeating: "Screen saver isn’t installed.", count: extraLines)
        .joined(separator: "\n")
    controller.updateScreenSaverNotice(
        message: longNotice, actionTitle: "Install Screen Saver", isEnabled: true)
    let longHeight = window.frame.height
    check(
        shortHeight >= compactHeight && notice.frame.height > shortNoticeHeight
            && (longHeight > shortHeight
                || (viewport?.contentSize.height ?? 0) < shortViewportHeight)
            && screen.visibleFrame.insetBy(dx: -1, dy: -1).contains(window.frame),
        "a still-visible wrapping notice refits the window within the display")
    check(
        editor != nil && speed.currentEditor() === editor && editor?.string == "2,5"
            && editor?.selectedRange() == selection && updates.isEmpty,
        "refitting the notice preserves the active field editor, draft, and selection")
    tabs.selectTabViewItem(at: 1)
    tabs.selectTabViewItem(at: 2)
    check(
        speed.stringValue == "2.5" && updates.map(\.rainFallSpeed) == [2.5],
        "leaving Rain commits the preserved draft exactly once")
    if let viewport, let document = viewport.documentView {
        let ok = buttons(in: content).first { $0.title == "OK" }
        let restore = buttons(in: content).first { $0.title == "Restore Defaults" }
        check(
            viewport.contentSize.height < document.bounds.height && tabs.enclosingScrollView == nil,
            "the capped window scrolls the complete Rain page beneath the native tab strip")
        let bottom = NSPoint(
            x: 0, y: document.isFlipped ? document.bounds.maxY : document.bounds.minY)
        viewport.contentView.scroll(to: document.convert(bottom, to: viewport.contentView))
        viewport.reflectScrolledClipView(viewport.contentView)
        let visible = viewport.documentVisibleRect
        check(
            (document.isFlipped ? abs(visible.maxY - document.bounds.maxY) : abs(visible.minY)) <= 1
                && [ok, restore].allSatisfy { button in
                    button.map {
                        $0.enclosingScrollView == nil
                            && content.bounds.contains($0.convert($0.bounds, to: content))
                    } == true
                },
            "the bottom of Rain and the fixed footer are reachable at the same time")
        controller.updateScreenSaverNotice(
            message: longNotice + "\nOpen System Settings to finish.",
            actionTitle: "Install Screen Saver", isEnabled: true)
        let refitted = viewport.documentVisibleRect
        check(
            (document.isFlipped
                ? abs(visible.minY - refitted.minY) : abs(visible.maxY - refitted.maxY))
                <= 1,
            "refitting a scrolled tab preserves its distance from the top")
        tabs.selectTabViewItem(at: 1)
        tabs.selectTabViewItem(at: 2)
        let top = viewport.documentVisibleRect
        check(
            (document.isFlipped ? abs(top.minY) : abs(top.maxY - document.bounds.maxY)) <= 1
                && updates.count == 1,
            "switching back to Rain aligns the viewport to the top without applying settings")
    } else {
        check(false, "Rain has a page-only scroll viewport in a screen-capped window")
    }
    controller.updateScreenSaverNotice(message: nil, actionTitle: "", isEnabled: false)
    check(
        window.frame.height == compactHeight && updates.count == 1,
        "hiding the installation notice restores the selected page’s fitting height")
}

extension NSScreen {
    /// Supplies a narrow work area while the synchronous options fixture has this method installed.
    @objc fileprivate func narrowOptionsTestVisibleFrame() -> NSRect {
        let actual = narrowOptionsTestVisibleFrame()
        return NSRect(x: actual.midX - 200, y: actual.midY - 270, width: 400, height: 540)
    }
}

/// Scrolls each native page in a 400-point work area and checks control and footer reachability.
private func narrowOptionsLayoutTests() {
    let screen = NSScreen.self
    guard
        let visibleFrame = class_getInstanceMethod(
            screen, #selector(getter: NSScreen.visibleFrame)),
        let narrowFrame = class_getInstanceMethod(
            screen, #selector(NSScreen.narrowOptionsTestVisibleFrame))
    else {
        check(false, "the narrow options fixture can simulate a 400-point display")
        return
    }
    method_exchangeImplementations(visibleFrame, narrowFrame)
    defer { method_exchangeImplementations(visibleFrame, narrowFrame) }

    let controller = MatrixScreenSaverOptionsSheetController { _ in
        check(false, "scrolling the narrow options dialog does not apply settings")
    }
    controller.prepare(using: MatrixScreenSaverOptions())
    let window = controller.configureSheet()
    window.makeKeyAndOrderFront(nil)
    defer { window.close() }
    guard let content = window.contentView,
        let visible = (window.screen ?? NSScreen.main)?.visibleFrame,
        let tabs = descendants(of: content).compactMap({ $0 as? NSTabView }).first
    else {
        check(false, "the narrow options window contains native tabs")
        return
    }
    for item in tabs.tabViewItems {
        tabs.selectTabViewItem(item)
        guard let scroll = item.view as? NSScrollView, let document = scroll.documentView else {
            check(false, "\(item.label) has a page viewport in the narrow options window")
            continue
        }
        let controls = descendants(of: document).compactMap { $0 as? NSControl }
            .filter { !$0.isHiddenOrHasHiddenAncestor }
        let allReachable =
            !controls.isEmpty
            && controls.allSatisfy { control in
                let bounds = control.bounds
                guard !bounds.isEmpty else { return false }
                // Opposite corners may be visible at different positions for full-width help labels.
                let corners = [bounds.origin, NSPoint(x: bounds.maxX, y: bounds.maxY)]
                return corners.allSatisfy { corner in
                    var target = control.convert(corner, to: scroll.contentView)
                    target.x -= scroll.contentSize.width / 2
                    target.y -= scroll.contentSize.height / 2
                    scroll.contentView.scroll(to: target)
                    let visibleControl = control.visibleRect
                    return !visibleControl.isEmpty
                        && visibleControl.insetBy(dx: -1, dy: -1).contains(corner)
                }
            }
        check(allReachable, "scrolling brings every \(item.label) control into view at 400 points")
        let footer = buttons(in: content).filter { ["Restore Defaults", "OK"].contains($0.title) }
        check(
            visible.width == 400 && visible.insetBy(dx: -1, dy: -1).contains(window.frame)
                && tabs.enclosingScrollView == nil && footer.count == 2
                && footer.allSatisfy { button in
                    button.enclosingScrollView == nil
                        && content.bounds.contains(button.convert(button.bounds, to: content))
                },
            "\(item.label) leaves native tabs and the footer on the 400-point display")
        if item.label == "Rain" {
            let requiredControls = [
                "Font", "Reset font to default", "Custom glyphs", "Reset custom glyphs",
            ]
            check(
                requiredControls.allSatisfy { label in
                    controls.contains { $0.accessibilityLabel() == label }
                },
                "Rain retains both complete fixed-width rows on the narrow display")
            let rightToLeft = document.userInterfaceLayoutDirection == .rightToLeft
            let trailingX = rightToLeft ? document.bounds.minX : document.bounds.maxX
            scroll.contentView.scroll(
                to: document.convert(
                    NSPoint(x: trailingX, y: document.bounds.minY), to: scroll.contentView))
            let offset = scroll.documentVisibleRect.minX
            NotificationCenter.default.post(
                name: NSApplication.didChangeScreenParametersNotification, object: NSApp)
            check(
                scroll.hasHorizontalScroller && abs(scroll.documentVisibleRect.minX - offset) <= 1,
                "refitting narrow Rain preserves its horizontal scroll position")
            tabs.selectTabViewItem(at: 0)
            tabs.selectTabViewItem(item)
            let visible = scroll.documentVisibleRect
            let leadingOffset =
                rightToLeft
                ? document.bounds.maxX - visible.maxX : visible.minX - document.bounds.minX
            check(
                abs(visible.minX - offset) > 1 && abs(leadingOffset) <= 1,
                "switching back to Rain resets horizontal scrolling to the leading edge")
        }
    }
}

/// Exercises scene ownership and actions without reaching into controller storage.
private func checkSceneOptions(
    _ controller: MatrixScreenSaverOptionsSheetController, options: MatrixScreenSaverOptions,
    readOptions: () -> MatrixScreenSaverOptions
) {
    let window = controller.configureSheet()
    let tabs = descendants(of: window.contentView!).compactMap { $0 as? NSTabView }.first!
    let page = tabs.tabViewItems.first { $0.label == "Intro scenes" }!.view!
    tabs.selectTabViewItem(at: 1)
    let groups = descendants(of: page).compactMap { $0 as? NSBox }
    check(groups.count == 3, "intro scenes have three native fieldsets")
    guard groups.count == 3 else { return }
    let titles = ["Show Neo message", "Run custom commands", "Show trace program"]
    check(
        groups.map { buttons(in: $0).first?.title ?? "" } == titles,
        "fieldsets follow Neo, custom, trace playback order")
    for group in groups {
        let controls = descendants(of: group).compactMap { $0 as? NSControl }
        check(
            controls.allSatisfy { group.bounds.contains($0.convert($0.bounds, to: group)) },
            "fieldset keeps its controls inside native bounds")
        let stacks = descendants(of: group).compactMap { $0 as? NSStackView }.filter {
            $0.orientation == .vertical
        }
        check(
            stacks.allSatisfy { stack in
                zip(stack.arrangedSubviews, stack.arrangedSubviews.dropFirst()).allSatisfy {
                    $0.frame.minY >= $1.frame.maxY
                }
            }, "fieldset rows do not overlap")
    }
    let labels = descendants(of: groups[1]).compactMap { $0 as? NSTextField }
    check(
        labels.contains {
            $0.isEditable && $0.accessibilityLabel() == "Command output hold in seconds"
                && $0.stringValue == "4.5"
        }
            && !labels.contains {
                $0.stringValue == "Typing speed" || $0.accessibilityLabel() == "Custom typing speed"
            },
        "custom fieldset replaces independent typing speed with an output hold control")
    check(
        labels.contains { $0.stringValue == "Commands" },
        "custom group has a separate Commands editor row")
    check(
        descendants(of: groups[0]).compactMap { $0 as? NSTextField }.contains {
            $0.stringValue == "Lines"
        },
        "Neo fieldset owns its Lines editor")
    let speed = descendants(of: page).compactMap { $0 as? NSTextField }.first {
        $0.isEditable && $0.stringValue == "2"
    }!
    check(
        !groups.contains { speed.isDescendant(of: $0) },
        "shared typing speed is outside the fieldsets")
    for (index, group) in groups.enumerated() {
        let toggle = buttons(in: group).first { $0.title == titles[index] }!
        let editors = descendants(of: group).compactMap { $0 as? NSControl }.filter {
            $0 !== toggle && (($0 as? NSTextField)?.isEditable == true || $0 is NSButton)
        }
        let initiallyOn = toggle.state == .on
        let otherEditors = groups.filter { $0 !== group }.flatMap { descendants(of: $0) }.compactMap
        { $0 as? NSControl }
        let otherStates = otherEditors.map(\.isEnabled)
        check(
            toggle.isEnabled && editors.allSatisfy { $0.isEnabled == initiallyOn },
            "scene \(index) prepare initializes child enablement")
        toggle.performClick(nil)
        check(
            toggle.isEnabled && editors.allSatisfy { $0.isEnabled != initiallyOn }
                && speed.isEnabled,
            "scene \(index) toggle changes only its editable descendants")
        check(
            otherEditors.map(\.isEnabled) == otherStates,
            "scene \(index) toggle leaves other fieldsets unchanged")
        toggle.performClick(nil)
    }
    let name = descendants(of: groups[0]).compactMap { $0 as? NSTextField }.first { $0.isEditable }!
    check(name.stringValue == options.name, "scene toggles retain the Neo name")
    let customEdit = buttons(in: groups[1]).first { $0.title == "Edit…" }!
    customEdit.performClick(nil)
    if let editor = window.attachedSheet {
        let table = descendants(of: editor.contentView!).compactMap { $0 as? NSTableView }.first
        check(table != nil, "custom commands use the same editable row list as Neo messages")
        check(
            descendants(of: editor.contentView!).compactMap { $0 as? NSTextField }.contains {
                $0.stringValue.contains("host's permissions")
                    && $0.stringValue.contains("screen is locked")
            }, "command editor retains its security warning")
        if let table {
            func field(_ row: Int) -> NSTextField {
                (table.view(atColumn: 1, row: row, makeIfNecessary: true) as! NSTableCellView)
                    .textField!
            }
            func values() -> [String] { (0..<table.numberOfRows).map { field($0).stringValue } }
            check(values() == options.commands, "scene toggles retain commands")
            let add = buttons(in: editor.contentView!).first { $0.title == "+" }!
            add.performClick(nil)
            field(table.numberOfRows - 1).stringValue = "printf added"
            field(0).stringValue = "printf edited"
            let drag = CommandRowDrag(source: table)
            drag.draggingPasteboard.writeObjects([
                controller.tableView(table, pasteboardWriterForRow: table.numberOfRows - 1)!
            ])
            let moved = controller.tableView(table, acceptDrop: drag, row: 0, dropOperation: .above)
            check(
                moved && values().first == "printf added"
                    && values().dropFirst().first == "printf edited",
                "dragging commands changes execution order and preserves edits")
            check(readOptions().commands == options.commands, "command drafts do not apply")
            buttons(in: editor.contentView!).first { $0.title == "Cancel" }!.performClick(nil)
            customEdit.performClick(nil)
            check(
                values() == options.commands,
                "command editor Cancel discards adds, edits, and reordering")
            for _ in 0..<table.numberOfRows {
                (table.view(atColumn: 2, row: 0, makeIfNecessary: true) as! NSButton).performClick(
                    nil)
            }
            check(table.numberOfRows == 0, "command list permits removing the last command")
            add.performClick(nil)
            field(0).stringValue = "printf 'accepted & unchanged'"
            buttons(in: editor.contentView!).first { $0.title == "OK" }!.performClick(nil)
            customEdit.performClick(nil)
            check(
                values() == ["printf 'accepted & unchanged'"]
                    && readOptions().commands == ["printf 'accepted & unchanged'"],
                "command editor OK applies the accepted shell syntax immediately")
            for _ in 0...MatrixScreenSaverOptions.maxCommandCount { add.performClick(nil) }
            check(
                table.numberOfRows == MatrixScreenSaverOptions.maxCommandCount && !add.isEnabled,
                "command list supports twenty commands without using Neo's ten-line limit")
            buttons(in: editor.contentView!).first { $0.title == "Cancel" }!.performClick(nil)
        } else {
            buttons(in: editor.contentView!).first { $0.title == "Cancel" }!.performClick(nil)
        }
        buttons(in: groups[0]).first { $0.title == "Edit…" }!.performClick(nil)
        if let neoEditor = window.attachedSheet,
            let neoTable = descendants(of: neoEditor.contentView!).compactMap({ $0 as? NSTableView }
            ).first
        {
            check(
                neoTable.numberOfRows == options.neoMessageLines.count
                    && buttons(in: neoEditor.contentView!).contains {
                        $0.title == "Reset lines" && !$0.isHidden
                    },
                "opening Neo after commands retains its own lines and reset action")
            buttons(in: neoEditor.contentView!).first { $0.title == "Cancel" }!.performClick(nil)
        }
    } else {
        check(false, "custom Edit opens a native editor sheet")
    }
    let originalSize = window.contentView!.bounds.size
    buttons(in: window.contentView!).first { $0.title == "Restore Defaults" }?.performClick(nil)
    check(readOptions() == MatrixScreenSaverOptions(), "Restore Defaults applies the full snapshot")
    check(
        window.contentView!.bounds.size == originalSize,
        "Restore Defaults preserves the fixed window size")
    check(
        buttons(in: groups[0]).first!.state == .on && name.isEnabled
            && buttons(in: groups[1]).first!.state == .off && !customEdit.isEnabled
            && buttons(in: groups[2]).first!.state == .on && speed.isEnabled,
        "Reset restores scene enablement and leaves shared speed editable")
    controller.prepare(using: options)
    check(
        window.contentView!.bounds.size == originalSize,
        "refreshing options preserves the fixed window size")
    tabs.selectTabViewItem(at: 0)
}

/// Supplies the native table's own drag payload without synthesizing mouse events.
private final class CommandRowDrag: NSObject, NSDraggingInfo {
    /// Private pasteboard carrying the row produced by the real data source.
    let draggingPasteboard = NSPasteboard.withUniqueName()
    /// Only the originating table may reorder its rows.
    let draggingSource: Any?
    /// Creates a local table drag.
    init(source: NSTableView) { draggingSource = source }
    /// Releases the test pasteboard when the drag ends.
    deinit { draggingPasteboard.releaseGlobally() }
    var draggingDestinationWindow: NSWindow? { nil }
    var draggingSourceOperationMask: NSDragOperation { .move }
    var draggingLocation: NSPoint { .zero }
    var draggedImageLocation: NSPoint { .zero }
    var draggedImage: NSImage? { nil }
    var draggingSequenceNumber: Int { 0 }
    var draggingFormation: NSDraggingFormation = .none
    var animatesToDestination = false
    var numberOfValidItemsForDrop = 1
    var springLoadingHighlight: NSSpringLoadingHighlight { .none }
    func slideDraggedImage(to screenPoint: NSPoint) {}
    override func namesOfPromisedFilesDropped(atDestination dropDestination: URL) -> [String]? {
        nil
    }
    func resetSpringLoading() {}
    func enumerateDraggingItems(
        options enumOpts: NSDraggingItemEnumerationOptions, for view: NSView?,
        classes classArray: [AnyClass], searchOptions: [NSPasteboard.ReadingOptionKey: Any],
        using block: (NSDraggingItem, Int, UnsafeMutablePointer<ObjCBool>) -> Void
    ) {}
}

/// Traverses the native hierarchy, including labels and editable controls.
private func descendants(of view: NSView) -> [NSView] {
    view.subviews.flatMap { [$0] + descendants(of: $0) }
}

/// Finds actual controls so integration checks use the native UI action, not private methods.
private func buttons(in view: NSView) -> [NSButton] {
    (view as? NSButton).map { [$0] } ?? view.subviews.flatMap { buttons(in: $0) }
}
