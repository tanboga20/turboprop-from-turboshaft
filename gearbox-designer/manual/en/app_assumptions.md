# Assumptions

Not every value is known in a preliminary design. The app uses an assumption in place of an unknown value. This chapter lists the fixed values of the design calculation with their sources. The assumptions of the calculation pages are on those pages, in the part {{ui page_panel_scope}}.

If the source column does not name a document, it says **assumption of the app**. The app chose this value, and it does not come from a document. The reason is on the page {{tool design.trace}}. That page writes {{ui prefix_app}} beside such a value.

These values do not belong to a single engine. The app uses them for all engines.

## Ratio and tooth numbers

| Symbol | What does it describe? | Value | Source |
| --- | --- | --: | --- |
| $i_{tol}$ | How much the ratio may differ from the target | {{value study.derived.ratio.i_tol}} | Assumption of the app |
| $c_{min}$ | The smallest gap needed between the tooth tips of neighbouring planets. It is a multiple of the module. | {{value study.teeth.rules.c_min}} | Assumption of the app |
| $g_{post,min}$ | The smallest space needed for the post of the planet carrier | {{value study.stage2.g_post,min}} | Assumption of the app |
| $\alpha_{n}$ | Pressure angle | {{value study.stage1.α_n}} | ISO 53:1998, the angle of the basic rack |
| $\beta_{1}$ | Helix angle of the helical stage | {{value study.stage1.β_1}} | Assumption of the app |
| $\psi_{1}$ | Face width divided by the pinion diameter in the first stage | {{value study.stage1.ψ_1}} | Assumption of the app |
| $\psi_{2}$ | Face width divided by the diameter of the smaller gear in the planetary stage | {{value study.stage2.ψ_2}} | Assumption of the app |

## Gears

| Symbol | What does it describe? | Value | Source |
| --- | --- | --: | --- |
| $K_{A}$ | How much the engine and the propeller make the load fluctuate | {{value study.stage1.K_A}} | ISO 6336-1:2019, Table 4 |
| $K_{v}$ | The load added by the vibration of the turning gears | {{value study.stage1.K_v}} | Assumption of the app |
| $K_{H\beta}$ | The uneven spread of the load over the face width | {{value study.stage1.K_Hβ}} | Assumption of the app |
| $K_{H\alpha}$ | The uneven split of the load between the teeth in mesh at the same time | {{value study.stage1.K_Hα}} | Assumption of the app |
| $K_{\gamma}$ | The uneven split of the load between the planets. The value is for the number of planets chosen in the T700 example. | {{value study.stage2.K_γ}} | AGMA 6123-C16, Table 7, level 3. For three planets 1.05, an assumption (NASA TM-105651) |
| $Z_{LvR}$ | The joint effect of the oil, the pitch line speed and the surface roughness | {{value study.stage1.Z_LvR}} | Assumption of the app |
| $Z_{NT}$ | Life factor of the tooth surface when the whole life is at full torque. With a mission profile each gear gets its own. | {{value study.stage1.Z_NT,full}} | ISO 6336-2:2019, Table 5 |
| $Y_{NT}$ | Life factor of the tooth root when the whole life is at full torque. With a mission profile each gear gets its own. | {{value study.stage1.Y_NT,full}} | ISO 6336-3:2019, Table 3 |
| $Z_{NT,st}$ | Life factor of the tooth surface under the short-time torque | {{value study.stage1.Z_NT,st}} | ISO 6336-2:2019, static load |
| $Y_{NT,st}$ | Life factor of the tooth root under the short-time torque | {{value study.stage1.Y_NT,st}} | ISO 6336-3:2019, static load |
| $Y_{M,planet}$ | The bending of a planet tooth in both directions | {{value study.stage2.Y_M,planet}} | ISO 6336-3:2019 |
| $\sigma_{Hlim,ring}$ | Contact fatigue limit of the nitrided ring | {{value study.stage2.σ_Hlim,ring}} | ISO 6336-5, quality MQ |
| $\sigma_{Flim,ring}$ | Tooth root fatigue limit of the nitrided ring | {{value study.stage2.σ_Flim,ring}} | ISO 6336-5, quality MQ |

The strength of the sun, the planets and the gears in a parallel stage is not fixed. It comes from the input {{param gear_steel}} (ISO 6336-5:2016, case-hardening steel).

## Shafts

| Symbol | What does it describe? | Value | Source |
| --- | --- | --: | --- |
| $S_{ut}$ | Tensile strength of the shaft steel (AISI 4340) | {{value study.layout.shafts.S_ut}} | MIL-HDBK-5J, p. 2-25 (180 ksi) |
| $S_{y}$ | Yield strength of the shaft steel | {{value study.layout.shafts.S_y}} | MIL-HDBK-5J, p. 2-25 (163 ksi, 1124 MPa). The app rounds it down. |
| $d_{i}/d_{o}$ | Inner diameter of the shaft divided by its outer diameter | {{value study.layout.shafts.d_i/d_o}} | Assumption of the app |
| $K_{f}$ | Notch factor in bending | {{value study.layout.shafts.K_f}} | Assumption of the app. Method: Shigley, 10th edition. |
| $K_{fs}$ | Notch factor in torsion | {{value study.layout.shafts.K_fs}} | Assumption of the app. Method: Shigley, 10th edition. |
| $n_{f,min}$ | The smallest fatigue safety factor allowed | {{value study.layout.shafts.n_f,min}} | Assumption of the app |
| $k_{ult}$ | The multiple of the limit load used in the check against breakage | {{value study.layout.shafts.k_ult}} | 14 CFR 23.303 |
| $k_{crit}$ | How much higher the critical speed must be than the running speed | {{value study.layout.critical.k_crit}} | Assumption of the app |

## Bearings

| Symbol | What does it describe? | Value | Source |
| --- | --- | --: | --- |
| $s_{0,min}$ | The smallest static safety factor allowed for a bearing | {{value study.layout.bearings.s_0,min}} | Assumption of the app |
| $k_{os}$ | Short-time overspeed | {{value study.layout.bearings.k_os}} | It comes from the inputs. In the example it is a chosen value. |
| $DN_{max}$ | Limit of the bore times the speed | {{value study.layout.bearings.DN_max}} | Assumption of the app |
| $D_{w}/D_{or}$ | Roller diameter divided by the outer ring diameter in the planet bearing | {{value study.layout.bearings.D_w/D_or}} | Assumption of the app |
| $L_{w}/b_{2}$ | Roller length divided by the face width | {{value study.layout.bearings.L_w/b_2}} | Assumption of the app |
| $\psi$ | Relative clearance of the plain planet bearing | {{value pt6a.layout.bearings.ψ}} | Assumption of the app. The published range is 0.001–0.003 (US 12,173,661 B2). |
| $p_{en}$ | Pressure of the oil fed to the plain bearing | {{value pt6a.layout.bearings.p_en}} | Assumption of the app. Usually 0.05–0.2 MPa (ISO 7902-1:2026). |
| $d_{L}$ | Diameter of the oil hole | {{value pt6a.layout.bearings.d_L}} | Assumption of the app |
| $T_{ex,lim}$ | Highest temperature of the oil that leaves the plain bearing | 100 °C ({{value pt6a.layout.bearings.T_ex,lim}} in the PT6A example) | This is the limit given for general machinery (ISO 7902-3:2026, Table 4). The value in the PT6A example is an assumption of the app. |

## Mass and choice

The mass comes from the volume of the drawn parts and the density of their materials. The app adds no allowance to it. The chapter {{ref method_selection}} says which designs are drawn and weighed.

## Propeller loads and layout

The loads of the propeller, the mission and the places of the parts are not fixed. They change with the engine and the propeller. The page {{tool design.engine}} shows the value and the source of each one.

## How much does an assumption change the result?

You can see this in two ways. If the value is an input, use the page {{tool design.sensitivity}}. If the value is fixed, open the calculation page concerned and take the values from the design. Change the assumption there and calculate again.

> Caution: If the pitting safety factor is close to its limit, the result is very sensitive to $K_{H\beta}$ and $Z_{LvR}$. Look at the value of $K_{H\beta,lim}$ on the page {{tool design.trace}}. It shows how unevenly the load may spread over the face width at worst.
