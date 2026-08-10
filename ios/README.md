# Sea Depth — iOS app

Native SwiftUI port of the Sea Depth web app. Same data, same minimal look:
live GPS position, place name, sea depth, and ocean zone, updating as you move.

Unlike the web app it needs **no server** — the phone queries the open data
providers directly:

- Depth: [EMODnet Bathymetry](https://emodnet.ec.europa.eu/en/bathymetry) (Europe, ≈115 m grid), falling back to [GEBCO 2020](https://www.gebco.net/) via [OpenTopoData](https://www.opentopodata.org/) (worldwide, ≈450 m grid)
- Place names: [Nominatim](https://nominatim.org/) (OpenStreetMap), falling back to [BigDataCloud](https://www.bigdatacloud.com/) for open water

## Requirements

- A Mac with **Xcode 16 or newer** (free, from the Mac App Store)
- An iPhone running **iOS 17 or newer**
- An Apple ID (a free one is enough to run on your own phone; TestFlight needs the paid Apple Developer Program)

## One-time project setup (do this first, either path)

1. Open `ios/SeaDepth.xcodeproj` in Xcode.
2. Select the **SeaDepth** target → **Signing & Capabilities** tab.
3. Sign in with your Apple ID if prompted (Xcode → Settings → Accounts → “+”).
4. Set **Team** to your personal team.
5. If Xcode complains the bundle identifier is taken, change
   `com.luis.seadepth` to anything unique (e.g. `com.<yourname>.seadepth`).
   That's the only setting you should need to touch.

## Path A — run it on your phone for free (no $99)

1. Plug in your iPhone (or pair it over Wi-Fi) and select it as the run
   destination in the toolbar.
2. Press **Run** (⌘R).
3. First time only:
   - On the phone, enable **Settings → Privacy & Security → Developer Mode**
     and restart when asked.
   - Trust your developer certificate under
     **Settings → General → VPN & Device Management**.
4. The app installs and runs. Allow location access when prompted.

> Free-team builds expire after **7 days** — just press Run again to
> re-install. Up to 3 apps at a time can be installed this way.

## Path B — TestFlight (needs the Apple Developer Program, $99/year)

1. **Enroll** at [developer.apple.com/programs/enroll](https://developer.apple.com/programs/enroll/)
   with the same Apple ID. Approval usually takes a day or two.
2. In Xcode, set **Team** to your (now paid) team on the SeaDepth target.
3. Create the app record at [App Store Connect](https://appstoreconnect.apple.com/)
   → **My Apps → “+” → New App**:
   - Platform: iOS · Name: Sea Depth (or any name) · Language: English
   - Bundle ID: the one from the project (register it when prompted)
   - SKU: anything, e.g. `seadepth`
4. Back in Xcode: select **Any iOS Device (arm64)** as destination, then
   **Product → Archive**.
5. When the Organizer opens: **Distribute App → TestFlight & App Store →
   Upload** and accept the defaults (Xcode manages signing).
6. In App Store Connect → your app → **TestFlight** tab:
   - Answer the **export compliance** question: the app only uses standard
     HTTPS → “None of the algorithms mentioned above” / not subject to
     export documentation.
   - Under **Internal Testing**, create a group and add yourself as tester.
7. Install the **TestFlight** app on your iPhone, accept the invite, install
   Sea Depth. Internal-tester builds need **no Apple review** and appear a few
   minutes after the upload finishes processing.

Later uploads: bump the build number (target → General → Build), archive,
upload again — TestFlight updates over the air.

### App Privacy note (needed before external testers / App Store release)

Internal TestFlight testing doesn't require it, but the privacy questionnaire
in App Store Connect is quick: the app uses **precise location**, for **app
functionality** only, **not linked to identity**, **no tracking**. Location is
only sent to the bathymetry/geocoding APIs to answer the lookup; nothing is
stored.

## Project layout

```
ios/
├── SeaDepth.xcodeproj        # open this
└── SeaDepth/
    ├── SeaDepthApp.swift     # entry point
    ├── ContentView.swift     # the single screen (header, coordinates, location, depth, zone)
    ├── LocationProvider.swift# CoreLocation → SwiftUI (@Observable)
    ├── DepthViewModel.swift  # fetch orchestration + 20 m / 3 s throttling
    ├── BathymetryService.swift # EMODnet → GEBCO depth lookup
    ├── GeocodingService.swift  # Nominatim → BigDataCloud place names
    ├── HTTP.swift            # small JSON GET helper
    ├── OceanZone.swift       # pelagic zone table
    └── Assets.xcassets       # app icon, accent color
```

The Xcode project uses a file-system-synchronized source group, so new files
dropped into `SeaDepth/` are picked up automatically — no project file edits.
