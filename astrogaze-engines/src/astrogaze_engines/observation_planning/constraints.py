"""Single-site feasibility and suitability; missing evidence contributes zero, not a bonus."""
from ..contracts import *
from ..astronomy.engine import solar_safe, DEEP


RELIABILITY={QualityFlag.VALID:1.,QualityFlag.PARTIAL:.5,QualityFlag.EXPERIMENTAL:.25,
             QualityFlag.STALE:0.,QualityFlag.UNKNOWN:0.,QualityFlag.OUT_OF_DOMAIN:0.,QualityFlag.UNAVAILABLE:0.}


def equipment_check(target,observer,equipment):
    reasons=[]; flags=[]
    technique=observer.technique
    if technique not in target.allowed_techniques: reasons.append("TECHNIQUE_INCOMPATIBLE")
    if not solar_safe(target,equipment): reasons.append("SOLAR_PROTECTION_REQUIRED")
    if technique==ObservingTechnique.VISUAL_TELESCOPE and equipment.instrument_type!="telescope": reasons.append("TELESCOPE_REQUIRED")
    if technique==ObservingTechnique.BINOCULAR and equipment.instrument_type!="binoculars": reasons.append("BINOCULARS_REQUIRED")
    if target.min_aperture_mm and (equipment.aperture_mm is None or equipment.aperture_mm<target.min_aperture_mm): reasons.append("APERTURE_INSUFFICIENT_OR_UNKNOWN")
    if technique==ObservingTechnique.ASTROPHOTOGRAPHY:
        if equipment.instrument_type not in {"telescope","camera"}: reasons.append("CAMERA_OR_TELESCOPE_REQUIRED")
        if equipment.exposure_seconds is None: reasons.append("EXPOSURE_DURATION_REQUIRED")
        if equipment.mount_type=="unknown": reasons.append("MOUNT_INFORMATION_REQUIRED")
        if equipment.exposure_seconds and equipment.exposure_seconds>30 and equipment.tracking is not True: reasons.append("TRACKING_REQUIRED")
        if equipment.mount_type=="equatorial" and equipment.meridian_flip_required is None: reasons.append("FLIP_REQUIREMENT_UNKNOWN")
    if equipment.mount_type=="unknown": flags.append("MOUNT_UNKNOWN")
    if equipment.mount_type=="equatorial" and equipment.meridian_flip_required is True and equipment.meridian_flip_minutes<=0:
        reasons.append("FLIP_DURATION_REQUIRED")
    if equipment.aperture_mm is None and equipment.instrument_type!="none": flags.append("APERTURE_UNKNOWN")
    if equipment.slew_speed_deg_s is None and equipment.instrument_type!="none": flags.append("SLEW_SPEED_UNKNOWN_CONSERVATIVE_5_MIN_ALLOWANCE")
    return reasons,flags


def environment_at(instant,weather,equipment,observer,conditions,as_of_utc,policy=None):
    policy=policy or ConditionsPolicy()
    matches=[w for w in weather if w.interval.start_utc<=instant<w.interval.end_utc
             and (w.provenance.retrieved_at_utc is None or w.provenance.retrieved_at_utc<=as_of_utc)]
    if not matches: return 0.,0.,[],["WEATHER_PENDING","SEEING_UNKNOWN","TRANSPARENCY_UNKNOWN"]
    snapshot=max(matches,key=lambda w:(w.provenance.issued_at_utc or w.provenance.retrieved_at_utc or as_of_utc,
                                        w.provenance.retrieved_at_utc or as_of_utc))
    assessment=conditions.assess(snapshot,as_of_utc)
    reasons=[]; flags=[]
    risks=assessment.risks
    trusted_current=(assessment.freshness.status=="FRESH"
                     and assessment.coverage.status in {"COVERED","NOT_PROVIDED"}
                     and assessment.weather_kind!="UNKNOWN")
    if not trusted_current:
        flags.append("WEATHER_NOT_CONFIRMED")
        if assessment.freshness.status=="STALE": flags.append("WEATHER_STALE")
        elif assessment.freshness.status=="FUTURE": flags.append("WEATHER_NOT_YET_AVAILABLE")
        elif assessment.freshness.status=="UNKNOWN": flags.append("WEATHER_FRESHNESS_UNKNOWN")
    if assessment.coverage.status=="OUTSIDE": flags.append("WEATHER_COVERAGE_OUTSIDE")
    elif assessment.coverage.status=="UNKNOWN": flags.append("WEATHER_COVERAGE_UNKNOWN")
    if assessment.weather_kind=="UNKNOWN": flags.append("WEATHER_KIND_UNKNOWN")
    if assessment.weather_suitability_status!="CONFIRMED":
        flags.append("WEATHER_SUITABILITY_PROVISIONAL" if assessment.weather_suitability_status=="PROVISIONAL"
                     else "WEATHER_SUITABILITY_UNVERIFIED")

    def adverse(reason,unverified_reason=None):
        if trusted_current: reasons.append(reason)
        elif unverified_reason: flags.append(unverified_reason)

    if assessment.data_quality.invalid_fields:
        reasons.append("INVALID_WEATHER_VALUES:"+",".join(assessment.data_quality.invalid_fields))
    if snapshot.precipitation_mm_1h is not None and snapshot.precipitation_mm_1h>0:
        adverse("PRECIPITATION_PRESENT","PRECIPITATION_PRESENT_UNVERIFIED")
    if risks.cloud_cover.risk=="HIGH": adverse("CLOUD_HIGH","CLOUD_HIGH_UNVERIFIED")
    if risks.wind.risk=="HIGH": adverse("WIND_HIGH","WIND_HIGH_UNVERIFIED")
    if snapshot.wind_gust_mps is not None and snapshot.wind_gust_mps>=policy.wind_gust_high_mps:
        adverse("GUST_HIGH","GUST_HIGH_UNVERIFIED")
    if risks.temperature.risk=="HIGH": adverse("TEMPERATURE_EXTREME","TEMPERATURE_EXTREME_UNVERIFIED")
    if equipment.max_wind_speed_mps is not None and snapshot.wind_speed_mps is not None and snapshot.wind_speed_mps>equipment.max_wind_speed_mps:
        adverse("EQUIPMENT_WIND_LIMIT","EQUIPMENT_WIND_LIMIT_UNVERIFIED")
    if equipment.max_gust_mps is not None and snapshot.wind_gust_mps is not None and snapshot.wind_gust_mps>equipment.max_gust_mps:
        adverse("EQUIPMENT_GUST_LIMIT","EQUIPMENT_GUST_LIMIT_UNVERIFIED")
    if risks.dew.risk=="HIGH" and observer.technique!=ObservingTechnique.NAKED_EYE and equipment.dew_protection is not True:
        adverse("DEW_HIGH_NO_CONFIRMED_PROTECTION","DEW_HIGH_PROTECTION_UNVERIFIED")
    if risks.dew.risk=="HIGH": flags.append("DEW_MONITORING_REQUIRED")
    if snapshot.seeing_arcsec is None: flags.append("SEEING_UNKNOWN")
    if snapshot.transparency_fraction is None: flags.append("TRANSPARENCY_UNKNOWN")
    if snapshot.aerosol_optical_depth is None: flags.append("AEROSOL_UNKNOWN")
    if snapshot.wind_gust_mps is None: flags.append("GUSTS_UNKNOWN")
    reliability=RELIABILITY[snapshot.provenance.quality]
    trust={"CONFIRMED":1.,"PROVISIONAL":.5,"UNKNOWN":0.}[assessment.weather_suitability_status] if trusted_current else 0.
    weather_reliability=reliability*trust
    if assessment.overall_suitability=="UNKNOWN": flags.append("WEATHER_PARTIAL_OR_UNKNOWN")
    # No seeing inferred from humidity; dust is reported independently, not used as a proxy.
    known=lambda value,score:score if value is not None else 0.
    cloud=known(snapshot.cloud_cover_pct,1-(snapshot.cloud_cover_pct or 0)/100)
    wind=known(snapshot.wind_speed_mps,max(0,1-(snapshot.wind_speed_mps or 0)/15))
    dew={"LOW":1.,"MODERATE":.5,"HIGH":.2,"UNKNOWN":0.}[risks.dew.risk]
    precip=known(snapshot.precipitation_mm_1h,1. if snapshot.precipitation_mm_1h==0 else 0.)
    temp={"LOW":1.,"MODERATE":.5,"HIGH":0.,"UNKNOWN":0.}[risks.temperature.risk]
    seeing=known(snapshot.seeing_arcsec,1/(1+(snapshot.seeing_arcsec or 0)/2))
    transparency=snapshot.transparency_fraction or 0.
    score=weather_reliability*(.3*cloud+.2*wind+.1*dew+.1*precip+.1*temp+.1*seeing+.1*transparency)
    count=sum(getattr(snapshot,k) is not None for k in ['temperature_c','dew_point_c','humidity_pct','cloud_cover_pct',
              'precipitation_mm_1h','wind_speed_mps','wind_gust_mps','seeing_arcsec','transparency_fraction','aerosol_optical_depth'])
    return score,weather_reliability*count/10,reasons,flags


def darkness_component(target,darkness):
    value=darkness.brightness_mag_arcsec2
    reliability=RELIABILITY[darkness.provenance.quality]
    flags=[]; reasons=[]
    if value is None or reliability==0: flags.append("DARKNESS_UNKNOWN_OR_UNUSABLE")
    if darkness.provenance.quality==QualityFlag.EXPERIMENTAL: flags.append("DARKNESS_EXPERIMENTAL_UNVALIDATED")
    if target.min_sqm_mag_arcsec2 is not None:
        if value is not None and reliability>=.5 and value<target.min_sqm_mag_arcsec2: reasons.append("SKY_BRIGHTNESS_LIMIT")
        elif reliability<.5 or value is None: flags.append("DARKNESS_REQUIREMENT_UNVERIFIED")
    score=0. if value is None else max(0,min(1,(value-16)/6))*reliability
    return score,reliability,reasons,flags
