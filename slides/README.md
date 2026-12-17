# HSMA Quarto Slide Template

This provides a starting point for making HSMA slides using the Quarto platform.

Everything that builds the slides lives in this `slides/` folder, which is the Quarto project. The top level of the repository is for students -- see "Repository layout" below.

There are two decks in this folder:

- **`slides.qmd`** -- a blank starter deck with the title slide, an exercise slide and a summary slide ready to fill in. This is your session's deck, published as `index.html`.
- **`example-deck.qmd`** -- a tour of everything the template can do. Preview it (or browse the [published example deck](https://hsma-programme.github.io/hsma_quarto_slide_template/)) and click **View code** on any slide to copy its markdown into your deck.

## Starting a new session from this template

1. On GitHub, click **Use this template** → **Create a new repository**.
2. In the new repo, go to **Settings → Pages → Build and deployment → Source** and choose **GitHub Actions** (see "Publishing" below).
3. Clone it, then set up the Python environment: `cd slides` and `uv sync` (see "Setting up the Python environment" below). In VS Code, check the status bar shows `slides/.venv` as the Python interpreter; if not, run **Python: Select Interpreter** and pick it.
4. Fill in `slides/key-session-details.md` (the session's aims and audience), and replace the top-level `README.md` with your session's details, including your repo's name in the slides link.
5. Write the slides in `slides/slides.qmd`, using `example-deck.qmd` as a reference. Put code students will use in `code_examples/` and `exercises/` at the top level (see "Repository layout" below).
6. Push to `main`. The deck is published at `https://<owner>.github.io/<repo>/`.

## Once the slides are finished

Before sharing the repository with students:

1. **Check the top-level `README.md`.** It's the first page students see. Check that:
   - the slides link uses your repo's name and opens the deck;
   - the learning objectives are filled in;
   - every dataset is listed with its source and licence;
   - the note at the top about making a session from this template has been removed.
2. **Check the published deck.** Open `https://<owner>.github.io/<repo>/` and check:
   - the latest version is live (the **Actions** tab shows whether the last run succeeded);
   - the QR code on the title slide opens the deck.
3. **Check the student code runs.** Run everything in `code_examples/` and `exercises/` from a fresh clone, outside `slides/.venv`, as students will.
4. **Delete the example deck and its files:** `slides/example-deck.qmd`, `slides/_SECTION_example.qmd` and the demo images (`slides/assets/sample_*`, `slides/assets/2025-06-25-*.png`, `slides/diagrams/sample_*`). Search `slides/slides.qmd` for each image name first, in case you reused one.
5. **Optional: delete the author-only folders** at the top level, so students see only what they need:
   - `.vscode/` -- tells VS Code to use `slides/.venv`. Students won't have that environment, so they may see a warning about a missing interpreter.
   - `.claude/` -- instructions for Claude Code when editing the slides.

   Delete these only if no one will edit the slides again. Without `.vscode/`, the Preview button may use the wrong Python and fail to render. If you need them back, copy them from this template or restore them from the repo's git history.

> [!WARNING]
> Don't delete `.github/` or `slides/`. The published deck is rebuilt from them on every push to `main`. Without `.github/`, pushes stop updating the deck. Without `slides/`, the build fails. In both cases the last published version stays online, but you can't update it.

## Previewing and rendering

Preview a deck locally with VS Code's Quarto **Preview** button, or `quarto preview slides.qmd` from inside `slides/`. Render the full deck with `quarto render --output-dir docs`, also from inside `slides/` (always pass `--output-dir` explicitly -- see "Publishing" below for why). The rendered deck lands in `slides/docs/`.

To publish, push to `main`. A GitHub Actions workflow renders the deck and puts it on GitHub Pages at `https://<owner>.github.io/<repo>/`. A new repo made from this template needs one setting changed first -- see "Publishing" below.

## Repository layout

A repo made from this template doubles as the students' repo for the session. Students clone it and use the folders at the top level; this folder holds everything else.

```
repo/
├── README.md          student-facing: the session, a link to the slides, what's in each folder
├── code_examples/     code shown on the slides
├── exercises/         exercise starter code
└── slides/            this folder: the Quarto project that builds the deck
```

Add any other student-facing folders (`solutions/`, `data/`, ...) at the top level too. A few rules follow from the slides being one folder down:

- **Show student-facing code on a slide with `../`.** Include paths are relative to `slides/`, so `{{< include ../code_examples/my_example.py >}}` puts that file's code on the slide. The code is copied into the deck when it's rendered, so the published deck doesn't need the file.
- **Keep section files next to `slides.qmd`, not in a subfolder.** Quarto pastes an included file's text into the deck unchanged, then resolves its image paths and nested `include` paths from the *deck's* folder. A section in a subfolder would therefore have its paths break either when previewed on its own or in the full deck. (The `show-code` filter makes the same assumption.) Name them `_SECTION_<topic>.qmd` so they group together.
- **Images shown on slides must live inside `slides/`** (e.g. `slides/assets/`). Quarto won't copy files from outside the project into the published deck, so `![](../exercises/output.png)` works in a local preview at best and breaks once published. Copy the image into `slides/assets/` instead.
- **Link to student files by their GitHub URL**, e.g. `https://github.com/hsma-programme/<repo>/blob/main/exercises/exercise_1.py`, not a relative `../exercises/...` link, which points outside the published site.
- **Code cells that run at render time (`eval: true`) run inside `slides/`**, so read data from the top level as `../data/my_data.csv`.

## Setting up the Python environment

The deck executes Python code cells, so Quarto needs a Python environment with Jupyter available. Dependencies are declared in `pyproject.toml` and pinned in `uv.lock`, managed with [uv](https://docs.astral.sh/uv/).

```bash
cd slides
uv sync
```

That creates `slides/.venv` with everything needed: the Jupyter stack that executes the code cells, `pyyaml` for the docs cleanup hook, and `plotly`/`pandas` for the example cells that actually run at render time. Then render with:

```bash
uv run quarto render --output-dir docs
```

### If the render can't find your packages

Quarto picks its own Python interpreter, and if it picks the wrong one you'll get errors like `ModuleNotFoundError: No module named 'nbformat'` or a plotly complaint about missing numpy/pandas — even though `uv sync` installed them. Two causes worth knowing:

- **A different environment is already active.** If you have a conda env or another venv activated, `VIRTUAL_ENV` points at it and Quarto will use that instead of `.venv`. `uv` warns about this (`does not match the project environment path .venv`). Deactivate it, or open a fresh terminal, before rendering.
- **Quarto isn't finding `.venv` at all.** Point it at the interpreter explicitly:

  ```bash
  export QUARTO_PYTHON="$PWD/.venv/Scripts/python.exe"   # Windows
  export QUARTO_PYTHON="$PWD/.venv/bin/python"           # macOS / Linux
  ```

VS Code's Quarto **Preview** button doesn't use your terminal's settings: it runs Quarto with whichever Python interpreter VS Code has selected (shown in the status bar). The repo's `.vscode/settings.json` makes `slides/.venv` the default on Windows; on macOS/Linux, or if the status bar shows a different interpreter, run **Python: Select Interpreter** once and pick `slides/.venv`. If you later switch VS Code to another environment (say, to run exercise code), the Preview button uses that one, so it needs Jupyter installed or the preview fails with `No module named 'nbformat'`.

Note that only `{python}` cells marked `eval: true` run at render time. Code in `{pyodide}` and `{stlite-python}` cells (matplotlib, numpy, streamlit) runs in the reader's browser, so those packages don't need to be installed locally.

## Notes

After making any changes to the *custom.scss* file (or *title-slide.scss*), close any quarto preview windows and/or terminals you have open, then start the preview from scratch. Updates will not be pulled through when saving the updated file or re-clicking on preview, even if the page appears to reload.

## Publishing

In this section, `docs/` means `slides/docs/`: every command runs from inside `slides/`.

`.github/workflows/publish.yml` publishes the deck. On every push to `main` it installs Quarto and the Python environment from `slides/uv.lock`, runs `quarto render --output-dir docs` in `slides/`, and deploys `slides/docs/` to GitHub Pages. It also renders (without deploying) on pull requests, so a change that breaks the render shows up as a failed check before you merge. You can re-run it by hand from the Actions tab ("Publish slides" → "Run workflow").

**This template repo publishes `example-deck.qmd` instead.** The workflow has a step that copies it over `slides.qmd` before rendering, but only when the repo is `hsma-programme/hsma_quarto_slide_template`, so repos made from the template skip it and publish their own deck. The copy happens in CI's throwaway checkout and is never committed. To see locally what this repo publishes, preview `example-deck.qmd`.

**One-time setup for a new repo made from this template:** go to **Settings → Pages → Build and deployment → Source** and choose **GitHub Actions**. Until you do, the workflow's "Configure Pages" step fails with an error saying Pages isn't enabled. Change the setting, then re-run the workflow.

`docs/` is just a local build folder. It's in `slides/.gitignore`, so don't commit it. Render into it locally when you want to check exactly what will be published.

CI runs the deck's `{python}` cells itself (`_freeze/` is gitignored, so nothing is reused from your machine). That's fine for quick cells like the examples here. If your deck has slow cells, or cells that need data that isn't in the repo, remove `/_freeze/` from `slides/.gitignore`, render locally, and commit `slides/_freeze/`. Quarto then reuses those results in CI and only re-runs a cell's document when its source changes.

### What gets published

Quarto's default (non-website) project type copies the **entire project directory** -- here, `slides/` -- into `docs/` on every render, and it ignores `.gitignore`. Left alone, `docs/` fills up with your source files, `__pycache__/`, lockfiles and multi-megabyte Jupyter intermediates — all of which get published. (The student-facing folders at the top of the repo are outside the project, so they're never copied.) `_docs_cleanup.py`, wired in as a `post-render` hook in `_quarto.yml`, is what stops that: after each render it deletes everything in `docs/` that isn't on the `docs-keep` allowlist. It runs in the workflow too, so this list is exactly what goes onto the site.

To customise it for your deck, **edit the `docs-keep:` list in `_quarto.yml`, not the Python**. Add any folder your deck links to at runtime (extra images, PDFs, data files, handouts). If you drop something the deck actually needs, the deck breaks silently on the published site — so render locally, open `docs/index.html` and click through after changing the list.

Also in `_quarto.yml`, the `render:` list names the deck's entry file. If you rename `slides.qmd`, update it to match.

**Always render with `quarto render --output-dir docs` (not bare `quarto render`), and don't add `output-dir` to `_quarto.yml`.** Setting it in the YAML instead of the command line breaks `quarto preview` of a single ad-hoc file not in `render:` — e.g. previewing one `_SECTION_*.qmd` on its own (see "Fast iteration on a single section" below): Quarto anchors the preview server at `output-dir` even though the previewed file's own output still lands next to it in `slides/`, so the browser gets a broken 404. See `_docs_cleanup.py`'s docstring for the full explanation.

### Troubleshooting

**`docs/` is still full of junk after a render.** Check for a leftover `quarto preview` process first — a background watcher will keep re-triggering the full-directory copy on every file save, independent of the cleanup hook, and it looks exactly like the fix not working. On Windows: `tasklist | findstr /i "quarto deno"`. Elsewhere: `ps aux | grep quarto`.

**`.quartoignore` doesn't help.** It only applies to `quarto use template` scaffolding and has no effect on `quarto render`.

**The workflow failed.** Open the failed run in the Actions tab and expand the red step. "Configure Pages" failing means the one-time Pages setting above hasn't been changed. "Install Python environment" failing with a lockfile error means `pyproject.toml` was edited without re-running `uv lock`. "Render" failing is the same error you'd get rendering locally.

### Moving an existing deck over

Decks made from an older copy of this template keep the slide files at the top of the repo, commit `docs/`, and publish it with "Deploy from a branch". To switch one over to publishing with GitHub Actions:

1. Copy `.github/workflows/publish.yml` from this template into the deck's repo.
2. Add `/docs/` to `.gitignore` and run `git rm -r --cached docs` (this untracks it but leaves your local copy).
3. Check the deck renders from a fresh `uv sync` -- CI won't have anything that's only on your machine.
4. Commit and push to `main`, then switch **Settings → Pages → Source** to **GitHub Actions** and re-run the workflow. The old site keeps being served until the first successful deploy replaces it.

This template's workflow expects the deck in `slides/`. To also move an old deck to the student-facing layout, `git mv` its Quarto files (`_quarto.yml`, `_metadata.yml`, the `.qmd` files, scss, hook scripts, `pyproject.toml`, `uv.lock`, `_extensions/`, `assets/` and the other folders the deck uses) into `slides/`, add `../` to any `include` of a file that stays at the top level, and copy this template's `slides/.gitignore`. To keep an old deck at the top level instead, remove the `working-directory: slides` lines from the workflow and change `slides/docs` and `slides/.venv` back to `docs` and `.venv`.

**The cleanup did nothing and printed a warning.** That's deliberate — if `docs-keep` is missing or empty, the script refuses to guess what's safe to delete rather than emptying your output folder.

## Fast iteration on a single section

Shared format/theme/plugin config lives in `_metadata.yml`, which Quarto
merges into every document in the project -- so a single section can be
rendered/previewed standalone with the full live-revealjs styling, without
duplicating the header and without rebuilding the whole deck. Both of these
work (including the VS Code "Preview" button/CodeLens, which runs the bare
form):

```
quarto preview _SECTION_foo.qmd
quarto preview _SECTION_foo.qmd --output-dir _preview
```

Run them from inside `slides/`. The bare form renders next to the source in `slides/` (gitignored:
`_SECTION_*.html`, `_SECTION_*/*`). `--output-dir _preview` (also
gitignored) tidies that away into one folder if you'd rather. Either way,
never pass `--output-dir docs` for a section preview -- that's the real
published output, and the post-render cleanup hook runs against whatever
`--output-dir` you point it at.

Splitting a deck's content into `_SECTION_*.qmd` files also lets multiple
decks share the same pool of sections: give each deck its own `slides_*.qmd`
(only `title`/`subtitle`/`author`/deck-specific front matter -- no
`output-dir` key, see above), then `{{< include >}}` the subset of sections
it needs. Give the extra deck its own `_quarto-<name>.yml` project profile
(https://quarto.org/docs/projects/profiles.html) overriding `project.render`
(and its own `docs-keep`, since a second deck's output files shouldn't be on
the first deck's allowlist or vice versa), and always render it with
`quarto render --profile <name> --output-dir docs_<name>`.

The publish workflow only uploads `docs/`, so to publish the extra deck too,
add steps to `publish.yml` after "Render": render the second deck with the
command above, then move its output inside the first deck's
(`mv docs_<name> docs/<name>`), so it's served at
`https://<owner>.github.io/<repo>/<name>/`. Add `/docs_*/` to
`slides/.gitignore` as well.

## "View code" buttons

The [show-code](https://github.com/bergam0t/quarto-show-code) filter (`_extensions/bergam0t/show-code/`) adds a **View code** button to a slide, which opens an overlay with the markdown that built it and a copy button. The example slides use it so people can lift each feature straight into their own deck. Mark what to show in one of two ways:

- `## Slide title {.show-code}` shows the whole slide, heading included (with `.show-code` removed).
- A `::: {.show-code}` div shows just what's inside it. The div itself is removed when rendering, so it doesn't change the slide's layout. Give it one more colon than any div inside it (e.g. `:::: {.show-code}` around a `:::` div).

The code shown is the original `.qmd` text, so it includes things that don't appear on the slide, such as `#| echo: false` cell options and `{{< include >}}` shortcodes. To get this, the filter re-reads the source files and matches up the marked divs and headings in order. If it ever prints a `show-code warning` about mismatched counts, look for a `.show-code` marker somewhere Pandoc doesn't treat as a div or heading.

## Custom title slide

The first slide of the deck is generated from `title-slide.html` (a Quarto/Pandoc
`template-partials` file) and styled by `title-slide.scss`. It is driven entirely by YAML
frontmatter keys at the top of `slides.qmd` (`example-deck.qmd` uses most of them):

| Key | Purpose |
|---|---|
| `title`, `subtitle` | Module / session heading text |
| `author` | As standard; the author name is coloured on the title slide |
| `tagline` | Short strapline shown under the author name |
| `splash` | Adds a slide *before* the title slide showing only `logos` (a list of `image:`/`alt:`, each with an optional `position:` of `top-left`/`top-centre`/`top-right`/`bottom-left`/`bottom-centre`/`bottom-right` — omit to put it in a centred row — optional `height:`, e.g. `"80px"`, and optional `countdown:` — see below) over the banner. Uses the title slide's background unless `background:` is set |
| `partner-logo`, `partner-logo-alt` | Logo shown on a white plate, top-right |
| `partner-logo-plate` | `none` (no plate) or `dark` (dark scrim) — for white logos, which vanish on the default white plate |
| `title-box-image` | Image just above the title text box, always the same width as the box, height following the image. `image:` + `alt:`, or `placeholder: true` for an empty dashed box |
| `title-image` | Small image/GIF (or `video:`) shown above the title text |
| `title-media-a` | A single image/video panel, top-left of the slide. `position: right` moves it to the right-hand column under the partner logo (the QR code moves down to make room); `bare: true` drops the shadow box (useful for transparent logos) |
| `title-countdown` | Countdown timer, top-left of the slide — see below |
| `title-video` | Video panel, bottom-right (shares that corner with `title-media` — use one or the other). `youtube:` (the video ID after `watch?v=`; unlisted videos work) or `video:` (a file), plus optional `autoplay: true`, `muted: true`, `loop: true`, `no-controls: true` (hides the player controls and ignores the mouse, so YouTube's hover overlay never appears — but you can't click to pause/unmute; for YouTube it also shows the video's thumbnail for the first ~3.5s on the slide, covering the title/buttons overlay YouTube always flashes when playback starts — the delay is in `title-slide.scss`) and `poster:` for files; or `image:`; or `placeholder: true` for an empty dashed box |
| `title-media` | A list of image/video panels, bottom-right of the slide |
| `qr-code`, `qr-code-caption` | QR code (right-hand side) to the hosted deck, with an optional caption underneath. `qr-code: auto` works out the URL; `qr-code: "https://..."` uses that URL — see below |
| `title-audio` | `src:` (plus optional `loop: true`) — audio that starts each time the title slide is shown and stops when you navigate away |

Every key is optional — a deck that sets none of them gets the original plain centred
title/author layout. Each media slot accepts `image:` (GIFs work fine) or `video:`, plus
optional `poster:` and `autoplay: true`.

The QR code image, `assets/slides_qr.svg`, is regenerated before every render by
`_make_slides_qr.py` (a `pre-render` hook in `_quarto.yml`) from the deck header's `qr-code:`.
With `qr-code: auto`, a deck made from this template automatically points at its *own* GitHub
Pages site: `https://<owner>.github.io/<repo>/`, worked out from the `origin` git remote, or the
custom domain in `slides/docs/CNAME` (from a deck that used to commit its output). If you've set a custom domain in **Settings → Pages**, give the URL explicitly. If the deck is hosted somewhere else — e.g. you work from a
personal fork but the organisation's copy is the published one — give the URL instead:
`qr-code: "https://hsma-programme.github.io/my-deck/"`. The script needs the `segno` package (in
`pyproject.toml`; `uv sync` installs it); without it the render still works but the QR code isn't
updated.

`title-countdown:` shows a countdown timer, in the HSMA Display font, top-left of the title
slide — handy for a "starting in…" or break timer. (`countdown:` on a splash logo does the same,
hanging off the right-hand side of that logo.) `true` counts down 10 minutes; give a number of minutes (`5`, `2.5`) or `"m:ss"`
(`"5:30"`) for other lengths. It starts the first time its slide is reached and then keeps time
while you move around the deck; click it to pause/resume and double-click to restart. At zero it
shows `0:00` and pulses. Reloading the page resets it. The script is
`resources/countdown.html`.

`title-video` and `title-audio` start/stop with the slide (reveal.js `data-autoplay`):
playback restarts from the beginning each time the title slide is shown and pauses as
soon as you leave it (a YouTube video resumes where it paused rather than restarting). Browsers block sound until the viewer has interacted with the page,
so audio plays reliably when you arrive on the title slide by advancing from the splash
slide, but may stay silent if the page is loaded or refreshed directly on the title slide.
A YouTube `title-video` does start in that case: reveal.js's own "play" would arrive before
the YouTube player has loaded, so `resources/youtube-autoplay.html` waits for the player to
report ready and starts it then.

If a deck needs a fully hand-built title slide, add `data-visibility: hidden` to
`title-slide-attributes` to hide the generated one, then build your own slide using the
`.hsma-title` class together with the `.hsma-ts-*` slot classes (`.hsma-ts-text`,
`.hsma-ts-media-a`, `.hsma-ts-partner`, `.hsma-ts-title-image`, `.hsma-ts-video`, `.hsma-ts-media-row`) to reuse
the same styling — see the "Custom title slide layout" slide in `example-deck.qmd` for an example.


## Installed extensions

Various extensions have been pre-installed for convenience.

These include

- [quarto-stlite](https://github.com/bergam0t/quarto-stlite) (a fork of [whitphx/quarto-stlite](https://github.com/whitphx/quarto-stlite)) for embedding interactive streamlit apps. Each app only loads when its slide is near, and is capped at 675px tall (`stlite: max-height:` in `_metadata.yml`)
- [focus-list](https://github.com/bergam0t/quarto-focus-list) for `{.focus-list}` lists that dim earlier points as you step through
- [value-box](https://github.com/bergam0t/quarto-value-box) for styled value boxes
- [show-code](https://github.com/bergam0t/quarto-show-code) for the **View code** buttons (see above)
- [code-line-style](https://github.com/bergam0t/quarto-code-line-style) (a fork of [EmilHvitfeldt/quarto-code-line-style](https://github.com/EmilHvitfeldt/quarto-code-line-style)) for dimming, highlighting and stepping through lines of code
- [code-typewriter](https://github.com/bergam0t/quarto-code-typewriter) for typing out the changes between versions of a code block
- [fragment-toggle](https://github.com/bergam0t/quarto-fragment-toggle) so readers can switch off every within-slide step and see each slide complete
- [deck-search](https://github.com/bergam0t/quarto-deck-search) for a Search tab in the slide menu that copes with code
- [pyodide-popup](https://github.com/bergam0t/quarto-pyodide-popup) for a Python scratchpad over the slides, and `{.python .pyodide-try}` "Try it" buttons
- [gif-control](https://github.com/bergam0t/quarto-gif-control) to make a GIF play once (`![](reaction.gif){.play-once}`) or a set number of times (`{gif-plays=3}`) and then hold its last frame. Needs the deck served over HTTP (`quarto preview` or GitHub Pages), not opened as a file
- [quarto-verticator](https://github.com/Martinomagnifico/quarto-verticator) for visibility and easy navigation of vertical slide stacks
- [reveal-header](https://github.com/shafayetShafee/reveal-header) for adding a header


## Useful shortcuts

- Press 'q' to turn the mouse to/from a laser pointer.
- Press 'w' to show every slide complete (all fragments and code steps), and again to step through them.
- Press 'u' to open the Python scratchpad, and 'Esc' to close it.
- Press 'Ctrl+Shift+F' to search the slides.
- Press 'a' to open the accessibility settings menu (font size, contrast and so on), and 't' for the transcript.
- Press 'f' to put the slides into fullscreen
- Press 's' to bring up the speaker view
- Press '?' to list every key. To change an extension's key, set `key:` in `_metadata.yml` (see the 'Keyboard shortcuts' slide in example-deck.qmd).
- Hold 'Alt' and click somewhere on the slide to zoom in. Click again while holding 'Alt' to return to the original zoom level.
