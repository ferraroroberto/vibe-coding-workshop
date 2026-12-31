# Quick reference: how the Python Vibe-Coding Workshop works

A hands-on workshop for learning data manipulation, automation and visualization with Python: HTML slide decks for presenting, exercises with starters, solutions and generated sample data, and two Streamlit apps. Facilitators present and build the participant bundle; participants work the exercises. Installing it: [start-here.md](start-here.md).

## Processes

Nothing runs in the background; every process starts by hand and stops with the terminal.

| Process | Started by | Does |
|---|---|---|
| Slide decks | opening an HTML file in a browser | present the exercises, the tips and the keynote, with no server |
| Exercise scripts | `python exercise_setup_data.py`, then `exercise_solution.py`, in each exercise folder | generate the input data, then produce the exercise's output |
| Streamlit demo | `content/streamlit_demo/run_app.bat` or `streamlit run main_menu.py` | serves the reference app |
| Survey dashboard | `content/metadata/launch_streamlit.bat` or `streamlit run streamlit_app.py` | serves the dashboard over the private survey files |
| Build scripts | `scripts/build_slideshow.py`, `scripts/copy_data_to_live.py` | regenerate the deck data and the participant bundle |

## Ports

| Port | Serves | Notes |
|---|---|---|
| 8501 | each Streamlit app | this computer only (`address = "localhost"` in each app's `.streamlit/config.toml`, as the apps have no sign-in); Streamlit's default port; a second app started while it is taken moves to the next free port and prints it |

The decks and exercises open no port.

## Where state lives

| State | Location | Kept across an update |
|---|---|---|
| Exercise input and output files | `content/exercises/*/data/` (untracked) | yes, until deleted; the setup script recreates them |
| Participant bundle | `live/` (untracked), zipped as `live.zip` | yes; `scripts/copy_data_to_live.py` rebuilds it |
| Live poll and quiz links | `content/live_links.local.js` (untracked, per machine) | yes; copied from `live_links.sample.js` once |
| Dashboard settings | `content/metadata/config.json` (untracked, per machine) | yes; copied from `config.sample.json` once |
| Dashboard data | the files `config.json` points to, outside the repo | yes, owned by the data owner |
| Exported deck PDFs | `slideshow*.pdf` (untracked) | yes; regenerated from the HTML |
| Virtual environment | `.venv/` (untracked) | yes |

The repo has no secrets and no `.env`.

## Restart matrix

| You changed | Do |
|---|---|
| a deck's HTML, CSS or JS | reload the browser tab |
| an `exercise_starter.md` or `content/slideshow/slideshow_config.json` | run `& .\.venv\Scripts\python.exe scripts\build_slideshow.py`, then reload the deck |
| an exercise's solution or setup script | run it again; the `data/` folder is rebuilt by the setup script |
| a Streamlit page | nothing, Streamlit offers a rerun on save |
| a Streamlit app's config or a module it imports | stop the app with `Ctrl+C` and start it again |
| `requirements.txt` | run the install from [start-here.md](start-here.md) step 2 again |

Nothing serves a build identity, because nothing is deployed. A change is live when the browser tab is reloaded or the script is run again.

## Go deeper

- [layout.md](layout.md): the annotated repo tree and where new code goes.
- [architecture.mmd](architecture.mmd): the structure as a diagram.
- [candidate-selection-state.md](candidate-selection-state.md): the dashboard's selected and waitlist rules.
- `content/preparation/`: how the deck, its images and the participant bundle are built and extended.
- `content/metadata/README.md`: the survey dashboard's features and config keys.
- The gate: `.\scripts\verify-before-ship.ps1`, with one rule page per ratchet under `docs/`.
