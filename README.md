# Sea Depth

Live sea depth and ocean zone at your exact GPS position. Built with Next.js (App Router), Tailwind CSS, and the Geist font.

Open it on your phone, allow location access, and it shows — updating in real time as you move:

- **Coordinates** — your precise GPS position (with accuracy)
- **Location** — where you are, in plain text
- **Depth** — the sea depth in meters at that point
- **Zone** — the deepest ocean zone the water column reaches (Epipelagic → Hadalpelagic)

## Data sources

Depth is looked up server-side from the most precise open bathymetry available, in order:

1. [EMODnet Bathymetry](https://emodnet.ec.europa.eu/en/bathymetry) — European waters, ≈115 m grid
2. [GEBCO 2020](https://www.gebco.net/) via [OpenTopoData](https://www.opentopodata.org/) — worldwide, ≈450 m grid

Location names come from [Nominatim](https://nominatim.org/) (OpenStreetMap), with [BigDataCloud](https://www.bigdatacloud.com/) as an open-water fallback (it names seas and oceans).

## Running

```bash
npm install
npm run dev
```

Then open http://localhost:3000.

> **Note:** browser geolocation requires a secure context — `localhost` works for development, but to use it from your phone you must serve the app over **HTTPS** (e.g. deploy to Vercel, or tunnel with `ngrok`/`cloudflared`).

## Ocean zones

| Depth | Zone |
| --- | --- |
| 0 – 200 m | Epipelagic (Sunlight zone) |
| 200 – 1,000 m | Mesopelagic (Twilight zone) |
| 1,000 – 4,000 m | Bathypelagic (Midnight zone) |
| 4,000 – 6,000 m | Abyssopelagic (Abyssal zone) |
| 6,000 – 11,000 m | Hadalpelagic (Hadal zone) |
