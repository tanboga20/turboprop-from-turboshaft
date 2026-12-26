# Choosing the arrangement

At this stage the app finds the design and you judge it. Your most important decision is the arrangement. The arrangement is how the gears and shafts are placed in the gearbox. All later parts depend on it.

## Five arrangements

A gearbox has one or two stages. A stage is a group of gears that lowers the speed once. There are two kinds:

- **Offset stage:** A small gear drives a large gear. The two shafts lie side by side, so the propeller moves away from the engine axis.
- **Planetary stage:** The sun gear in the middle drives the planets around it. The planets roll inside the outer ring gear. The load is shared by several planets, so the stage is small and light.

| Arrangement | Propeller axis | In short |
| --- | --- | --- |
| {{ui arch_M0_name}} | Offset | Fewest parts. One stage cannot give a large ratio. |
| {{ui arch_M1_name}} | Offset | The first stage moves the axis, the second raises the torque. |
| {{ui arch_M2_name}} | Coaxial | It gives a large ratio and stays in line with the engine. It has many parts. |
| {{ui arch_M3_name}} | Offset | The load is split into two paths. There is no planet carrier. |
| {{ui arch_M4_name}} | Coaxial | It is short because it has a single stage. Its ratio is limited. |

The codes M0 to M4 are the app’s own and are not found in other sources. The arrangements themselves are well known. In other sources, look for these names:

- **M0:** single-stage parallel shaft
- **M1:** parallel stage followed by a planetary stage
- **M2:** two-stage planetary (epicyclic)
- **M3:** split torque or split path, with two intermediate shafts
- **M4:** single-stage planetary

## Which pages?

| Page | Which question does it answer? |
| --- | --- |
| {{tool design.result}} | What came out, and what must I look at? |
| {{tool design.arch}} | Why this arrangement and not the others? |
| {{tool design.view}} | What does it look like, and how does it turn? |
| {{tool design.trace}} | Where does this number come from? |
| {{tool design.validation}} | How far off was the app for real gearboxes? |
| {{tool design.sensitivity}} | Which input changes the result most? |
| {{tool design.goals}} | Do I want a more efficient or a longer-lived gearbox in place of the lightest one? |
| {{tool design.audit}} | Which of the conditions asked for in aviation does the design pass? |
| {{tool design.compare}} | Why did two calculations give different results? |
| {{tool design.history}} | What did I try before? |
| {{tool design.agb}} | What must the gearbox that drives the accessories look like? |

## In which order?

### 1. Calculate first, then rule out

If the position of the propeller is not fixed, leave the field {{param architecture}} at {{ui choice_architecture_auto}}. The app first takes out the arrangements that do not suit the engine. Then it finds the lightest design of every arrangement that is left.

### 2. Compare the arrangements

{{shot flow_architecture_table}}

On the page {{tool design.arch}} every row is one arrangement. Look at these columns:

- {{ui ui_arch_col_mass}}: This is the total mass of the drawn parts of the arrangement. The lightest arrangement comes first.
- {{ui ui_arch_col_eta}}: A high efficiency means less fuel and less heat. This column does not affect the ranking, you judge it yourself.
- {{ui ui_arch_col_label}}: For a validated arrangement the stage ratios have matched those of a real gearbox. The mass, the life and the safety are not validated. For an experimental one there is no such comparison, or it did not hold. Treat that result with more care.

### 3. Settle the warnings one by one

For every warning on the page {{tool design.result}} choose one of three ways:

1. Correct the input in the warning and calculate again.
2. Study the point in detail on its calculation page.
3. Note why you accept it. You will have to give this reason in your report.

### 4. Find the input with the largest effect

The page {{tool design.sensitivity}} changes the inputs you choose one at a time. The input with the longest bar changes the result most. You must be sure of the value of that input. For an input with a short bar, a small mistake does not matter.

### 5. Try another goal

The app chooses the lightest design. If efficiency, life, size or cost matters more to you, open the page {{tool design.goals}}. The page finds several designs. For each one it says what it gains and what it loses against the lightest design.

### 6. Calculate the accessory gearbox

If the gearbox drives accessories, calculate the second gearbox on the page {{tool design.agb}}. This gearbox takes its power from the main one. The page also says how this extra load affects the main gearbox. If the box moves the propeller forward, the propeller shaft may be too thin. Then press the button {{ui agbpage_again}}. The app calculates the main gearbox again with the room of the second one.

## The decisions you make

| Decision | What do you look at? | How should you think about it? |
| --- | --- | --- |
| Arrangement | The room in the aircraft, mass, efficiency | If the difference is small, choose the one with fewer parts. |
| Planet count | The table {{ui ui_table_title}} | More planets share the load, but there are more parts. |
| Planet bearing | Is the bearing life sufficient? | If a rolling bearing does not fit, try the plain bearing. Its wear is not calculated. |
| Strength margin | The section {{ui design_result_warnings}} | If the margin is very close to the limit, raise the limits. |

In a plain bearing a thin film of oil separates the parts. There are no rollers or balls.

## If no design comes out

With some inputs no arrangement can meet all checks. The app then does not make up a result, and it gives the reason. Try the following in this order:

1. Leave the arrangement and the position of the propeller axis free.
2. Enter 3, 4 and 5 in the field {{param planet_counts}}.
3. Raise the propeller speed within the allowed range. This makes the ratio smaller.
4. Choose a stronger gear steel.

Lowering the safety limits is the last way. Those limits are there for a reason.

## Before you go on

- The chosen arrangement must suit the aircraft.
- You must have an answer to every warning.
- You must have seen on the page {{tool design.audit}} which conditions the design fails.
- You must know which input changes the mass and the life most.
- The result must be up to date. If the card says {{ui ui_badge_stale}}, calculate again.

## What goes to the next stage?

The tooth counts, sizes, torques and loads of the chosen design go to all other pages by themselves. You do not have to carry them over by hand. The chapter {{ref flow_calculations}} explains how to study this design part by part.
