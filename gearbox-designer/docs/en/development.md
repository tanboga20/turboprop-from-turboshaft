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
| `release` | The texts and the icon of the download |

## Tests

The command `runtests('tests')` runs <!-- sayi:tests -->4,624<!-- /sayi --> tests. All of them together take long, so first run the test of the part you changed. For example: `runtests('tests/BearingCalcTest.m')`.

While the repository is public, GitHub runs every test after each change on `main` and for every pull request. In a private repository GitHub has no free MATLAB, so these runs are left out.

## Scripts

| File | What does it do? |
| --- | --- |
| `make_manual.m` | Builds the user manual in both languages. |
| `make_screenshots.m` | Takes the pictures of the front page and of these documents from the app. |
| `update_readme.m` | Writes the numbers of the front page and of these documents from the app's own data. |
| `make_validation.m` | Compares the app with published gearboxes again and records the result. |
| `make_fea_results.m` | Calculates the FEA results that come with the app again. |
| `make_results.m` | Calculates the ready designs that come with the app again. |
| `make_film_table.m` | Calculates the table of the oil film of plain bearings again. |
| `make_simscape_models.m` | Builds the Simscape models of the torsional vibration. |
| `build_exe.m` | Compiles the Windows program that needs no MATLAB. |
| `make_release.m` | Prepares the files for the download. |
