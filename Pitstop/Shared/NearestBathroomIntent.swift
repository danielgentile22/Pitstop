import AppIntents
import CoreLocation
import Observation

/// "Nearest bathroom": opens Pitstop and goes straight to directions to the place the emergency
/// button would pick. Compiled into the app and the controls extension so the Control can name it,
/// but `supportedModes` makes the system always run it in the app, which owns the store and location.
struct NearestBathroomIntent: AppIntent {
    static let title: LocalizedStringResource = "Nearest Bathroom"
    static let description = IntentDescription("Opens driving directions to the best nearby bathroom, ranked like the emergency button.")
    static let supportedModes: IntentModes = .foreground(.immediate)

    // The request lives on the main actor, where ContentView reads it.
    @MainActor
    func perform() async throws -> some IntentResult {
        // ContentView picks this up once the app is active, and shows its own alert on failure.
        NearestBathroomRequest.shared.isPending = true
        switch CLLocationManager().authorizationStatus {
        case .denied, .restricted:
            // Also fail in Siri and Shortcuts, where the app's alert may not be what the user sees.
            throw NearestBathroomError.locationDenied
        default:
            return .result()
        }
    }
}

enum NearestBathroomError: Error, CustomLocalizedStringResourceConvertible {
    case locationDenied

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .locationDenied:
            "Pitstop can't see your location. Turn on Location for Pitstop in Settings, then try again."
        }
    }
}

/// Hands a run of `NearestBathroomIntent` to the emergency flow in ContentView.
@Observable
final class NearestBathroomRequest {
    static let shared = NearestBathroomRequest()

    /// Set by the intent, cleared by ContentView when it starts the lookup. A flag rather than an
    /// event, so a run that cold-launches the app waits until ContentView exists.
    var isPending = false
}
