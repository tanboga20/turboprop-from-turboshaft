# {{tool calc.special}}

## What it does

It looks at loads outside normal flight. If the propeller control fails, the engine gives too much torque, the speed rises
or one planet carries nothing: which part is strained first?

It answers one more question. For how many minutes can this gearbox run when its oil is lost?

## When to use it

- After teeth, shafts and bearings have passed at the normal loads.
- When you have learned the overspeed or overtorque limit of the engine.
- When you want to set a condition for flight without oil.

This page grants no airworthiness. It does not replace the tests the rules ask for.

## Inputs

{{inputs calc.special}}

### Two fields that are empty at first

| Field | What happens if it stays empty |
| --- | --- |
| {{ui special_in_nover_pct}} | There is no verdict on the overspeed. The page only says at which speed the first part yields |
| {{ui special_in_need_min}} | There is no verdict on the time without oil. The page still says for how many minutes the gearbox runs at most |

### Tables

The first six tables describe the parts. The last five are the same as those of the page {{tool calc.thermal}}.
{{ui page_from_design}} fills all of them.

## Step by step

1. Press {{ui page_from_design}}. Filling the tables takes a second or two.
2. Enter the overspeed limit of the engine and its hottest oil at the inlet from the document of the maker.
3. Enter the torque used to fly on when the oil is gone.
4. Press {{ui page_compute}}. The main result is the smallest safety ratio of all cases.
5. See the weakest part of each case in the first drawing.
6. In the second drawing, follow how the temperatures rise after the loss of oil.

## Reading the result

{{results calc.special headline}}

{{results calc.special checks}}

### The cases

| Case | Load | Where it comes from |
| --- | --- | --- |
| Propeller fault | take-off torque × 1.25 × 1.6, level flight | 14 CFR 25.361(a)(1)(iii), (a)(2)(i) |
| Ultimate load | 1.5 times that | 14 CFR 25.303 |
| Overtorque | the largest torque of the engine, 15 minutes | 14 CFR 33.84, CS-E 820 |
| Overspeed | the limit of the engine | CS-E 830 |
| One planet out | take-off torque, one planet less | no rule, information |
| Without oil | the torque you enter | for helicopters 14 CFR 29.927(c), no rule was found for turboprops |

### Time without oil

The page gives three times: at most, middle and worst. The summary begins with “at most” and says what fails first.

This is what happens, in this order.

1. The oil no longer cools. The heat leaves only through metal and air, and the gearbox gets hotter.
2. The thin oil film left on the teeth lasts a while longer. This time cannot be calculated. It is taken from tests of NASA: 0
   minutes in the worst run, 8 in the middle run and 40 in the best.
3. The film is used up. The teeth rub dry, scuffing begins and the temperature rises much faster.
4. The hot steel gets softer. The safety factors of the teeth against pitting and tooth breakage fall. The third drawing shows
   this.
5. The gaps in the bearings and between the teeth close. The fourth drawing shows this.

The time ends with the first of these.

- A bearing loses its clearance and begins to jam.
- The gap between two gears closes and the gears jam.
- The hot tooth cannot carry the torque, or the hot raceway cannot carry the load.
- A tooth or a bearing gets hotter than its steel was ever measured. What comes after cannot be calculated.

Scuffing does not end the time. The helicopter rule allows this damage as long as the gearbox goes on turning.

A time in the field {{ui special_in_need_min}} is a condition. It is met when even the worst run lasts that long. If only the
“at most” time is long enough, the result is not certain, and the page says so.

### Formulas

{{panel calc.special formulas}}

## Example

The gearbox of the example has a single planetary stage.

{{drawing calc.special default 1}}

The main result is {{value default.headline}}. The weakest place is the teeth of the first stage under the overtorque.

The result is not certain here. By the best estimate the teeth do not scuff. In the worst run the teeth get very hot
and can scuff. Measure the temperature of the teeth in a test at this torque, then you know which one is true.

### A larger torque of the fault

Let the maker of the propeller give a larger factor.

{{given bigfault}}

{{results calc.special bigfault warnings}}

The warning names the weakest part and says what to do.

### If you want 30 minutes without oil

Ask for a flight with low torque after the loss of oil, and for a gearbox that lasts 30 minutes.

{{given wish}}

{{results calc.special wish warnings}}

## Limits and common problems

{{coverage calc.special}}

{{panel calc.special scope}}

### Questions and answers

- **Why is the time without oil zero?** A bearing has no clearance left even with oil, or the planets run on
  plain bearings. The warning says which.
- **Are 30 minutes required?** Only for helicopters. If you want, you can make them a condition in the field
  {{ui special_in_need_min}}.
- **One planet out gives a finding. Is the design bad?** No. No rule asks for this case, the result is information.
