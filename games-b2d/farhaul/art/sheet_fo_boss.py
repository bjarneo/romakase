"""The guardians: one SVG file for each, and data/fo_rig2.txt with the joints. The work is in sheet_foes.py."""
import runpy
from pathlib import Path

runpy.run_path(str(Path(__file__).parent / "sheet_foes.py"), run_name="boss")
