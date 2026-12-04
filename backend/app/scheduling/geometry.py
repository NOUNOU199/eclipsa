"""Geometric bounds for fixed J2000 targets over one UTC minute."""

from datetime import UTC, datetime, timedelta
from math import cos, degrees, radians

import ephem  # type: ignore[import-untyped]

from app.catalog import Target
from app.sites import Site

MINUTE = timedelta(minutes=1)
# During half a minute diurnal motion sweeps <0.126 degrees. Round up
# for solar/lunar apparent motion and numerical error. No refraction.
HALF_SWEEP = 0.14


class NightSky:
    def __init__(self, site: Site):
        self.observer = ephem.Observer()
        self.observer.lat = radians(site.lat)
        self.observer.lon = radians(site.lon)
        self.observer.elevation = site.elevationMeters or 0
        self.observer.pressure = 0
        self.sectors = site.horizonSectors

    def cells(
        self,
        target: Target,
        start: datetime,
        count: int,
        photo: bool,
        flip_minutes: int | None,
    ):
        star = ephem.FixedBody()
        star._ra = radians(target.raDegrees)
        star._dec = radians(target.decDegrees)
        star._epoch = ephem.J2000
        self.observer.date = start.astimezone(UTC).replace(tzinfo=None)
        transit = self.observer.next_transit(star).datetime().replace(tzinfo=UTC)
        previous = self.observer.previous_transit(star).datetime().replace(tzinfo=UTC)
        # Block the transit and the post-transit mount recovery for this target.
        self.observer.date = ephem.Date(transit.replace(tzinfo=None)) + ephem.minute
        following = self.observer.next_transit(star).datetime().replace(tzinfo=UTC)
        transits = (previous, transit, following)
        for i in range(count):
            at = start + i * MINUTE
            self.observer.date = (at + MINUTE / 2).replace(tzinfo=None)
            star.compute(self.observer)
            sun = ephem.Sun(self.observer)
            moon = ephem.Moon(self.observer)
            alt = degrees(star.alt)
            az = degrees(star.az)
            reason = None
            if alt <= HALF_SWEEP:
                reason = "belowHorizon"
            elif degrees(sun.alt) + HALF_SWEEP > (
                -18 if photo or target.objectType != "Star" else -12
            ):
                reason = "twilight"
            elif (
                any(
                    at < t + timedelta(minutes=flip_minutes or 0) and at + MINUTE > t
                    for t in transits
                )
                and flip_minutes is not None
            ):
                reason = "meridianFlip"
            else:
                # Bound the azimuth sweep near zenith, where azimuth changes rapidly.
                span = min(
                    180,
                    HALF_SWEEP
                    / max(0.0001, cos(radians(min(90, abs(alt) + HALF_SWEEP)))),
                )
                for sector in self.sectors:
                    width = sector.azimuthToDeg - sector.azimuthFromDeg
                    width = 360 if width == 360 else width % 360
                    if (az - sector.azimuthFromDeg + span) % 360 <= min(
                        360, width + 2 * span
                    ) and alt - HALF_SWEEP <= sector.minimumClearAltitudeDeg:
                        reason = "skyline"
                        break
            if (
                reason is None
                and target.objectType != "Star"
                and degrees(moon.alt) + HALF_SWEEP > 0
                and moon.phase >= 49.99
                and degrees(ephem.separation((moon.az, moon.alt), (star.az, star.alt)))
                < 20 + 2 * HALF_SWEEP
            ):
                reason = "moonContrast"
            yield reason
