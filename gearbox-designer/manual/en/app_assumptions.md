# Assumptions

Not every value is known in a preliminary design. The app uses an assumption in place of an unknown value. This chapter lists the fixed values of the design calculation with their sources. The assumptions of the calculation pages are on those pages, in the part {{ui page_panel_scope}}.

If the source column does not name a document, it holds one of these two phrases:

- **T700 example.** The value was taken from a gearbox designed earlier for the T700. The reason is written there, but it does not always rest on a standard. The page {{tool design.trace}} writes {{ui prefix_earlier}} beside these values.
- **Assumption of the app.** The app chose the value, and it does not come from a document.

These values do not belong to a single engine. The app uses them for all engines.

## Ratio and tooth numbers

| Symbol | What does it describe? | Value | Source |
| --- | --- | --: | --- |
| $i_{tol}$ | How much the ratio may differ from the target | {{value study.derived.ratio.i_tol}} | T700 example |
| $c_{min}$ | The smallest gap needed between the tooth tips of neighbouring planets. It is a multiple of the module. | {{value study.teeth.rules.c_min}} | T700 example |
| $g_{post,min}$ | The smallest space needed for the post of the planet carrier | {{value study.stage2.g_post,min}} | T700 example |
| $\alpha_{n}$ | Pressure angle | {{value study.stage1.α_n}} | T700 example. It is the angle of the basic rack of ISO 53:1998. |
| $\beta_{1}$ | Helix angle of the helical stage | {{value study.stage1.β_1}} | T700 example |
| $\psi_{1}$ | Face width divided by the pinion diameter in the first stage | {{value study.stage1.ψ_1}} | T700 example |
| $\psi_{2}$ | Face width divided by the diameter of the smaller gear in the planetary stage | {{value study.stage2.ψ_2}} | T700 example |

## Gears

| Symbol | What does it describe? | Value | Source |
| --- | --- | --: | --- |
| $K_{A}$ | How much the engine and the propeller make the load fluctuate | {{value study.stage1.K_A}} | ISO 6336-1:2019, Table 4 |
| $K_{v}$ | The load added by the vibration of the turning gears | {{value study.stage1.K_v}} | T700 example |
| $K_{H\beta}$ | The uneven spread of the load over the face width | {{value study.stage1.K_Hβ}} | T700 example |
| $K_{H\alpha}$ | The uneven split of the load between the teeth in mesh at the same time | {{value study.stage1.K_Hα}} | T700 example |
| $K_{\gamma}$ | The uneven split of the load between the planets. The value is for the number of planets chosen in the T700 example. | {{value study.stage2.K_γ}} | AGMA 6123-C16, Table 7, level 3 |
| $Z_{LvR}$ | The joint effect of the oil, the pitch line speed and the surface roughness | {{value study.stage1.Z_LvR}} | T700 example |
| $Z_{NT}$ | Life factor of the tooth surface | {{value study.stage1.Z_NT}} | T700 example |
| $Y_{NT}$ | Life factor of the tooth root | {{value study.stage1.Y_NT}} | T700 example |
| $Z_{NT,st}$ | Life factor of the tooth surface under the short-time torque | {{value study.stage1.Z_NT,st}} | T700 example |
| $Y_{NT,st}$ | Life factor of the tooth root under the short-time torque | {{value study.stage1.Y_NT,st}} | T700 example |
| $Y_{M,planet}$ | The bending of a planet tooth in both directions | {{value study.stage2.Y_M,planet}} | T700 example |
| $\sigma_{Hlim,ring}$ | Contact fatigue limit of the nitrided ring | {{value study.stage2.σ_Hlim,ring}} | T700 example |
| $\sigma_{Flim,ring}$ | Tooth root fatigue limit of the nitrided ring | {{value study.stage2.σ_Flim,ring}} | T700 example |

The strength of the sun, the planets and the gears in a parallel stage is not fixed. It comes from the input {{param gear_steel}} (ISO 6336-5:2016, case-hardening steel).

## Shafts

| Symbol | What does it describe? | Value | Source |
| --- | --- | --: | --- |
| $S_{ut}$ | Tensile strength of the shaft steel (AISI 4340) | {{value study.layout.shafts.S_ut}} | T700 example |
| $S_{y}$ | Yield strength of the shaft steel | {{value study.layout.shafts.S_y}} | T700 example |
| $d_{i}/d_{o}$ | Inner diameter of the shaft divided by its outer diameter | {{value study.layout.shafts.d_i/d_o}} | T700 example |
| $K_{f}$ | Notch factor in bending | {{value study.layout.shafts.K_f}} | T700 example |
| $K_{fs}$ | Notch factor in torsion | {{value study.layout.shafts.K_fs}} | T700 example |
| $n_{f,min}$ | The smallest fatigue safety factor allowed | {{value study.layout.shafts.n_f,min}} | T700 example |
| $k_{ult}$ | The multiple of the limit load used in the check against breakage | {{value study.layout.shafts.k_ult}} | T700 example |
| $k_{crit}$ | How much higher the critical speed must be than the running speed | {{value study.layout.critical.k_crit}} | T700 example |

## Bearings

| Symbol | What does it describe? | Value | Source |
| --- | --- | --: | --- |
| $s_{0,min}$ | The smallest static safety factor allowed for a bearing | {{value study.layout.bearings.s_0,min}} | T700 example |
| $k_{os}$ | Short-time overspeed | {{value study.layout.bearings.k_os}} | T700 example |
| $DN_{max}$ | Limit of the bore times the speed | {{value study.layout.bearings.DN_max}} | T700 example |
| $D_{w}/D_{or}$ | Roller diameter divided by the outer ring diameter in the planet bearing | {{value study.layout.bearings.D_w/D_or}} | T700 example |
| $L_{w}/b_{2}$ | Roller length divided by the face width | {{value study.layout.bearings.L_w/b_2}} | T700 example |
| $\psi$ | Relative clearance of the plain planet bearing | {{value pt6a.layout.bearings.ψ}} | Assumption of the app. The published range is 0.001–0.003 (US 12,173,661 B2). |
| $p_{en}$ | Pressure of the oil fed to the plain bearing | {{value pt6a.layout.bearings.p_en}} | Assumption of the app. Usually 0.05–0.2 MPa (ISO 7902-1:2026). |
| $d_{L}$ | Diameter of the oil hole | {{value pt6a.layout.bearings.d_L}} | Assumption of the app |
| $T_{ex,lim}$ | Highest temperature of the oil that leaves the plain bearing | 100 °C ({{value pt6a.layout.bearings.T_ex,lim}} in the PT6A example) | This is the limit given for general machinery (ISO 7902-3:2026, Table 4). The value in the PT6A example is an assumption of the app. |

## Mass and choice

| Symbol | What does it describe? | Value | Source |
| --- | --- | --: | --- |
| $s_{misc}$ | The share added to the mass for seals, pipes, bolts and sensors | {{value study.mass.s_misc}} | T700 example |
| $\Delta{m}$ | The largest difference in mass between designs that count as equally light | {{value study.select.Δm}} | T700 example |

## Propeller loads and layout

The loads of the propeller, the mission and the places of the parts are not fixed. They change with the engine and the propeller. The page {{tool design.engine}} shows the value and the source of each one.

## How much does an assumption change the result?

You can see this in two ways. If the value is an input, use the page {{tool design.sensitivity}}. If the value is fixed, open the calculation page concerned and take the values from the design. Change the assumption there and calculate again.

> Caution: If the pitting safety factor is close to its limit, the result is very sensitive to $K_{H\beta}$ and $Z_{LvR}$. Look at the value of $K_{H\beta,lim}$ on the page {{tool design.trace}}. It shows how unevenly the load may spread over the face width at worst.
