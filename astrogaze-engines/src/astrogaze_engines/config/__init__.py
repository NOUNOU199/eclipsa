"""The four documented observing techniques remain distinct from target categories."""
from ..contracts import ObserverProfile, ObservingTechnique

OBSERVER_PROFILES={technique.value:ObserverProfile(name=technique.value,technique=technique) for technique in ObservingTechnique}
