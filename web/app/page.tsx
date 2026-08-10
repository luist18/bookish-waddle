"use client";

import { useEffect, useRef, useState } from "react";
import { maxZoneForDepth } from "@/lib/zones";

interface Fix {
  lat: number;
  lon: number;
  accuracy: number;
}

interface DepthInfo {
  elevation: number;
  source: string;
  resolution: string;
}

/** Distance in meters between two coordinates (haversine). */
function distanceMeters(a: { lat: number; lon: number }, b: { lat: number; lon: number }) {
  const R = 6371000;
  const dLat = ((b.lat - a.lat) * Math.PI) / 180;
  const dLon = ((b.lon - a.lon) * Math.PI) / 180;
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos((a.lat * Math.PI) / 180) * Math.cos((b.lat * Math.PI) / 180) * Math.sin(dLon / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}

function formatCoord(value: number, positive: string, negative: string) {
  return `${Math.abs(value).toFixed(5)}° ${value >= 0 ? positive : negative}`;
}

// Re-query the APIs only after moving this far, checked on this cadence, to
// stay well within Nominatim/OpenTopoData rate limits while feeling live.
const REFETCH_DISTANCE_M = 20;
const POLL_INTERVAL_MS = 3000;

export default function Home() {
  const [fix, setFix] = useState<Fix | null>(null);
  const [geoError, setGeoError] = useState<string | null>(null);
  const [depth, setDepth] = useState<DepthInfo | null>(null);
  const [depthError, setDepthError] = useState(false);
  const [place, setPlace] = useState<string | null>(null);

  const latestFix = useRef<Fix | null>(null);
  const lastFetched = useRef<{ lat: number; lon: number } | null>(null);
  const fetching = useRef(false);

  useEffect(() => {
    if (!("geolocation" in navigator)) {
      setGeoError("Geolocation is not supported by this browser.");
      return;
    }

    const watchId = navigator.geolocation.watchPosition(
      (pos) => {
        const next: Fix = {
          lat: pos.coords.latitude,
          lon: pos.coords.longitude,
          accuracy: pos.coords.accuracy,
        };
        latestFix.current = next;
        setFix(next);
        setGeoError(null);
      },
      (err) => {
        setGeoError(
          err.code === err.PERMISSION_DENIED
            ? "Location access denied. Allow location for this site to see the sea depth."
            : "Unable to get your location. Make sure GPS is enabled.",
        );
      },
      { enableHighAccuracy: true, maximumAge: 0, timeout: 20000 },
    );

    async function refresh() {
      const current = latestFix.current;
      if (!current || fetching.current) return;
      if (lastFetched.current && distanceMeters(lastFetched.current, current) < REFETCH_DISTANCE_M)
        return;

      fetching.current = true;
      lastFetched.current = { lat: current.lat, lon: current.lon };
      const query = `lat=${current.lat}&lon=${current.lon}`;

      const [depthRes, placeRes] = await Promise.allSettled([
        fetch(`/api/depth?${query}`),
        fetch(`/api/place?${query}`),
      ]);

      if (depthRes.status === "fulfilled" && depthRes.value.ok) {
        setDepth(await depthRes.value.json());
        setDepthError(false);
      } else {
        setDepthError(true);
      }
      if (placeRes.status === "fulfilled" && placeRes.value.ok) {
        const data = await placeRes.value.json();
        setPlace(data.name);
      }
      fetching.current = false;
    }

    refresh();
    const interval = setInterval(refresh, POLL_INTERVAL_MS);

    return () => {
      navigator.geolocation.clearWatch(watchId);
      clearInterval(interval);
    };
  }, []);

  const depthMeters = depth ? -depth.elevation : null;
  const underwater = depthMeters !== null && depthMeters > 0;
  const zone = depthMeters !== null ? maxZoneForDepth(depthMeters) : null;

  return (
    <main className="flex flex-1 flex-col px-6 py-10 mx-auto w-full max-w-md">
      <header className="flex items-center gap-2 mb-12">
        <span className="relative flex h-2.5 w-2.5">
          {fix && (
            <span className="absolute inline-flex h-full w-full animate-ping rounded-full bg-emerald-400 opacity-75" />
          )}
          <span
            className={`relative inline-flex h-2.5 w-2.5 rounded-full ${
              fix ? "bg-emerald-500" : "bg-neutral-300"
            }`}
          />
        </span>
        <h1 className="text-xs font-medium uppercase tracking-[0.2em] text-neutral-500">
          Sea depth
        </h1>
      </header>

      {geoError ? (
        <p className="text-neutral-600">{geoError}</p>
      ) : !fix ? (
        <p className="text-neutral-400 animate-pulse">Locating…</p>
      ) : (
        <div className="flex flex-col gap-10">
          <section>
            <h2 className="text-xs uppercase tracking-[0.2em] text-neutral-400 mb-2">
              Coordinates
            </h2>
            <p className="font-mono text-lg tabular-nums">
              {formatCoord(fix.lat, "N", "S")}
              <br />
              {formatCoord(fix.lon, "E", "W")}
            </p>
            <p className="mt-1 text-xs text-neutral-400">±{Math.round(fix.accuracy)} m accuracy</p>
          </section>

          <section>
            <h2 className="text-xs uppercase tracking-[0.2em] text-neutral-400 mb-2">Location</h2>
            <p className="text-lg">{place ?? <span className="text-neutral-300">…</span>}</p>
          </section>

          <section>
            <h2 className="text-xs uppercase tracking-[0.2em] text-neutral-400 mb-2">Depth</h2>
            {depthMeters === null ? (
              depthError ? (
                <p className="text-neutral-500">Depth unavailable here.</p>
              ) : (
                <p className="text-neutral-300 animate-pulse text-5xl font-semibold">—</p>
              )
            ) : underwater ? (
              <>
                <p className="text-6xl font-semibold tabular-nums tracking-tight">
                  {depthMeters.toLocaleString("en-US", {
                    maximumFractionDigits: depthMeters < 10 ? 1 : 0,
                  })}
                  <span className="ml-2 text-3xl font-normal text-neutral-400">m</span>
                </p>
                <p className="mt-2 text-xs text-neutral-400">
                  below sea level · {depth!.source} ({depth!.resolution})
                </p>
              </>
            ) : (
              <>
                <p className="text-6xl font-semibold tabular-nums tracking-tight">
                  {Math.abs(depthMeters).toLocaleString("en-US", { maximumFractionDigits: 0 })}
                  <span className="ml-2 text-3xl font-normal text-neutral-400">m</span>
                </p>
                <p className="mt-2 text-xs text-neutral-400">
                  above sea level · {depth!.source} ({depth!.resolution})
                </p>
              </>
            )}
          </section>

          <section>
            <h2 className="text-xs uppercase tracking-[0.2em] text-neutral-400 mb-2">Zone</h2>
            {depthMeters === null ? (
              <p className="text-neutral-300">—</p>
            ) : zone ? (
              <>
                <p className="text-2xl font-medium">{zone.name}</p>
                <p className="mt-1 text-sm text-neutral-500">
                  {zone.commonName} · {zone.range}
                </p>
              </>
            ) : (
              <p className="text-2xl font-medium">On land</p>
            )}
          </section>
        </div>
      )}
    </main>
  );
}
