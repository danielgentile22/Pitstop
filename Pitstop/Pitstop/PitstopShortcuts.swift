import AppIntents

/// Siri phrases, Spotlight and the Shortcuts app entry for the nearest-bathroom action.
struct PitstopShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NearestBathroomIntent(),
            phrases: [
                "\(.applicationName)",
                "\(.applicationName) nearest bathroom",
                "Nearest bathroom in \(.applicationName)",
                "Find the nearest bathroom with \(.applicationName)",
                "Find a bathroom with \(.applicationName)",
                "\(.applicationName) emergency",
            ],
            shortTitle: "Nearest Bathroom",
            systemImageName: "toilet.fill"
        )
    }
}
