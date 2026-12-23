# Preparing for production and maintenance

In this stage you answer the questions of the workshop that makes the parts drawn. Which material is the part made of? Which steps does it go through? How is it measured, and what does it cost? The last page also plans the maintenance of the finished gearbox.

The pages of this group build one production plan together. The plan follows from the last design by itself. You read it, correct it and write it as documents.

## Which pages?

| Order | Page | Which question does it answer? |
| --: | --- | --- |
| 1 | {{tool production.materials}} | Which material is the part made of? |
| 2 | {{tool production.heat}} | To what depth is the tooth surface hardened? |
| 3 | {{tool production.dfm}} | Can the part be made with these sizes? |
| 4 | {{tool production.route}} | Which operation is done in which order? |
| 5 | {{tool production.inspection}} | What do you measure, when and how? |
| 6 | {{tool production.cost}} | How long does it take, and what does it cost? |
| 7 | {{tool production.cutplan}} | How many bars do the shafts and pins need? |
| 8 | {{tool production.sheet}} | Which document goes to the workshop? |
| 9 | {{tool production.maintenance}} | When and how is the gearbox maintained? |

## In which order?

### 1. Choose the material

On the page {{tool production.materials}} every part has a material from the start. This choice is an assumption of the app, not a result of your design. If you choose another material, the heat treatment, the route and the inspection are renewed as well.

> Caution: The strength calculation does not change with this choice. The design is calculated with its own gear steel. If you choose a weaker material, check the part again with it on its calculation page.

### 2. See the heat treatment

The surface of a tooth must be hard, its core tough. The hard surface resists wear, the tough core resists breaking. The page {{tool production.heat}} calculates how deep the hard layer must be. Grinding removes a part of this layer, and the page allows for that as well.

### 3. Check that it can be made

The page {{tool production.dfm}} compares every size with a rule of production. If you select the row {{ui prodpage_all}}, you see all warnings together. A click on a warning opens the page where you can correct it.

You can change a size on the page {{tool cad.partedit}}. When you come back here, the check has been made with the new size.

### 4. Read the route

{{shot flow_production_route}}

The route is the order of the steps a part goes through from the raw material to its finished state. Under every step (1) you find its reason. The tab {{ui prodviews_tab_blank}} shows the piece the work starts from and the chips that are cut away from it.

If your workshop uses another order, you can move, remove or add a step. The app checks whether the new order can be carried out.

### 5. Decide what is measured

The page {{tool production.inspection}} gives the limit and the measuring method of every size. There you choose the accuracy class of the teeth. The smaller the number, the more precise the tooth, and the harder it is to make.

### 6. Calculate time and cost

The page {{tool production.cost}} estimates the times itself. You enter the prices of material, forging and bearings, because these are not published. While a price is missing, the page shows no total. An incomplete total could be taken for the real cost.

### 7. Write the documents

The page {{tool production.sheet}} writes one PDF per part. The button {{ui prodpage_excel}} (2) puts the whole plan into one Excel file. Write the documents last. If the design changes, the old documents no longer fit it.

### 8. Plan the maintenance

On the page {{tool production.maintenance}} you first choose the reliability. The reliability is the probability that the gearbox works without a failure until its maintenance. This choice and the life of the bearings decide after how many hours the gearbox is opened. The page writes the maintenance handbook as PDF and Excel.

## The decisions you make

| Decision | How should you think about it? |
| --- | --- |
| Material | Begin with the choice given. Change it only if your workshop cannot get it or a check asks for it. |
| Accuracy class | Keep the class of the drawing rules. A more precise class needs more grinding and measuring. |
| Gearboxes made together | One gearbox and ten gearboxes do not have the same price each. The machine is set up once, and this time is shared by the parts. |
| Source of the prices | The general model is only for comparison. For an offer use the workshop’s own price table. |
| Reliability of the maintenance | A high reliability has the gearbox opened more often. A low one raises the probability of a failure. |

## Before you go on

- On the page {{tool production.dfm}} no row should say {{ui production_state_finding}}.
- On the page {{tool production.route}} no step should carry a red warning.
- Read the tab {{ui prodpage_tab_sources}}. It says which number comes from a document and which one from an assumption. Talk to the workshop about the assumed numbers before production.
- Note the measurements whose limit is not known. You or the workshop must complete them.

## What goes to the next stage?

Your changes on these pages are saved in the project file. The production sheets, the production plan and the maintenance handbook also go into the production package. The package is explained in the chapter {{ref flow_reports}}.
