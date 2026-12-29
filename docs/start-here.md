# Start here: install and run the Python Vibe-Coding Workshop

This page takes the workshop from a fresh clone to something running, one step at a time. Each step has a command, a check that it worked, and what to do if it did not. How the pieces fit once they run: [quick-reference.md](quick-reference.md).

The slide decks are plain HTML files and need no install; only the exercises and the two Streamlit apps need Python.

## 1. Check the prerequisites

You need Windows 10 or 11, `git`, and Python 3.11 or newer. The pinned packages in `requirements.txt` were last tested with Python 3.14. The static ratchet in the Gate also needs Node (`npx`) and `ruff`; skip those unless you plan to run the gate.

```powershell
git --version
py -3 --version
```

- **Check:** both print a version, and Python is 3.11 or newer.
- **If it fails:** install Git from <https://git-scm.com/downloads> and Python from <https://www.python.org/downloads/>, open a new terminal and run the check again.

## 2. Clone and set up

```powershell
git clone https://github.com/ferraroroberto/vibe-coding-workshop.git
cd vibe-coding-workshop
py -3 -m venv .venv
& .\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

On macOS or Linux use `python3 -m venv .venv` and `./.venv/bin/python -m pip install -r requirements.txt`.

- **Check:** the install ends without an error, then `& .\.venv\Scripts\python.exe scripts\test_libraries.py` ends with every library passing and exits 0.
- **If it fails:** the install names the package it could not build or download. A corporate network may need a pip index setting: `& .\.venv\Scripts\python.exe scripts\pip_ini_finder.py` shows which pip configuration files are in use. Fix that and run the install again; it changes nothing that is already installed.

## 3. Open a presentation

```powershell
start content\slideshow\slideshow.html
```

The other decks are `content/slideshow/slideshow_es.html` (Spanish), `content/tips/index.html` (Vibe Coding Tips) and `content/slideshow_ai/slideshow_ai.html` (the keynote).

- **Check:** the browser shows the workshop welcome slide, and the right arrow key moves to the next slide.
- **If it fails:** the page opens blank or unstyled when the file was moved out of `content/`; the decks load their stylesheet and scripts by relative path, so open them where they are.

### Presenters: set the live links (human)

The poll and quiz buttons read their links from `content/live_links.local.js`, which is gitignored. Copy the template once, then paste each session link between its quotes:

```powershell
copy content\live_links.sample.js content\live_links.local.js
```

| Key | Button |
|------|--------|
| `workshop_menti` | Menti on the takeaways slide of both workshop decks |
| `keynote_menti` | Menti on the keynote's opening slide |
| `keynote_kahoot` | Kahoot on the keynote's quiz slide |

- **Check:** reload the deck; the buttons are no longer dimmed and open your sessions.
- **If it fails:** a dimmed button means its key is empty, misspelled, or the file is not at `content/live_links.local.js`. Without the file the decks still run, and the browser console notes that the file was not found.

## 4. Generate the exercise data

`content/exercises/*/data/` is not tracked. Each exercise creates its own input files with its setup script, then the starter or the solution reads them.

```powershell
cd content\exercises\etl_merger
& ..\..\..\.venv\Scripts\python.exe exercise_setup_data.py
& ..\..\..\.venv\Scripts\python.exe exercise_solution.py
cd ..\..\..
```

To run every exercise's setup and solution in one pass, use `& .\.venv\Scripts\python.exe scripts\validate_exercises.py`.

- **Check:** both scripts exit 0 and the exercise's `data/` folder now holds files.
- **If it fails:** the traceback names the missing package or file; run the step 2 install again. The `viz_d3_bar_chart`, `viz_d3_force_network` and `viz_interactive_dashboard` outputs load D3 or Plotly from a CDN and `viz_geo_heatmap` loads map tiles, so their browser pages are blank without internet access.

## 5. Optional: run the Streamlit demo

```powershell
cd content\streamlit_demo
& ..\..\.venv\Scripts\python.exe -m streamlit run main_menu.py
```

Or double-click `content/streamlit_demo/run_app.bat`.

- **Check:** the terminal prints `Local URL: http://localhost:8501` and that address opens the demo menu.
- **If it fails:** a port already in use makes Streamlit pick the next free one and print it; read the printed URL. Press `Ctrl+C` to stop it.

## 6. Optional: run the survey dashboard (human)

The dashboard under `content/metadata/` works on private survey and employee files that are not in the repo. Without them it starts but has no data to show.

```powershell
cd content\metadata
copy config.sample.json config.json
& ..\..\.venv\Scripts\python.exe -m streamlit run streamlit_app.py
```

Set the file paths in `config.json` to where the data owner put the workbook and the CSV files; `content/metadata/README.md` lists each key.

- **Check:** the terminal prints a `Local URL` and the dashboard opens; with the data files in place its tabs show charts.
- **If it fails:** a missing or unreadable data file is named in the app's error message; fix the path in `config.json` and reload the page.

## Next

- How the pieces fit, where state lives and what to restart: [quick-reference.md](quick-reference.md).
- Where new code goes: [layout.md](layout.md).

## For an agent

Work the steps in order and run each success check before the next step. Stop and ask the owner at every step marked **human**: step 6 (the survey data files come from the data owner). Steps 5 and 6 are optional, and a run for the exercises alone ends after step 4. Never invent a data file, never write a path into `config.json` the owner has not given, and never delete a file to get past a failed step.
