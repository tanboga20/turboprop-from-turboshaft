# Messages and what to do

When the app sees a problem, it tells you three things. It says what the problem is, which way the value should change and which range is allowed. This chapter sorts the messages by the place where they appear.

Where a message shows …, the app puts the number or the name of the moment. The … at the start of what to do is the name of the input you should change.

On the calculation pages every message has a severity:

| Severity | Meaning |
| --- | --- |
| {{ui page_severity_error}} | The calculation could not be done, or the result is not valid. Correct this first. |
| {{ui page_severity_warning}} | The calculation was done, but a limit is exceeded or an assumption is stretched. |
| {{ui page_severity_info}} | This is a detail you should know. It does not change the result. |

If {{ui page_state_not_evaluated}} stands beside a check, the check does not count as passed. The reason is in the column {{ui page_col_reason}}.

## The inputs of the engine and the mission

A number can be outside its allowed range or conflict with another input. The app then marks the field and switches off the button {{ui ui_compute}}. The message lists every input that can solve the problem alone, each on its own line. You also see the limit of that input beside it. If you click the name of the input, you go to its field.

| Input | What is the problem? | What to do? |
| --- | --- | --- |
| {{param P_MC_kW}} | It is larger than the take-off power. | Reduce the continuous power. It can be at most as large as the take-off power. |
| {{param P_req_kW}} | The engine cannot give this power on the hottest day. | Reduce the power needed or the highest temperature. You can also choose a lower airfield or a more powerful engine. |
| {{param flat_pct}} | With this reduction the engine cannot give the same power on the hottest day. Or the power falls below what the aircraft needs. | Bring the reduction into the range of the message. If the range is empty, the engine is not enough for this request. |
| {{param V_cruise_kmh}} | The speed of the aircraft alone reaches the tip Mach limit. No propeller speed suits. | Reduce the cruise speed. Also check whether {{param M_tip_max}} is right. |
| {{param n_prop_rpm}} | The ratio needed is outside the range the gear arrangements can give. | Enter a speed in the range of the message, or allow other arrangements too. |
| {{param n_prop_rpm}} | The propeller tips exceed the Mach limit in cruise or at take-off. | Reduce the speed or choose a propeller with a smaller diameter. |
| {{param architecture}} | The chosen arrangement does not suit the propeller axis or the direction of rotation asked for. | Choose {{ui choice_architecture_auto}}. Or change the inputs of the axis and the direction of rotation. |
| {{param prop_blades}}, {{param planet_counts}} | The value is not a whole number. | Enter a whole number. |

These messages are about the way a number is written:

| Message | What to do? |
| --- | --- |
| {{ui ui_bad_number}} | Use a point for decimals while the app is in English. |
| {{ui ui_group_read}} | The comma you typed grouped the thousands. If you want a decimal number, write it with a point. |
| {{ui ui_one_number}} | This field takes a single number. Only the field for the numbers of planets takes several values. |

## When no design is found

Even if the inputs are accepted, there may be no design. The message tells you what stood in the way most often and which value the best attempt reached. If this value is close to the limit, a small change is enough. If it is far away, the arrangement or the mission does not suit this engine.

| Reason | What to do? |
| --- | --- |
| No arrangement suits the axis, the direction of rotation and the ratio asked for. | Change the axis, the direction of rotation or the propeller speed: {{ref method_screening}}. |
| No choice of tooth numbers follows all the rules. | Change the propeller speed a little. You can also add other numbers to the input {{param planet_counts}}. |
| The safety factors of the gears are too small. | Choose the stronger steel in {{param gear_steel}}. If it is chosen already, enter a lower power or torque limit. |
| The gap between the planets is too small. | Try fewer planets. |
| The life of the planet bearing is too short. | Choose {{ui choice_planet_bearing_plain}} in {{param planet_bearing}}, or reduce {{param L10_req_h}}. |
| The static safety factor of the planet bearing is too small. | Choose {{ui choice_planet_bearing_plain}} in {{param planet_bearing}}. |
| The oil film, the pressure or the oil temperature of the plain planet bearing is outside its limit. | Try more planets or reduce {{param T_oil_in_C}}. Raise {{param p_plain_MPa}} only if you have data of the bearing maker. |
| A shaft is not sufficient even at the largest allowed diameter. | Try a lower power or torque limit. For the propeller shaft enter the mass and the moments of the propeller from its maker's data. |
| A main bearing exceeds the DN limit. | Reduce {{param n_prop_rpm}} for the propeller shaft and {{param n_out_rpm}} for the other shafts. |
| A shaft runs too close to its critical speed. | Reduce {{param overhang_mm}} for the propeller shaft and {{param n_out_rpm}} for the other shafts. |
| The root circle of a gear lies inside its shaft. | The gear is too small for the load of its shaft. Raise {{param m_min_mm}} or {{param SH_min}}. Both give a larger gear. |
| The axis offset does not reach the value asked for. | Reduce {{param offset_min_mm}} to the value in the message. |
| The pitch line speed of the teeth exceeds the limit. | In the arrangement M1 choose {{ui choice_stage1_tooth_helical}} in {{param stage1_tooth}}. The limit for helical teeth is higher. You can also try another arrangement. |

## Warnings about the design

If the app has found a design, these warnings appear on the page {{tool design.result}}. They do not make the design invalid. They show you where to look in the detailed design.

{{messages design}}

## Calculation pages

### On every calculation page

| Message | What to do? |
| --- | --- |
| {{ui calc_input_missing}} | {{ui calc_input_missing_action}} |
| {{ui calc_input_low}} | {{ui calc_input_low_action}} |
| {{ui calc_input_high}} | {{ui calc_input_high_action}} |
| {{ui calc_input_integer}} | {{ui calc_input_integer_action}} |
| {{ui calc_input_choice}} | {{ui calc_input_choice_action}} |
| {{ui calc_input_table}} | {{ui calc_input_table_action}} |

If the button {{ui page_from_design}} is off, move the mouse over it. The reason is written there:

| Reason | What to do? |
| --- | --- |
| {{ui page_tip_from_design_none}} | Calculate a design first. |
| {{ui page_tip_from_design_failed}} | Solve the problem shown on the page {{tool design.result}}. |
| {{ui page_tip_from_design_stale}} | Calculate the design again. |
| {{ui page_tip_from_design_empty}} | Enter the values by hand. The chosen arrangement does not have this part. |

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

### {{tool calc.thermal}}

{{messages thermal}}

### {{tool calc.film}}

{{messages film}}

### {{tool calc.special}}

{{messages special}}

### {{tool calc.noise}}

{{messages noise}}

### {{tool calc.blade}}

{{messages blade}}

## Advanced analysis

### {{tool advanced.torsion}}

{{messages torsion}}

### {{tool advanced.toothfea}}

{{messages toothfea}}

### {{tool advanced.carrierfea}}

{{messages carrierfea}}

### {{tool advanced.housingfea}}

{{messages housingfea}}

### {{tool advanced.housingtherm}}

{{messages housingtherm}}

## Project file

| Message | What to do? |
| --- | --- |
| {{ui project_err_json}} | Choose a file saved by the app. Its extension must be `.rgbproj.json`. |
| {{ui project_err_schema}} | Choose a file saved by the app. |
| {{ui project_err_version}} | Install the newer version of the app. |
| {{ui project_err_write}} | Choose another folder or close the program that holds the file open. |
| {{ui project_note_input}} | You need not do anything. The file was written by an older version, and this input no longer exists. |
| {{ui project_note_value}} | Check the value of the input and type it again if necessary. |

## If an unexpected error happens

The app writes it in the status line and continues to work. Open the window {{ui project_about_button}} and press the button {{ui project_about_report}}. The app writes the message of the error and the versions to a ZIP file. Your user name and the path of your user folder do not appear in the file.
