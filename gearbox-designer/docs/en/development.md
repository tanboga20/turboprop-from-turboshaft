[Documents](../README.md) · **English** · [Türkçe](../tr/development.md)

# Working with the code

You need MATLAB R2023b on Windows. Open it in the folder of the repository and type `GearboxDesigner`. The core of the app needs no toolbox.

## Folders

| Folder | What is in it? |
| --- | --- |
| `+gbd/+arch`, `sizing` | The five arrangements and the search for the lightest design |
| `+gbd/+calc`, `+gbd/+std` | The calculation pages and the methods of the standards |
| `+gbd/+fea`, `+gbd/+therm` | Finite element analysis and heat |
| `+gbd/+cad`, `+gbd/+sketch`, `cad_templates` | Parts, assembly and drawings, the scripts for CATIA |
| `+gbd/+prod`, `+gbd/+maint` | Production and maintenance |
| `+gbd/+report` | HTML, PDF, Excel and MATLAB script |
| `+gbd/+tools`, `+gbd/+ui` | The pages of the window and their texts |
| `data` | Engines, propellers, materials, limits and all texts (`data/strings`) |
| `manual` | The source of the user manual. [Its README](../../manual/README.md) describes the format. |
| `tests` | One test class for each part of the app |
| `tools` | The scripts that make the manual, the pictures, the ready results and the download |
| `release` | The texts and the icon of the download |

## Tests

The command `runtests('tests')` runs <!-- sayi:tests -->4,936<!-- /sayi --> tests. All of them together take long, so first run the test of the part you changed. For example: `runtests('tests/BearingCalcTest.m')`.

While the repository is public, GitHub runs every test after each change on `main` and for every pull request. In a private repository GitHub has no free MATLAB, so these runs are left out.

## Scripts

Run `gbd_setup` in MATLAB first. It adds the folders of the app to the path, and `tools` is one of them.

| File | What does it do? |
| --- | --- |
| `tools/make_manual.m` | Builds the user manual in both languages. |
| `tools/make_screenshots.m` | Takes the pictures of the front page and of these documents from the app. |
| `update_readme.m` | Writes the numbers of the front page and of these documents from the app's own data. |
| `tools/make_validation.m` | Compares the app with published gearboxes again and records the result. |
| `tools/make_fea_results.m` | Calculates the FEA results that come with the app again. |
| `tools/make_results.m` | Calculates the ready designs that come with the app again. |
| `tools/make_film_table.m` | Calculates the table of the oil film of plain bearings again. |
| `tools/make_simscape_models.m` | Builds the Simscape models of the torsional vibration. |
| `build_exe.m` | Compiles the Windows program that needs no MATLAB. |
| `tools/make_release.m` | Prepares the files for the download. |
