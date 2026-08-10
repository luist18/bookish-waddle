import SwiftUI

struct ContentView: View {
    @State private var location = LocationProvider()
    @State private var model = DepthViewModel()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                header

                if let message = location.errorMessage {
                    Text(message)
                        .foregroundStyle(.secondary)
                } else if let fix = location.fix {
                    coordinatesSection(fix)
                    locationSection
                    depthSection
                    zoneSection
                } else {
                    LocatingIndicator()
                }
            }
            .frame(maxWidth: 448, alignment: .leading)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.vertical, 40)
        }
        .task {
            location.start()
            while !Task.isCancelled {
                if let fix = location.fix {
                    await model.refreshIfNeeded(for: fix)
                    try? await Task.sleep(for: DepthViewModel.pollInterval)
                } else {
                    try? await Task.sleep(for: .milliseconds(250))
                }
            }
        }
    }

    // MARK: - Sections

    private var header: some View {
        HStack(spacing: 10) {
            StatusDot(active: location.fix != nil)
            Text("Sea Depth")
                .textCase(.uppercase)
                .font(.caption.weight(.medium))
                .tracking(3)
                .foregroundStyle(.secondary)
        }
        .padding(.bottom, 8)
    }

    private func coordinatesSection(_ fix: Fix) -> some View {
        section("Coordinates") {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(coordinate(fix.latitude, "N", "S"))\n\(coordinate(fix.longitude, "E", "W"))")
                    .font(.system(.title3, design: .monospaced))
                    .lineSpacing(3)
                Text("±\(Int(fix.accuracy.rounded())) m accuracy")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var locationSection: some View {
        section("Location") {
            if let place = model.place {
                Text(place)
                    .font(.title3)
            } else {
                Text("…")
                    .font(.title3)
                    .foregroundStyle(.quaternary)
            }
        }
    }

    private var depthSection: some View {
        section("Depth") {
            if let depth = model.depth {
                let depthMeters = -depth.elevation
                let underwater = depthMeters > 0
                VStack(alignment: .leading, spacing: 8) {
                    depthReading(abs(depthMeters), underwater: underwater)
                    Text("\(underwater ? "below" : "above") sea level · \(depth.source) (\(depth.resolution))")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
            } else if model.depthUnavailable {
                Text("Depth unavailable here.")
                    .foregroundStyle(.secondary)
            } else {
                Text("—")
                    .font(.system(size: 56, weight: .semibold, design: .rounded))
                    .foregroundStyle(.quaternary)
            }
        }
    }

    private var zoneSection: some View {
        section("Zone") {
            if let depth = model.depth {
                if let zone = OceanZones.maxZone(forDepth: -depth.elevation) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(zone.name)
                            .font(.title2.weight(.medium))
                        Text("\(zone.commonName) · \(zone.range)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Text("On land")
                        .font(.title2.weight(.medium))
                }
            } else {
                Text("—")
                    .font(.title2)
                    .foregroundStyle(.quaternary)
            }
        }
    }

    // MARK: - Pieces

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .textCase(.uppercase)
                .font(.caption2.weight(.medium))
                .tracking(2.5)
                .foregroundStyle(.tertiary)
            content()
        }
    }

    private func depthReading(_ magnitude: Double, underwater: Bool) -> some View {
        // Shallow depths get one decimal (8.4 m matters when anchoring);
        // everything else rounds to whole meters.
        let fractionDigits = underwater && magnitude < 10 ? 1 : 0
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(magnitude, format: .number.precision(.fractionLength(0...fractionDigits)))
                .font(.system(size: 56, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText(value: magnitude))
                .animation(.snappy, value: magnitude)
            Text("m")
                .font(.system(size: 28, design: .rounded))
                .foregroundStyle(.secondary)
        }
    }

    private func coordinate(_ value: Double, _ positive: String, _ negative: String) -> String {
        String(format: "%.5f", abs(value)) + "° " + (value >= 0 ? positive : negative)
    }
}

/// The little "live" indicator next to the title: a solid dot with an
/// expanding ping ring while a GPS fix is coming in, gray otherwise.
private struct StatusDot: View {
    let active: Bool

    var body: some View {
        ZStack {
            if active {
                PingRing()
            }
            Circle()
                .fill(active ? AnyShapeStyle(.green) : AnyShapeStyle(.quaternary))
                .frame(width: 10, height: 10)
        }
        .accessibilityHidden(true)
    }
}

private struct PingRing: View {
    @State private var expanded = false

    var body: some View {
        Circle()
            .fill(.green)
            .frame(width: 10, height: 10)
            .scaleEffect(expanded ? 2.6 : 1)
            .opacity(expanded ? 0 : 0.6)
            .onAppear {
                withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) {
                    expanded = true
                }
            }
    }
}

private struct LocatingIndicator: View {
    var body: some View {
        Text("Locating…")
            .foregroundStyle(.secondary)
            .phaseAnimator([1.0, 0.35]) { view, opacity in
                view.opacity(opacity)
            } animation: { _ in
                .easeInOut(duration: 0.9)
            }
    }
}

#Preview {
    ContentView()
}
