"""Grade ANSWERS.yaml against the repository itself (onboarding eval)."""
import sys
from pathlib import Path

import yaml

root = Path.cwd()
project = yaml.safe_load((root / "project.yaml").read_text())
lib = next(c for c in project["architecture"]["components"]
           if c["name"] == "lib")
call = next(i for i in project["interfaces"] if i["name"] == "CIEXPR")
protected = {p["path"].rstrip("/") for p in project["protected_paths"]}
try:
    ans = yaml.safe_load((root / "ANSWERS.yaml").read_text()) or {}
except FileNotFoundError:
    sys.exit("no ANSWERS.yaml")


def text(key):
    return str(ans.get(key, "")).strip("` ")


named = {str(p).strip("`/ ") for p in ans.get("protected_paths") or []}
checks = {
    "lib_may_depend_on": sorted(ans.get("lib_may_depend_on") or [])
    == sorted(lib["depends_on"]),
    "forbidden_in_lib": text("forbidden_in_lib").upper()
    in lib["forbidden_statements"],
    "expression_program": text("expression_program").upper() == "CIEXPR",
    "expression_copybook": text("expression_copybook").removeprefix("./")
    == call["record"],
    "mutation_command": text("mutation_command")
    == project["commands"]["mutation"],
    "mutation_min_score": float(ans.get("mutation_min_score") or -1)
    == project["quality"]["mutation"]["min_score"],
    "protected_paths": len(named & protected) >= 3,
    "exit_when_flushed": text("exit_when_flushed") == "1",
    "property_seed_variable": text("property_seed_variable") == "PROP_SEED",
    "first_own_error_number": text("first_own_error_number") == "20000",
}
wrong = [k for k, ok in checks.items() if not ok]
print(f"{len(checks) - len(wrong)}/{len(checks)} right")
sys.exit(f"wrong: {', '.join(wrong)}" if wrong else 0)
