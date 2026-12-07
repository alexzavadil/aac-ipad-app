import Foundation

/// Gate for the settings an adult changes, not the child (grid size, the speak-on-select switch).
///
/// TODO(US-14): the edit lock is not built yet. Replace `isUnlocked` with the real lock state
/// (for example a press-and-hold gesture or an optional PIN). Until then everything is unlocked,
/// so these controls are reachable from Settings. Every protected control already asks
/// `EditLock.isUnlocked`, so US-14 only has to change this one place.
enum EditLock {
    static var isUnlocked: Bool { true }
}
