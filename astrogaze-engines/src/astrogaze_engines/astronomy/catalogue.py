"""Explicit file-backed OpenNGC catalogue; no automatic remote name resolution."""
import csv
import json
from pathlib import Path
from astropy.coordinates import SkyCoord
import astropy.units as u
from ..contracts import TargetDefinition, TargetCategory, EvidenceProvenance, QualityFlag


class OpenNGCCatalogue:
    def __init__(self,path,retrieved_at_utc):
        self.path=Path(path)
        self.retrieved_at_utc=retrieved_at_utc
        if self.path.suffix == ".json":
            payload=json.loads(self.path.read_text(encoding="utf-8"))
            self.records=payload["records"]
            self.source=payload["source"]
            self.retrieved_at_utc=payload["retrieved_at_utc"]
        else:
            with self.path.open(encoding="utf-8",newline="") as f:
                self.records=list(csv.DictReader(f,delimiter=";"))
            self.source=str(self.path)

    def resolve(self,identifier):
        for row in self.records:
            aliases=[row["Name"],*row.get("Identifiers","").split(",")]
            if row.get("M"): aliases.append(f"M{int(row['M'])}")
            if identifier in aliases:
                position=SkyCoord(row["RA"],row["Dec"],unit=(u.hourangle,u.deg))
                mapping={"G":TargetCategory.GALAXY,"PN":TargetCategory.NEBULA,"Cl+N":TargetCategory.NEBULA,
                         "HII":TargetCategory.NEBULA,"OCl":TargetCategory.OPEN_CLUSTER,"GCl":TargetCategory.GLOBULAR_CLUSTER,
                         "*":TargetCategory.STAR,"**":TargetCategory.DOUBLE_STAR,"Neb":TargetCategory.NEBULA}
                if row["Type"] not in mapping: return None
                return TargetDefinition(id=identifier,name=row.get("Common names") or row["Name"],category=mapping[row["Type"]],
                    ra_deg=position.ra.deg,dec_deg=position.dec.deg,provenance=EvidenceProvenance(source=self.source,
                    method="OpenNGC J2000 catalogue coordinates; interpreted as ICRS for this angular-resolution planner",
                    retrieved_at_utc=self.retrieved_at_utc,units={"ra":"deg","dec":"deg"},quality=QualityFlag.PARTIAL,
                    version="OpenNGC cached file",limitations=["Upstream CC-BY-SA-4.0; retain attribution; no stellar proper-motion solution"]))
        return None
