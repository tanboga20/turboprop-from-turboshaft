# Assumptions

Not every value is known in a preliminary design. In the place of the unknown ones the app assumes a value. This appendix lists the fixed assumptions of the design calculation with their sources. The assumptions of the calculators stand on their own pages, in the part {{ui page_panel_scope}}.

Two phrases in the source column are not the name of a document:

- **Earlier study**: it is assumed in the T700 study (turboprop-from-turboshaft). The reason is written there, but it need not come from a standard.
- **Assumption of the app**: the app chose the value.

## Ratio and tooth counts

| Symbol | What it sets | Value | Source |
| --- | --- | --: | --- |
| $i_{tol}$ | The relative difference from the target ratio that is allowed | {{value study.derived.ratio.i_tol}} | earlier study |
| $c_{min}$ | The least gap between the tooth tips of neighbouring planets (a multiple of the module) | {{value study.teeth.rules.c_min}} | earlier study |
| $g_{post,min}$ | The least gap left for the carrier post | {{value study.stage2.g_post,min}} | earlier study |
| $\alpha_{n}$ | Pressure angle | {{value study.stage1.α_n}} | earlier study; the basic rack of ISO 53:1998 |
| $\beta_{1}$ | Helix angle of the helical stage | {{value study.stage1.β_1}} | earlier study |
| $\psi_{1}$ | Face width divided by the pinion diameter in the first stage | {{value study.stage1.ψ_1}} | earlier study |
| $\psi_{2}$ | Face width divided by the diameter of the smaller gear in the planetary stage | {{value study.stage2.ψ_2}} | earlier study |

## Load and strength factors of the gears

| Symbol | What it sets | Value | Source |
| --- | --- | --: | --- |
| $K_{A}$ | The load fluctuation from the engine and the propeller | {{value study.stage1.K_A}} | ISO 6336-1:2019, Table 4 |
| $K_{v}$ | The vibration of the running gears | {{value study.stage1.K_v}} | earlier study |
| $K_{H\beta}$ | The spread of the load over the face width | {{value study.stage1.K_Hβ}} | earlier study |
| $K_{H\alpha}$ | The spread of the load over the teeth in mesh | {{value study.stage1.K_Hα}} | earlier study |
| $K_{\gamma}$ | The spread of the load over the planets (at the planet count selected in the T700 study) | {{value study.stage2.K_γ}} | AGMA 6123-C16, Table 7, level 3 |
| $Z_{LvR}$ | Oil, speed and surface roughness | {{value study.stage1.Z_LvR}} | earlier study |
| $Z_{NT}$ | Life factor in contact | {{value study.stage1.Z_NT}} | earlier study |
| $Y_{NT}$ | Life factor at the tooth root | {{value study.stage1.Y_NT}} | earlier study |
| $Z_{NT,st}$ | Contact under the short-time torque | {{value study.stage1.Z_NT,st}} | earlier study |
| $Y_{NT,st}$ | Tooth root under the short-time torque | {{value study.stage1.Y_NT,st}} | earlier study |
| $Y_{M,planet}$ | The bending of a planet tooth both ways | {{value study.stage2.Y_M,planet}} | earlier study |
| $\sigma_{Hlim,ring}$ | Contact limit of the nitrided ring gear | {{value study.stage2.σ_Hlim,ring}} | earlier study |
| $\sigma_{Flim,ring}$ | Bending limit of the nitrided ring gear | {{value study.stage2.σ_Flim,ring}} | earlier study |

The strength of the sun, the planets and the gears of a parallel stage is not fixed; it comes from the input {{param gear_steel}} (ISO 6336-5:2016, case-carburised steel).

## Shafts

| Symbol | What it sets | Value | Source |
| --- | --- | --: | --- |
| $S_{ut}$ | Tensile strength of the shaft steel (AISI 4340) | {{value study.layout.shafts.S_ut}} | earlier study |
| $S_{y}$ | Yield strength of the shaft steel | {{value study.layout.shafts.S_y}} | earlier study |
| $d_{i}/d_{o}$ | Inner diameter divided by the outer diameter | {{value study.layout.shafts.d_i/d_o}} | earlier study |
| $K_{f}$ | Notch factor in bending | {{value study.layout.shafts.K_f}} | earlier study |
| $K_{fs}$ | Notch factor in torsion | {{value study.layout.shafts.K_fs}} | earlier study |
| $n_{f,min}$ | Least fatigue safety factor | {{value study.layout.shafts.n_f,min}} | earlier study |
| $k_{ult}$ | Multiple of the limit load in the check against breakage | {{value study.layout.shafts.k_ult}} | earlier study |
| $k_{crit}$ | Margin of the critical speed above the running speed | {{value study.layout.critical.k_crit}} | earlier study |

## Bearings

| Symbol | What it sets | Value | Source |
| --- | --- | --: | --- |
| $s_{0,min}$ | Least static safety | {{value study.layout.bearings.s_0,min}} | earlier study |
| $k_{os}$ | Short-time overspeed | {{value study.layout.bearings.k_os}} | earlier study |
| $DN_{max}$ | Limit of the bore times the speed | {{value study.layout.bearings.DN_max}} | earlier study |
| $D_{w}/D_{or}$ | Roller diameter divided by the outer ring diameter in the planet bearing | {{value study.layout.bearings.D_w/D_or}} | earlier study |
| $L_{w}/b_{2}$ | Roller length divided by the face width | {{value study.layout.bearings.L_w/b_2}} | earlier study |
| $\psi$ | Relative clearance of the plain planet bearing | {{value pt6a.layout.bearings.ψ}} | assumption of the app; US 12,173,661 B2: 0.001–0.003 |
| $p_{en}$ | Oil feed pressure of the plain bearing | {{value pt6a.layout.bearings.p_en}} | assumption of the app; ISO 7902-1:2026: usually 0.05–0.2 MPa |
| $d_{L}$ | Diameter of the oil hole | {{value pt6a.layout.bearings.d_L}} | assumption of the app |
| $T_{ex,lim}$ | Highest outlet temperature of the oil | {{value pt6a.layout.bearings.T_ex,lim}} | ISO 7902-3:2026, Table 4 |

## Mass and choice

| Symbol | What it sets | Value | Source |
| --- | --- | --: | --- |
| $s_{misc}$ | The share added for seals, tubes, bolts and sensors | {{value study.mass.s_misc}} | earlier study |
| $\Delta{m}$ | The mass band of the designs that count as equally light | {{value study.select.Δm}} | earlier study |

<!-- Place of: the loads, the mission and the layout taken for the engine (heading: Loads and layout). -->

## What a change of the value changes

There are two ways to see how an assumption affects the result. For the values that are inputs, use the {{tool design.sensitivity}} tool. For the fixed ones, open the calculator concerned, take the values from the design and change the assumption there.

> Caution: When the margin of the contact safety is small, the result is very sensitive to $K_{H\beta}$ and $Z_{LvR}$. $K_{H\beta,lim}$ in the calculation trace says how unevenly the load may spread over the face width at worst.
