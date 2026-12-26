function r = productionStep(C)
%PRODUCTIONSTEP The production plan of the design: route, checks, inspection, times and costs of
%   every part. The value is the plan (gbd.prod.plan).
%   An entry per part: the first finding of its checks, else its steps and its time. The Excel
%   workbook of the plan is written and compared with it, and the sheet of the heaviest part
%   the shop makes is printed as PDF.

say = @gbd.calc.shared.say;
P = C.got.cad_plan;
[Q, failed] = gbd.prod.plan(P, struct('proposals', gbd.prod.drawings(P, C.got.design)), C.got.design);
items = gbd.accept.item();
for f = reshape(failed, 1, [])
    p = P.parts(strcmp({P.parts.id}, f.part));
    items(end + 1) = gbd.accept.item({p.name_tr, p.name_en}, 'error', errorText(f.error)); %#ok<AGROW>
end
for it = Q.items(~ismember(arrayfun(@(i) {i.part.id}, Q.items), {failed.part}))
    items(end + 1) = partItem(it); %#ok<AGROW>
end
file = gbd.report.prodWorkbook(fullfile(C.folder, 'uretim-plani.xlsx'), Q, C.lang);
D = gbd.prod.compareWorkbook(Q, gbd.prod.readWorkbook(file));
items(end + 1) = readItem('uretim-plani.xlsx', isempty(D));
files = {file};

mass = arrayfun(@(i) i.part.mass_kg * strcmp(i.part.make_buy, 'make'), Q.items);
[~, k] = max(mass);
name = [gbd.cad.asciiName(Q.items(k).part.id) '-foy'];
page = fullfile(C.folder, [name '.html']);
gbd.io.writeAtomic(page, gbd.report.prodSheetHtml(Q, k, C.lang));
files{end + 1} = page;
pdf = fullfile(C.folder, [name '.pdf']);
[ok, why] = gbd.report.printPdf(page, pdf);
label = say('accept_prod_sheet', {Q.items(k).part.name_tr, Q.items(k).part.name_en});
if ok
    files{end + 1} = pdf;
    items(end + 1) = gbd.accept.item(label, 'ok');
else
    items(end + 1) = pdfItem(label, why);
end
r = gbd.accept.outcome(items, [], Q, files);
end

function x = partItem(it)
% The entry of one part.
say = @gbd.calc.shared.say;
label = {it.part.name_tr, it.part.name_en};
checks = num2cell(reshape(it.route.checks, 1, []));
if ~isempty(it.heat)
    checks = [checks, num2cell(reshape(it.heat.checks, 1, []))];
end
checks = [checks, num2cell(reshape(it.dfm, 1, []))];
checks = checks(cellfun(@(c) strcmp(c.state, 'finding'), checks));
if ~isempty(checks)
    c = checks{1};
    why = {c.reason_tr, c.reason_en};
    if isfield(c, 'evidence_tr')
        why = {c.evidence_tr, c.evidence_en};
    end
    x = gbd.accept.item(label, 'finding', say('accept_prod_finding', numel(checks), {c.label_tr, c.label_en}, why));
elseif isnan(it.cost.time_min)
    x = gbd.accept.item(label, 'not_evaluated', say('accept_prod_no_time'));
else
    x = gbd.accept.item(label, 'ok', say('accept_prod_part', numel(it.route.ops), round(it.cost.time_min)));
end
end
