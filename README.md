# Sea Depth

Live sea depth and ocean zone at your exact GPS position — as a web app and
a native iOS app.

| Directory | What it is |
| --- | --- |
| [`web/`](web/) | The original Next.js app (App Router, Tailwind). Deployable to Vercel. |
| [`ios/`](ios/) | Native SwiftUI port for iPhone. No server needed — see [`ios/README.md`](ios/README.md) for build & TestFlight instructions. |

Both show the same live readings — coordinates, place name, sea depth, and
the deepest ocean zone of the water column — from the same open data sources:
[EMODnet Bathymetry](https://emodnet.ec.europa.eu/en/bathymetry) and
[GEBCO](https://www.gebco.net/) for depth,
[Nominatim](https://nominatim.org/) and
[BigDataCloud](https://www.bigdatacloud.com/) for place names.

## Web

```bash
cd web
npm install
npm run dev
```

See [`web/README.md`](web/README.md) for details.

> **Deploying to Vercel:** after the monorepo restructure, set the project's
> **Root Directory** to `web` (Vercel dashboard → your project → Settings →
> Build & Deployment → Root Directory). Everything else stays the same.

## iOS

Open `ios/SeaDepth.xcodeproj` in Xcode 16+ and press Run — full instructions,
including the free on-device path and the TestFlight path, are in
[`ios/README.md`](ios/README.md).
