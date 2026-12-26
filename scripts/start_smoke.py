"""Boot each Streamlit app's main page once, in-process, for the clean-tree ratchet.

A Streamlit server answers its health check before any page has run, so the
pages are run through ``AppTest``. No port is opened and no running app is
touched. The dashboard runs from a scratch folder holding only the sample
config, so it never reads this machine's ``config.json`` or survey workbooks.

Usage: ``python scripts/start_smoke.py <scratch_dir>``; exits 1 on a failed page.
"""

import logging
import os
import shutil
import sys
from pathlib import Path

from streamlit.testing.v1 import AppTest

logger = logging.getLogger(__name__)

CONTENT = Path(__file__).resolve().parent.parent / "content"
TIMEOUT_S = 30


def run_page(script: Path) -> AppTest:
    """Run one page with its folder on ``sys.path``, as ``streamlit run`` does."""
    sys.path.insert(0, str(script.parent))
    return AppTest.from_file(str(script), default_timeout=TIMEOUT_S).run()


def main(scratch_dir: str) -> int:
    demo = run_page(CONTENT / "streamlit_demo" / "main_menu.py")

    sample = CONTENT / "metadata" / "config.sample.json"
    shutil.copy(sample, Path(scratch_dir) / sample.name)  # runtime-write-exempt: the ratchet's scratch folder
    os.chdir(scratch_dir)
    dashboard = run_page(CONTENT / "metadata" / "streamlit_app.py")

    failures = [str(e.value) for page in (demo, dashboard) for e in page.exception]
    # With no workbook beside the sample config, "file not found" is the one expected error.
    failures += [str(e.value) for e in dashboard.error if not str(e.value).startswith("Excel file not found")]
    for failure in failures:
        logger.error("❌ %s", failure)
    return 1 if failures else 0


if __name__ == "__main__":
    logging.basicConfig(level=logging.INFO, format="%(message)s")
    sys.exit(main(sys.argv[1]))
