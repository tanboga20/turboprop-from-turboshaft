# The user manual: format of its sources

`make_manual('all', folder)` makes the Turkish and the English manual (HTML and PDF). The
text is written here by hand; everything that comes from the app (names, inputs, results,
formulas, numbers, screenshots) is a placeholder the generator fills from the app itself.
`tests/ManualTest.m` fails when the text and the app drift apart.

## Files

| File | Content |
| --- | --- |
| `chapters.csv` | every chapter in reading order: `chapter;part;tool`. `part` is 1 to 5 (`texts.csv`: `part_1` ...); `tool` the id of `gbd.tools.catalog`, empty for a chapter that is no tool. A listed chapter with no file yet is left out of the manual |
| `tr/<chapter>.md`, `en/<chapter>.md` | the two texts of a chapter, UTF-8, always written and committed together |
| `shots/<chapter>.csv` | the screenshots of the chapter: `shot;tool;setup;callouts;caption_tr;caption_en` |
| `examples/<chapter>.csv` | the inputs of the worked examples of a calculator: `example;input;value` |
| `terms.csv` | the terms: `tr;en`. One Turkish and one English word for a thing, in every chapter |
| `texts.csv` | the fixed words of the manual itself (part titles, headings of tool chapters, column headings) |
| `shot_seconds.csv` | `shot;seconds`: how long each screenshot took on a machine of GitHub. Only the split into parts uses it; one without a row counts as the middle one |
| `exceptions.csv` | `tool;control;reason`: a control of a page the text leaves out on purpose, by its dictionary key (one without a text by its kind, such as `tree`), with the reason |

The chapter of tool `calc.bolt` is `calc_bolt`: its id with `_` for `.`.

## Text

- The first line is the title, `# ...`, the only one of its level. In the chapter of a tool it
  is `# {{tool <id>}}`. Then `##` and `###`. Numbers of chapters and sections are given by the generator: do not
  type them.
- A blank line ends a paragraph; lines of one paragraph may be broken anywhere.
- `- ` a list, `1. ` a numbered list (steps); two spaces further in for a second level.
- Tables: `| a | b |`, second line `| --- | --: |` (`--:` sets a column of numbers to the right). A `|`
  inside a cell is written `\|`.
- `> Not: ...` / `> Note: ...` and `> Dikkat: ...` / `> Caution: ...`: a boxed note, a boxed caution.
- `**bold**`, `*italic*`, `` `file name or command` ``, `[text](https://...)`.
- `$F_{t}$` inside a line: a symbol, set as text (letters, digits, Greek letters, `_{...}`, `^{...}`,
  `+ - = < > \le \ge \cdot \times /` and the like). A formula with `\frac`, `\sqrt` or the like
  stands alone on its line, `$...$`, and is drawn. Decimal point in the source; the Turkish
  manual shows a comma.
- `<!-- ... -->` on lines of its own is not printed.
- No raw HTML.

## The chapter of a tool

Seven `##` headings, always these, in this order (`texts.csv`, `head_1` to `head_7`):

| Turkish | English | Content |
| --- | --- | --- |
| Ne işe yarar | What it does | the question the tool answers, in a few sentences |
| Ne zaman kullanılır | When to use it | before and after which step; what it is not for |
| Girdiler | Inputs | `{{inputs <id>}}`, and what needs more than its source text; on a page of its own, each field and list |
| Adım adım | Step by step | a numbered list; every step says what is then seen |
| Sonucu okumak | Reading the result | `{{results <id>}}`, what a value means, what to do when a limit is exceeded |
| Örnek | Example | a worked example; its numbers are placeholders only |
| Sınırlar ve sık sorunlar | Limits and common problems | `{{coverage <id>}}`, `{{panel <id> scope}}`, questions and answers |

`###` headings under them are free.

## Placeholders

Inside a line:

| Placeholder | Gives |
| --- | --- |
| `{{ui <key>}}` | a text of the app's dictionary (`data/strings.csv`, `data/strings/*.csv`) in the language of the manual, in bold: buttons, fields, tables, messages. A part the app fills (`%s`) shows as … |
| `{{param <id>}}` | the name of an input or a derived value of a design (`gbd.params.definitions`), in bold |
| `{{tool <id>}}` | the title of a page (its id in `gbd.tools.catalog`), in bold, linked to its chapter |
| `{{ref <chapter>}}` | "title (chapter 12)", linked |
| `{{value <name>}}` | a number the app computes, with its unit (below) |

Alone on its line:

| Placeholder | Gives |
| --- | --- |
| `{{inputs <id>}}` | the inputs of a calculator by section: name, symbol, unit, range, default, source; what the sources of three inputs or more say word for word, and the sentence on the ranges (`<calculator>_src_range`), stands once below the table; for `design.engine` the inputs of the three steps with their help texts and the values derived from them. Pages of their own have none: name their controls with `{{ui ...}}` |
| `{{given <example>}}` | the inputs an example changes, with their values |
| `{{results <id> [<example>] [<part>]}}` | the result with the default inputs or those of the example: headline, rows, checks and warnings; `<part>` one of `headline`, `rows`, `checks`, `warnings` |
| `{{drawing <id> [<example>] <k>}}` | drawing k of that result |
| `{{panel <id> <name>}}` | a panel of the calculator's page: `howto`, `sources`, `formulas` or `scope` |
| `{{coverage <id>}}` | the coverage table of a calculator; `{{coverage design}}` that of the design |
| `{{formula <run>.<entry> [<k>]}}` | the formula of an entry of the calculation trace; `<k>` one of its parts (the parts are separated by `\quad`), `2-4` those from 2 to 4 |
| `{{messages <file>}}` | the messages of `data/strings/<file>.csv` (`..._msg`) with what to do (`..._action`) |
| `{{shot <name>}}` | a screenshot of the chapter with its caption |
| `{{ansys <name>}}` | the comparison of the housing with ANSYS: the tables `same`, `stress` and `tilt` of `ansys.csv` with the words `ansys_...` of `texts.csv`, the pictures `housing` and `assembly` of `docs/images`. After a new run in ANSYS change the numbers in `ansys.csv` alone and run `update_readme`; `RIB_FACTOR` in `gbd.calc.housingfea.ribRead` follows its rows `rib_...` (HousingSizeTest) |
| `{{changelog}}`, `{{glossary}}`, `{{symbols}}`, `{{sources}}` | release notes; the glossary of the app (`data/terms.csv`), every entry by name; index of symbols; index of the sources of the data |

On a page of its own every button, field, list, check box, tab and column of a table is named with
`{{ui ...}}`, or by its label in the text when that is no text of the dictionary. `gbman.controls(app, id)`
lists them with their keys, `gbman.unnamed(app, id)` those a chapter leaves out.

An unknown placeholder, key, tool, example or value stops the generator with the file and the
line.

Turkish suffixes never follow a placeholder: write `{{ui page_compute}} düğmesine bas`, not
`{{ui page_compute}}'ya bas`.

### Names of values

| Name | Value |
| --- | --- |
| `<example>.headline` | the main result of an example of this chapter (`default`: the default inputs) |
| `<example>.<symbol>` | a row of its results by its symbol without `_`, `{`, `}` and `\`, Greek letters as characters: `F_{M,min}` is `FM,min`, `\sigma_{red}` is `σred` |
| `<example>.row.<id>` | a row by the id `compute` gives it |
| `<example>.check.<id>`, `<example>.limit.<id>` | value and limit of a check |
| `<example>.in.<id>` | an input |
| `<run>.mass`, `<run>.designs` | mass of the selected design; number of valid designs |
| `<run>.real_shafts.<part>` | an M1 run with its propeller shaft carried as in the real T56 (`gbd.validate.realShafts`): `mass`, `saved`, `nose`, `coupling`, `rear` in kg, `cut`, `bore`, `span`, `span_app` in mm |
| `<run>.in.<parameter>` | a parameter of the design (`gbd.params.definitions`), derived ones too |
| `<run>.<entry>.<name>` | an output, else an input, of a trace entry: `study.stage1.m_n`, `study.layout.shafts.n_f,in` |
| `app.version`, `app.tools` | version of the app; number of its tools |

Runs: `study` (the T700 example as the app opens with it, architecture M1), `fixed` (the same with the face width ratio 0.8), `safer` (the example with a larger pitting margin), `efficient` (the example searched for the best efficiency), `ct7`, `pt6a`, `t56` (the examples of the library as the validation runs them, every architecture free), `t56real` (the T56 with the arrangement and the 5 planets of the real gearbox given).

### Examples of a calculator

`examples/calc_bolt.csv`:

```
example;input;value
m16;thread;M16
m16;FA_N;25000
design;from_design;1
```

The inputs not named keep their defaults. `value` is a number with a decimal point, the value of a
choice as in `spec()` (`M16`), numbers separated by spaces for a vector; the rows of a table input are
separated by ` / `, a blank cell is `NaN`. `from_design;k` takes input set k of the T700 study, as {{ui page_from_design}} does on the page;
rows after it change single inputs. Names of examples: lower-case letters and digits; `default` is taken.

### Screenshots

`shot`: name, unique in the whole manual, starting with the name of the chapter. `tool`: the tool that is open.
`setup`: `empty`, `study`, `study_done`, `study_checked` (the study with its quick check), `study_twice` (the study, then the run `safer`), `study_goal` (the study searched for the best efficiency), `study_agb` (the study with its accessory gearbox), `ct7_done`, `pt6a_free`, `calc_default`, `calc_from_design`, or the name of an example of the chapter
(its inputs entered and computed). After a colon it may name the tab to open by the key of its title: `ct7_done:cadpages_tab_build`. `callouts`: the controls that carry the numbers 1, 2, 3 ..., separated by
commas: the dictionary key of the text of a control (`page_compute`), `in.<id>` for the field of an input, `headline` for the main result of a calculator. The text
and the caption speak of them as (1), (2). The images are made by the generator, never committed.

A short chapter that uses most of this: `tests/fixtures/manual/` (`tr/calc_bolt.md`, `en/calc_bolt.md`, with its
examples and its screenshot).

## The two languages

Turkish is the original. It speaks to the reader as "sen" ("düğmeye bas", "değeri gir"), in short sentences, and
calls what the menu opens a page ("sayfa"), not a tool ("araç"). The English text has the same blocks in the same order: the same headings, a paragraph for
a paragraph, a list with as many items, a table with as many rows and columns; the placeholders and `$...$` of a block
are the same (their order inside a block may follow the sentence).

## Numbers

A number with a unit under "Örnek" / "Example" is always a placeholder. Elsewhere a typed number is one that
cannot change with the app (a law, a limit of a standard), with its source.

## Checking a chapter

```
gbd_setup; addpath('manual')
P = gbman.check([], {'calc_bolt'});  disp(char({P.text}))      % what is wrong, with file and line; no window, nothing printed
make_manual('tr', 'out/manual')                                % the whole manual
```

The screenshots of a language take a test machine almost an hour, and it stops after 45 minutes. So they can be
taken in parts: `make_manual('tr', folder, 'Part', [1 3])` takes the first third into `folder/shots_tr` and builds
nothing. The parts are cut by `shot_seconds.csv`. Each writes a record beside its images, `shots_1of3.csv`, with the
seconds and the error of every screenshot. Put the files of all parts into one folder, then
`make_manual('tr', folder, 'Shots', images, 'Rest', true)` takes those that are still missing and builds the manual.
What has no image even then is listed with its reason (`gbman.missingShots(images)`). A part shows no date of the
day it is taken on, so parts of different days fit together. A window that gives no picture within a minute is
closed and the screenshot taken again in a new one, at most three times in all. New seconds for `shot_seconds.csv` are
those of the records.

`gbman.check()` checks every written chapter, and names the chapters that are missing in a group that has begun.
`gbman.check('', {}, 'Runs', false)`, which the test uses, leaves out the runs `ct7`, `pt6a`, `t56` and `t56real`.
