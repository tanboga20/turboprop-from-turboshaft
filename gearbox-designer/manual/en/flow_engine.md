# From the engine to the inputs

This chapter describes the first stage of the design. You collect the data of the engine and the aircraft, and you say in numbers what you want from the gearbox. Every later calculation rests on these numbers. A mistake here makes the whole gearbox wrong in the end.

## The whole way

| Stage | What do you give? | What do you get? |
| --- | --- | --- |
| 1. Inputs | Engine, propeller, mission, limits | A task without conflicts |
| 2. Arrangement | A decision: which arrangement? | Tooth counts, sizes and mass |
| 3. Detailed calculations | The design | Results for shafts, bearings, oil and bolts |
| 4. CAD | The design and your own changes | Parts, assembly, parts list |
| 5. Production and maintenance | The data of the workshop | Route, inspection, cost, maintenance plan |
| 6. Reports | The finished design | Files |

The way is seldom straight. If a result is not sufficient, you go back, change an input and calculate again. This is no mistake, it is how a design moves forward.

## Which pages?

This stage has two pages: {{tool design.engine}} and {{tool design.accessories}}.

{{shot flow_engine_inputs}}

## In which order?

### 1. Describe the engine

If your engine is in the library, choose it in the list {{ui ui_example}}. If not, find the type certificate data sheet (TCDS) of the engine. The aviation authority publishes this document, and it gives the limits allowed for the engine.

At least three numbers are needed for the engine: {{param P_TO_kW}}, {{param P_MC_kW}} and {{param n_out_rpm}}. If there is a {{param T_lim_Nm}}, enter it too. From these numbers the app finds the torque of the gears.

### 2. Enter what the aircraft needs

{{param P_req_kW}} and {{param dT_hot_C}} belong together. In hot air the engine gives less power. The app checks whether the engine is sufficient on the hottest day.

If the engine has more power than needed, you can reduce it on purpose. This is called flat rating. The engine can give this lower power on a hot day too. The gearbox is then designed for a smaller torque.

### 3. Choose the propeller

The propeller speed sets the gear ratio. It is therefore one of the numbers with the largest effect on the design:

- If the speed goes down, the ratio and the torque grow. The gearbox becomes heavier.
- If the speed goes up, the blade tips come close to the speed of sound. The propeller loses efficiency and gets louder.

The app finds the highest allowed speed from {{param M_tip_max}}. If the document of the propeller gives a rated speed, use it.

### 4. Describe the mission

The life of a bearing depends on how long it runs at which torque. If you know the steps of the flight, enter their time shares and torque shares one by one. If not, use the option {{ui choice_mission_mode_continuous}}. This option is heavier than most missions, so it is on the safe side.

### 5. Set the limits

{{param SH_min}} and {{param SF_min}} say how safe the teeth must be. A higher limit means a heavier gearbox. {{param L10_req_h}} does the same for the bearings. L10 is the life that 90% of identical bearings reach.

### 6. Choose the accessories

The oil pump, the generator and the governor of the engine need a drive too. On the page {{tool design.accessories}} choose which of them the gearbox drives. Accessories driven by the engine’s own gearbox stay off, and the reason is given beside them.

## The decisions you make

| Decision | What do you look at? | What does your choice change? |
| --- | --- | --- |
| Propeller speed | The document of the propeller, the tip Mach limit | Ratio, torque and mass |
| Reducing the power | The power the aircraft needs, the hottest day | Torque and mass |
| Position of the propeller axis | The room in the nose or the wing of the aircraft | The arrangements that are tried |
| Bearing life | Your goal for the maintenance interval | The size of the bearings |
| Gear steel and its quality | The quality the workshop can make | The size of the teeth and the cost |

If you do not know a value, do not make one up. If the field may stay empty, leave it empty. The app then either states its own assumption or leaves the check at {{ui page_state_not_evaluated}}. Both are more honest than an unknown number.

## Before you go on

- The state of all three steps must be {{ui ui_step_ok}}.
- No red conflict may be left. If there is one, the app says which value must come to which limit.
- You must know the source of every value: is it a document, your decision or an assumption?
- If {{param P_req_kW}} is empty, nobody has checked whether the engine is sufficient. Go on only if you are aware of this.

## What goes to the next stage?

When you press {{ui ui_compute}}, the app works with a copy of these inputs. If you change an input afterwards, the result on screen becomes old. The pages that show the result say so and write no files from an old result. When you calculate again, everything is updated.

The app looks for the lightest design. If you have another goal, open the page {{tool design.goals}} after the calculation.

The next chapter: {{ref flow_architecture}}.
