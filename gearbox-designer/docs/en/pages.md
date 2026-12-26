[Documents](../README.md) · **English** · [Türkçe](../tr/pages.md)

# List of the pages

The app has <!-- sayi:pages -->67<!-- /sayi --> pages. All of them are in the menu on the left. Ctrl+K finds a page by its name.

## Design

- **Engine and mission:** You enter your own engine, propeller, mission and limits. You can also start from an example: the library has <!-- sayi:engines -->6<!-- /sayi --> example engines and <!-- sayi:propellers -->22<!-- /sayi --> propellers. The source of every value stands beside it.
- **Arrangement comparison:** The app tries five gear arrangements and lists those that suit, from light to heavy. It also says why the others do not suit.
- **Goals:** Instead of the lightest design you can look for the most efficient, the longest-lived, the smallest, the cheapest, the strongest or the quietest one.
- **Design result and Calculation steps:** You see the chosen design and the whole calculation that led to it. Every step has its formula, its inputs, its result and its source.
- **Materials:** The page gives the material of every part, why it was chosen and what could replace it.
- **Accessories and Accessory gearbox:** You choose the auxiliary machines, such as pumps and the generator. The app sizes the second gearbox that drives them.
- **Full check:** The page compares the design with <!-- sayi:conditions -->100<!-- /sayi --> conditions asked for in aviation. You read which are met, which are not, and why.
- **Status of the parts:** One table shows for each part which step is finished and what to verify again after a change.
- **Why did it change?:** The page puts two calculations side by side and explains the difference step by step.
- **3D view and motion, Sensitivity, History, Validation, FEA results:** You turn the design around, measure the effect of the inputs and compare the result with real gearboxes.

![3D view and motion: the gearbox you can turn around](../screenshots/en/2_view_3d.png)

## Calculations

There are <!-- sayi:calculators -->17<!-- /sayi --> calculation pages, which you can also use without a design:

- Gears: gear pair (ISO 6336), planetary stage, oil film and scuffing, noise.
- Propeller: calculation of the blade, thrust, efficiency and the load at the hub.
- Bearings and shafts: bearing life (ISO 281), plain bearing (ISO 7902), shaft, shaft–hub connections, bolted joint.
- Heat and oil: efficiency and heat, lubrication system, temperature and expansion, faults and overloads (Special cases).
- Dimensions: ISO fits (ISO 286), geometric tolerances, tolerance stack-up.

## Advanced analysis

The tooth root, the planet carrier and the housing are calculated by finite element analysis (FEA). This method divides a part into small elements and finds the stress in each of them. There are two more pages: how the housing deforms when it gets hot, and the torsional vibration of the drive train.

## CAD and assembly

- The walls of the housing are sized for the least mass.
- The parts and the assembly are built in CATIA V5. Without CATIA, the scripts that build them are written.
- Drawings, a parts list and the order of assembly are prepared.
- The models are written as STEP, IGES, STL and DXF files.
- A ready folder is written that solves the flow round the propeller blade in Ansys Fluent.

## Production and maintenance

There is a manufacturing route, heat treatment, manufacturability, an inspection plan, costs, a bar cutting plan, a production sheet and a maintenance plan.

## Reports

The report is saved as HTML and PDF, and all the results as one Excel file. The app also writes a MATLAB script that calculates the design again. The page **Create production package** gathers all these files in one folder.

## Glossary and manual

The glossary explains <!-- sayi:glossary -->1,330<!-- /sayi --> terms, abbreviations and symbols. The user manual has <!-- sayi:chapters -->91<!-- /sayi --> chapters and describes every page. Its PDF files are on the download page.
