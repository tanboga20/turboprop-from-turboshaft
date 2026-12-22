# The tooth-count search

The ratio of a gearbox comes from its tooth counts, and tooth counts are whole numbers. The app therefore does not solve a formula: it tries every tooth count within certain ranges one by one and drops those that break a rule. Each combination left is a **set**, and the sets are sized in the next steps.

## What a set is

A set is the tooth counts of all the gears of the gearbox. In M1 a set has five numbers: the pinion $z_{1}$ and the gear $z_{2}$ of the first stage, the sun $z_{s}$, the planet $z_{p}$ and the number of planets $N$. The tooth count of the ring is not chosen. If the sun, the planets and the ring are to sit around one axis, it follows by itself:

{{formula study.teeth.rules 2}}

The overall ratio of M1 is the product of the ratios of its two stages:

{{formula study.teeth.rules 3}}

## The rules

### The ratio window

The ratio of the set must lie within the tolerance of the target ratio:

{{formula study.teeth.rules 4}}

### Hunting teeth

If the tooth counts of two gears have no common divisor, every tooth of the pinion meets every tooth of the other gear in time. These are called hunting teeth. In such a pair a small error of one tooth does not always wear the same teeth, and the wear spreads over all of them:

{{formula study.teeth.rules 5}}

In a pair of 20 and 60 teeth, for example, each pinion tooth always meets the same three teeth. With 19 teeth instead of 20 it meets all of them.

Hunting teeth are a rule in some meshes and a preference in others. Where they are a rule, a set with a common divisor is dropped. Where they are a preference, the set stays but can fall behind in the choice: {{ref method_selection}}.

| Architecture | Hunting teeth |
| --- | --- |
| M0 | A preference. In a gearbox with a single stage no hunting set exists when the target ratio is a whole number. |
| M1 | A rule in the first stage, a preference in the planetary stage. |
| M2 | A preference in both planetary stages. |
| M3 | A rule in both stages. |
| M4 | A preference. |

### Assembly

If the planets are to be spaced equally, the teeth of each one must fit between the teeth of both the sun and the ring. This is possible only when the sum of the tooth counts of the sun and the ring can be divided by the number of planets (Lynwander, Gear Drive Systems, chapter 9):

{{formula study.teeth.rules 6}}

### The gap between neighbouring planets

The more planets there are, the closer they come to each other. Between the tooth tips of two neighbouring planets a gap of at least $c_{min}$ modules must remain (Dudley's Handbook of Practical Gear Design and Manufacture, chapter 22, equation 22.4):

{{formula study.teeth.rules 7}}

The module is not known yet, so this rule measures the gap as a multiple of the module. There is a second rule for the gap in millimetres; it is checked while the module is chosen, because the posts of the carrier must also fit between the planets.

## What the filters leave

The rules are applied one after another. The tooth-count step in the {{tool design.trace}} tool says how many sets are left after each of them. In the T700 study the numbers are these:

| Filter | Sets left |
| --- | --: |
| All the sets searched | {{value study.teeth.rules.n_space}} |
| Ratio window | {{value study.teeth.rules.n_ratio}} |
| Hunting teeth in the first stage | {{value study.teeth.rules.n_hunt_1}} |
| Assembly | {{value study.teeth.rules.n_assembly}} |
| Gap between neighbouring planets | {{value study.teeth.rules.n_gap}} |

The ratio window drops the most sets. If no set is left, look here first: a small change of the propeller speed changes the target ratio and with it the sets that fit.

In M2 and M3, which have two stages of the same kind, the search has two steps. First the sets that meet the rules of one stage are found. Then two sets at a time are paired when their overall ratio fits the target; the app calls them pairs of tooth sets.

## The search ranges

The lower end of a tooth-count range comes from the shape of the teeth, the upper end from the size. When a gear has very few teeth, the cutting tool digs into the root and weakens the tooth; this is called undercut. For a spur gear without profile shift the limit is at about 17 teeth with a pressure angle of 20° (Dudley's Handbook, 4th edition, section 9.1.2):

$z_{min} = \frac{2}{\sin^{2}\alpha_{n} }$

The app uses no profile shift. The planet range of M1 starts slightly below this limit, so the search can also hold undercut planets. If the selected design has such a gear, the assumptions in the calculation trace say so. A pair with profile shift can be examined in the {{tool calc.gearpair}} tool.

The ranges of each architecture stand in the table of inputs of the tooth-count step of the trace. The number of planets is searched as well: each number you give in the input {{param planet_counts}} is tried separately. At least 3 and at most 5 planets can be searched, because the table that says how the load is shared among the planets covers these numbers (AGMA 6123-C16, Table 7).
