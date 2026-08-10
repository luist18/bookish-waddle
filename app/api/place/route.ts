import { NextRequest, NextResponse } from "next/server";

export const dynamic = "force-dynamic";

const USER_AGENT = "sea-depth-app/1.0 (personal project)";

interface NominatimAddress {
  village?: string;
  town?: string;
  city?: string;
  municipality?: string;
  county?: string;
  state?: string;
  country?: string;
}

/** OpenStreetMap Nominatim reverse geocoding — precise on/near land. */
async function fromNominatim(lat: number, lon: number): Promise<string | null> {
  const url = `https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=${lat}&lon=${lon}&zoom=14&accept-language=en`;
  const res = await fetch(url, {
    headers: { "User-Agent": USER_AGENT },
    signal: AbortSignal.timeout(6000),
    cache: "no-store",
  });
  if (!res.ok) return null;
  const data = (await res.json()) as { address?: NominatimAddress; error?: string };
  if (data.error || !data.address) return null;
  const a = data.address;
  const parts = [
    a.village ?? a.town ?? a.city ?? a.municipality,
    a.state ?? a.county,
    a.country,
  ].filter((p): p is string => Boolean(p));
  const unique = parts.filter((p, i) => parts.indexOf(p) === i);
  return unique.length > 0 ? unique.join(", ") : null;
}

/**
 * BigDataCloud reverse geocoding — keyless, and unlike Nominatim it also
 * names open-water areas (seas and oceans), which matters on a boat.
 */
async function fromBigDataCloud(lat: number, lon: number): Promise<string | null> {
  const url = `https://api.bigdatacloud.net/data/reverse-geocode-client?latitude=${lat}&longitude=${lon}&localityLanguage=en`;
  const res = await fetch(url, {
    signal: AbortSignal.timeout(6000),
    cache: "no-store",
  });
  if (!res.ok) return null;
  const data = (await res.json()) as {
    locality?: string;
    city?: string;
    principalSubdivision?: string;
    countryName?: string;
  };
  const parts = [data.locality || data.city, data.principalSubdivision, data.countryName].filter(
    (p): p is string => Boolean(p),
  );
  const unique = parts.filter((p, i) => parts.indexOf(p) === i);
  return unique.length > 0 ? unique.join(", ") : null;
}

export async function GET(request: NextRequest) {
  const lat = Number(request.nextUrl.searchParams.get("lat"));
  const lon = Number(request.nextUrl.searchParams.get("lon"));

  if (!Number.isFinite(lat) || !Number.isFinite(lon) || Math.abs(lat) > 90 || Math.abs(lon) > 180) {
    return NextResponse.json({ error: "Invalid coordinates" }, { status: 400 });
  }

  let name: string | null = null;
  try {
    name = await fromNominatim(lat, lon);
  } catch {
    // Nominatim unreachable — fall through.
  }
  if (!name) {
    try {
      name = await fromBigDataCloud(lat, lon);
    } catch {
      // BigDataCloud unreachable too.
    }
  }

  return NextResponse.json({ name: name ?? "Open water" });
}
