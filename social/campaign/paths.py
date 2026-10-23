"""Put social/ and tools/landing_page/ on sys.path.

The campaign modules import their siblings by bare name, like the rest of social/,
and reach into social/ (brand, render_cards, captions) and tools/landing_page/
(build_data) for what already exists. Import this first.
"""

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
SOCIAL = os.path.dirname(HERE)
ROOT = os.path.dirname(SOCIAL)
LANDING = os.path.join(ROOT, "landing")
OUT = os.path.join(SOCIAL, "out", "campaign")

for _p in (SOCIAL, os.path.join(ROOT, "tools", "landing_page"), HERE):
    if _p not in sys.path:
        sys.path.insert(0, _p)
