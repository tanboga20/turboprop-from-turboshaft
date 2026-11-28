# legacy

`rgb_sizing/` holds the verified sizing engine of the first architecture (M1).

- Source repository: github.com/tanboga20/turboprop-from-turboshaft
- Folder: `calc/rgb_sizing`
- Commit: f9147e8
- The files are unchanged copies.

`tests/step13_test_cases.csv` is the unchanged reference table that `test_rgb_sizing.m`
reads from `calc/tests/` relative to the working folder. The regression test
runs the engine from a temporary folder that contains this file at that path.
