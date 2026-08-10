import { NextRequest, NextResponse } from "next/server";

export const dynamic = "force-dynamic";

interface DepthResult {
  /** Elevation in meters relative to sea level (negative = below sea level). */
  elevation: number;
  source: string;
  resolution: string;
}

/**
 * EMODnet Bathymetry (European waters, ~115 m grid — the most precise open
 * bathymetry available for Europe). Returns elevation: negative below sea
 * level. Outside its coverage the API returns null values.
 */
async function fromEmodnet(lat: number, lon: number): Promise<DepthResult | null> {
  const url = `https://rest.emodnet-bathymetry.eu/depth_sample?geom=POINT(${lon}%20${lat})`;
  const res = await fetch(url, {
    signal: AbortSignal.timeout(6000),
    cache: "no-store",
  });
  if (!res.ok) return null;
  const data = (await res.json()) as { avg?: number | null };
  if (typeof data.avg !== "number" || Number.isNaN(data.avg)) return null;
  return {
    elevation: data.avg,
    source: "EMODnet Bathymetry",
    resolution: "≈115 m grid",
  };
}

/**
 * GEBCO global bathymetric grid via the OpenTopoData API (worldwide
 * coverage, ~450 m grid). Elevation is negative below sea level.
 */
async function fromGebco(lat: number, lon: number): Promise<DepthResult | null> {
  const url = `https://api.opentopodata.org/v1/gebco2020?locations=${lat},${lon}`;
  const res = await fetch(url, {
    signal: AbortSignal.timeout(8000),
    cache: "no-store",
  });
  if (!res.ok) return null;
  const data = (await res.json()) as {
    status?: string;
    results?: { elevation: number | null }[];
  };
  const elevation = data.results?.[0]?.elevation;
  if (data.status !== "OK" || typeof elevation !== "number") return null;
  return {
    elevation,
    source: "GEBCO 2020",
    resolution: "≈450 m grid",
  };
}

export async function GET(request: NextRequest) {
  const lat = Number(request.nextUrl.searchParams.get("lat"));
  const lon = Number(request.nextUrl.searchParams.get("lon"));

  if (!Number.isFinite(lat) || !Number.isFinite(lon) || Math.abs(lat) > 90 || Math.abs(lon) > 180) {
    return NextResponse.json({ error: "Invalid coordinates" }, { status: 400 });
  }

  let result: DepthResult | null = null;
  try {
    result = await fromEmodnet(lat, lon);
  } catch {
    // EMODnet unreachable — fall through to GEBCO.
  }
  if (!result) {
    try {
      result = await fromGebco(lat, lon);
    } catch {
      // GEBCO unreachable too.
    }
  }

  if (!result) {
    return NextResponse.json(
      { error: "No bathymetry data available for this location" },
      { status: 502 },
    );
  }

  return NextResponse.json(result);
}
