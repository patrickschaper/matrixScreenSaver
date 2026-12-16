/// Validation limits shared between NativeMatrixRenderer and MatrixScreenSaverOptions.
/// Foundation-only so this file can be compiled without AppKit or ScreenSaver.framework.
enum MatrixRendererLimits {
    static let minimumRainDensity: Double = 0.0001
    /// Legacy fall speed, used when no valid multiplier is provided.
    static let defaultRainFallSpeed = 1.0
    /// Slowest supported fall speed relative to normal speed.
    static let minimumRainFallSpeed = 0.1
    /// Fastest supported fall speed relative to normal speed.
    static let maximumRainFallSpeed = 4.0
    static let minimumFrameRate: Double = 0.0001
    static let maximumFrameRate: Double = 1000.0
    static let minimumErrorRate: Double = 0.0
    static let minimumNeoMessageSpeedFactor: Double = 0.0001

    /// Clamps a finite fall speed to the supported range and uses normal speed for nonfinite input.
    /// - Parameter value: Requested multiplier relative to normal speed.
    /// - Returns: The supported multiplier to use for rain animation.
    static func sanitizedRainFallSpeed(_ value: Double) -> Double {
        guard value.isFinite else { return defaultRainFallSpeed }
        return min(max(value, minimumRainFallSpeed), maximumRainFallSpeed)
    }
}
