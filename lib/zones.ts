export interface OceanZone {
  name: string;
  commonName: string;
  range: string;
}

const ZONES: { max: number; zone: OceanZone }[] = [
  {
    max: 200,
    zone: {
      name: "Epipelagic",
      commonName: "Sunlight zone",
      range: "0 – 200 m",
    },
  },
  {
    max: 1000,
    zone: {
      name: "Mesopelagic",
      commonName: "Twilight zone",
      range: "200 – 1,000 m",
    },
  },
  {
    max: 4000,
    zone: {
      name: "Bathypelagic",
      commonName: "Midnight zone",
      range: "1,000 – 4,000 m",
    },
  },
  {
    max: 6000,
    zone: {
      name: "Abyssopelagic",
      commonName: "Abyssal zone",
      range: "4,000 – 6,000 m",
    },
  },
  {
    max: Infinity,
    zone: {
      name: "Hadalpelagic",
      commonName: "Hadal zone",
      range: "6,000 – 11,000 m",
    },
  },
];

/**
 * Returns the deepest (max) pelagic zone reached by a water column of the
 * given seafloor depth, or null when the point is at/above sea level.
 */
export function maxZoneForDepth(depthMeters: number): OceanZone | null {
  if (depthMeters <= 0) return null;
  return ZONES.find(({ max }) => depthMeters <= max)!.zone;
}
