# The search for the tooth numbers

The ratio of a gearbox comes from its tooth numbers. A tooth number is always a whole number. This is why no single formula gives the right tooth numbers. The app tries all tooth numbers in certain ranges one by one and drops those that break a rule. It sizes the remaining ones in the next steps.

## What is a choice of tooth numbers?

A choice is the set of tooth numbers of all gears in the gearbox. In arrangement M1 a choice has five numbers:

- the pinion of the first stage $z_{1}$
- the gear of the first stage $z_{2}$
- the sun gear $z_{s}$
- the planet gear $z_{p}$
- the number of planets $N$

The tooth number of the ring is not chosen. If the sun, the planets and the ring are to fit together, this number follows from the other two:

{{formula study.teeth.rules 2}}

The total ratio of M1 is the product of the ratios of its two stages:

{{formula study.teeth.rules 3}}

## The rules

### Ratio

The ratio of the choice has to be close to the target ratio. The difference must not be larger than the tolerance you give:

{{formula study.teeth.rules 4}}

### Hunting tooth numbers

If the tooth numbers of two gears have no common divisor except 1, they are hunting tooth numbers. Every tooth of the pinion then meets all teeth of the other gear in time. A small error on one tooth does not always wear the same teeth. The wear spreads over all of them:

{{formula study.teeth.rules 5}}

In a pair with 20 and 60 teeth, for example, each pinion tooth always meets the same three teeth. If you take 19 teeth instead of 20, it meets all of them.

This condition is a rule in some meshes and only information in others. Where it is a rule, a choice with a common divisor is dropped. Where it is information, the choice stays and its place in the ranking does not change: {{ref method_selection}}.

| Arrangement | Hunting tooth numbers |
| --- | --- |
| M0 | They are information. If the target ratio of a single stage is a whole number, there is no such choice. |
| M1 | They are a rule in the first stage and information in the planetary stage. |
| M2 | They are information in both planetary stages. |
| M3 | They are a rule in both stages. |
| M4 | They are information. |

### Assembly

The planets are placed at equal distances around the sun. The teeth of every planet have to fit between the teeth of the sun and of the ring. They fit if two tooth numbers, sun and ring, give a sum that the number of planets divides (Lynwander, Gear Drive Systems, chapter 9):

{{formula study.teeth.rules 6}}

### Clearance between neighbouring planets

The more planets there are, the closer they come to each other. The tooth tips of two neighbouring planets must not touch. A clearance of at least $c_{min}$ modules stays between them (Dudley's Handbook of Practical Gear Design and Manufacture, chapter 22, equation 22.4):

{{formula study.teeth.rules 7}}

The module is not known yet at this step. This is why the rule measures the clearance as a multiple of the module. The app checks the clearance again in millimetres when it chooses the module. The posts of the carrier also have to fit between the planets.

## How many choices are left after the rules?

The app applies the rules one after another. The step for the tooth numbers on the page {{tool design.trace}} counts the choices left after every rule. In the T700 example the numbers are:

| Rule applied | Choices left |
| --- | --: |
| All choices looked at | {{value study.teeth.rules.n_space}} |
| Ratio | {{value study.teeth.rules.n_ratio}} |
| Hunting tooth numbers in the first stage | {{value study.teeth.rules.n_hunt_1}} |
| Assembly | {{value study.teeth.rules.n_assembly}} |
| Clearance between neighbouring planets | {{value study.teeth.rules.n_gap}} |

The rule for the ratio drops the most choices. If no choice is left, look here first. Change the propeller speed a little, because the target ratio and the tooth numbers that suit it change with it.

The arrangements M2 and M3 have two stages of the same type. This is why the search has two steps. The app first finds the choices that meet the rules of each stage. Then it joins them in pairs and keeps the pairs whose total ratio suits the target.

## Which tooth numbers are tried?

The shape of the tooth sets the lower end of a range, and the size of the gear sets the upper end. If there are very few teeth, the cutter also takes material from the root of the tooth. The tooth becomes weaker there. This is called undercut. For a spur gear with a pressure angle of 20° the limit is about 17 teeth. This limit holds if there is no profile shift (Dudley's Handbook, 4th edition, section 9.1.2):

$z_{min} = \frac{2}{\sin^{2}\alpha_{n} }$

The app uses no profile shift in a design. The range of the planets of M1 starts slightly below this limit. This is why there can be undercut planets among the choices. If the chosen design has such a gear, the assumptions on the page {{tool design.trace}} say so. You can calculate a pair with profile shift on the page {{tool calc.gearpair}}.

You find the ranges of every arrangement on the same page, in the table of inputs of the step for the tooth numbers. The number of planets is also part of the search. Every number you enter in {{param planet_counts}} is tried separately. You can enter at least 3 and at most 5 planets. The table that says how the load is shared among the planets covers these numbers (AGMA 6123-C16, Table 7).
