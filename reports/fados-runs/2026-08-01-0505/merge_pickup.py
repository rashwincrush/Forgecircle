import json
from pathlib import Path

base = Path("/Users/ashwin/Desktop/AI Projects/ForgeCircle/reports/fados-runs/2026-08-01-0505")

def load(name):
    with open(base / name) as f:
        return json.load(f)

combined = {
    "pickup_timestamp": "2026-08-01T05:05:00+00:00",
    "schema": "founder_operating_system_library_v1",
    "project_ref": "iltiotswqntfjiflkhzf",
    "identified_industry": None,
    "personas": load("FADOS_OS_PICKUP_personas.json"),
    "councils": load("FADOS_OS_PICKUP_councils.json"),
    "skills": load("FADOS_OS_PICKUP_skills.json"),
    "layers": load("FADOS_OS_PICKUP_layers.json"),
    "industry_maps": {"personas": [], "councils": []},
    "matrices": [],
    "source_note": "Targeted DB pickup filtered for platform_admin / UI/UX / role / error / lifecycle scope."
}

with open(base / "FADOS_OS_PICKUP.json", "w") as f:
    json.dump(combined, f, indent=2, default=str)

print("FADOS_OS_PICKUP.json written", len(combined["personas"]), "personas", len(combined["councils"]), "council-member rows", len(combined["skills"]), "skills", len(combined["layers"]), "layers")
