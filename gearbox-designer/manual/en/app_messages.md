# Messages and what to do

When the app sees a problem it writes three things: what the problem is, in which direction the value has to change, and the allowed range. This appendix sorts the messages by where they appear. Where a message shows …, the app writes the number or the name of the moment; the … at the start of what to do is the name of the input that has to change.

In the calculators every message has a severity:

| Severity | Meaning |
| --- | --- |
| {{ui page_severity_error}} | The calculation could not be done or its result is not valid. Correct this first. |
| {{ui page_severity_warning}} | The calculation was done, but a limit is exceeded or an assumption is stretched. |
| {{ui page_severity_info}} | Information that does not change the result. |

A check whose state is {{ui page_state_not_evaluated}} does not count as passed. The reason stands in the column {{ui page_col_reason}} beside it.

## The inputs of the engine and the mission

When a number is outside its range or conflicts with another input, its field is marked and the {{ui ui_compute}} button stays off. The message suggests every input that can resolve the conflict alone, each on its own line with the bound of its value. A click on the name of the input goes to that field.

| Input | Why it conflicts | What to do |
| --- | --- | --- |
| {{param P_MC_kW}} | It is larger than the take-off power. | Lower the continuous power to the take-off power or below. |
| {{param P_req_kW}} | The engine cannot give this power on the hottest day. | Lower the power needed or the hottest day, take a lower airfield, or choose a more powerful engine. |
| {{param flat_pct}} | Too small to hold the power up to the hottest day, or too large to keep the power the aircraft needs. | Bring the reduction into the range shown. If the range is empty, the engine is not enough for this request. |
| {{param V_cruise_kmh}} | The speed of the aircraft alone reaches the tip Mach limit; no propeller speed fits. | Lower the cruise speed or reconsider the {{param M_tip_max}}. |
| {{param n_prop_rpm}} | The ratio falls outside the ratio window of the architectures. | Enter a speed within the range shown or allow another architecture. |
| {{param n_prop_rpm}} | The tip Mach limit is exceeded in cruise or at take-off. | Lower the speed or choose a propeller of smaller diameter. |
| {{param architecture}} | The architecture does not go with the axis or the direction of rotation asked for. | Choose {{ui choice_architecture_auto}} or change the inputs of the axis and the direction of rotation. |
| {{param prop_blades}}, {{param planet_counts}} | Not a whole number. | Enter a whole number. |

Messages about how a number is written:

| Message | What to do |
| --- | --- |
| {{ui ui_bad_number}} | In the English interface use a point for the decimals. |
| {{ui ui_group_read}} | The comma you typed was read as a thousands separator. If you mean decimals, use a point. |
| {{ui ui_one_number}} | The field takes a single number. Several values are typed only for the planet counts. |

## When no design is found

Even with inputs that fit, it can happen that no design comes out. The message says at which condition the sets were dropped, with their numbers, and gives the best value reached at the condition that dropped the most. If this value is close to the limit, a small change is enough; if it is far away, the architecture or the mission does not fit.

| Reason | What to do |
| --- | --- |
| no architecture passed the screening | Change the axis, the direction of rotation or the propeller speed: {{ref method_screening}}. |
| no tooth set meets every tooth-count rule | Change the propeller speed a little or add other numbers to the input {{param planet_counts}}. |
| gear safety factors | Choose a stronger gear steel or reconsider the safety factors asked for. |
| planet gap | Try fewer planets. |
| planet bearing life or static safety | Set the input {{param planet_bearing}} to {{ui choice_planet_bearing_plain}}, reconsider the life asked for, or try more planets. |
| planet bearing oil film, mean pressure or oil outlet temperature | Try more planets, lower the inlet temperature of the oil. Raise the allowable pressure only with data of the bearing maker. |
| a shaft finds no diameter | Check the thrust, the mass and the moment of inertia of the propeller. |
| a main bearing exceeds the DN limit | The speed of the shaft is too high for this diameter: another architecture or a smaller torque is needed. |
| a shaft misses the critical speed margin | Check the mass of the propeller. |
| a gear's root circle lies inside its shaft | The gear has stayed small for the load of its shaft. Raise the {{param m_min_mm}} or the pitting safety asked for; both give a larger gear. |
| the rules of the axis offset | Lower the {{param offset_min_mm}} to the value the message gives. |
| the pitch line speed limit | In M1 set the input {{param stage1_tooth}} to {{ui choice_stage1_tooth_helical}} (the limit of helical teeth is higher), or try another architecture. |

## Design warnings

They appear on the {{tool design.result}} page when a run has given a design. They do not make the design invalid; they show the places to look at in the detail design.

{{messages design}}

## The calculators

### In every calculator

| Message | What to do |
| --- | --- |
| {{ui calc_input_missing}} | {{ui calc_input_missing_action}} |
| {{ui calc_input_low}} | {{ui calc_input_low_action}} |
| {{ui calc_input_high}} | {{ui calc_input_high_action}} |
| {{ui calc_input_integer}} | {{ui calc_input_integer_action}} |
| {{ui calc_input_choice}} | {{ui calc_input_choice_action}} |
| {{ui calc_input_table}} | {{ui calc_input_table_action}} |

When the {{ui page_from_design}} button is off, its tooltip says why:

| Tooltip | What to do |
| --- | --- |
| {{ui page_tip_from_design_none}} | Compute a design first. |
| {{ui page_tip_from_design_failed}} | Correct the problem the message of the design names. |
| {{ui page_tip_from_design_stale}} | Compute the design again. |
| {{ui page_tip_from_design_empty}} | Enter the values by hand; the selected architecture has no such part. |

### {{tool calc.gearpair}}

{{messages gearpair}}

### {{tool calc.planetary}}

{{messages planetary}}

### {{tool calc.bearing}}

{{messages bearing}}

### {{tool calc.plainbearing}}

{{messages plainbearing}}

### {{tool calc.shaft}}

{{messages shaft}}

### {{tool calc.shafthub}}

{{messages shafthub}}

### {{tool calc.bolt}}

{{messages bolt}}

### {{tool calc.efficiency}}

{{messages efficiency}}

### {{tool calc.lube}}

{{messages lube}}

### {{tool calc.fits}}

{{messages fits}}

### {{tool calc.gdt}}

{{messages gdt}}

### {{tool calc.stack}}

{{messages stack}}

## The project file

| Message | What to do |
| --- | --- |
| {{ui project_err_json}} | Choose a file saved by the app (its extension is `.rgbproj.json`). |
| {{ui project_err_schema}} | Choose a file saved by the app. |
| {{ui project_err_version}} | Install the newer version of the app. |
| {{ui project_err_write}} | Choose another folder or close the program that holds the file open. |
| {{ui project_note_input}} | You need not do anything. The file was written by an earlier version, and that input no longer exists. |
| {{ui project_note_value}} | Check the value of the input and type it again if needed. |

## An unexpected error

When the app meets an error it does not expect, it writes it in the status line and goes on working. The {{ui project_about_report}} button in the {{ui project_about_button}} window writes the message of the error and the versions into a ZIP file. Your user name and the path of your user folder are masked in the file.
