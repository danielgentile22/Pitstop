import AppIntents
import SwiftUI
import WidgetKit

@main
struct PitstopControlsBundle: WidgetBundle {
    var body: some Widget {
        NearestBathroomControl()
    }
}

/// Control Center and Lock Screen button that runs `NearestBathroomIntent`.
struct NearestBathroomControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "com.danielgentile.GeoPoop.NearestBathroom") {
            ControlWidgetButton(action: NearestBathroomIntent()) {
                Label("Nearest Bathroom", systemImage: "toilet.fill")
            }
        }
        .displayName("Nearest Bathroom")
        .description("Directions to the best nearby bathroom.")
    }
}
