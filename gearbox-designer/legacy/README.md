# legacy

`rgb_sizing/` holds the verified sizing engine of the first architecture (M1).

- Source repository: github.com/tanboga20/turboprop-from-turboshaft
- Folder: `calc/rgb_sizing`
- Commit: f9147e8
- The files are unchanged copies, except `rgb_search.m`.

`rgb_sizing/rgb_search.m` is new, not a copy: the search core of `run_rgb_sizing`
without its files, plot and test run, with the same selection rule. The M1 adapter
(`+gbd/+arch/+m1/run.m`) calls it.

`tests/step13_test_cases.csv` is the unchanged reference table that `test_rgb_sizing.m`
reads from `calc/tests/` relative to the working folder. The regression test
runs the engine from a temporary folder that contains this file at that path.
