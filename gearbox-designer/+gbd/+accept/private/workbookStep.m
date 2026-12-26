function r = workbookStep(C)
%WORKBOOKSTEP The Excel workbook of the design, its production plan and every calculation, read back.
%   The sheets of the calculations are compared cell by cell with what was written; the
%   sheets of the design must hold something.

say = @gbd.calc.shared.say;
X = calcRuns(C);
calcs = struct('entry', {}, 'spec', {}, 'in', {}, 'out', {});
for x = X
    calcs(end + 1) = struct('entry', x.entry, 'spec', x.entry.calc(), 'in', x.in, 'out', x.out); %#ok<AGROW>
end
plan = [];
if isfield(C.got, 'production_plan')
    plan = C.got.production_plan;
end
file = gbd.report.writeWorkbook(fullfile(C.folder, 'tasarim.xlsx'), C.got.design, calcs, C.lang, [], plan);
names = cellstr(sheetnames(file));
first = numel(names) - numel(calcs);                % the sheets of the design stand first
items = gbd.accept.item();
for k = 1:numel(names)
    sheet = readcell(file, 'Sheet', names{k});
    if k <= first
        it = readItem(names{k}, any(cellfun(@(c) ischar(c) || isnumeric(c), sheet), 'all'));
    else
        c = calcs(k - first);
        [same, at] = sameCells(gbd.report.calcSheet(c.entry, c.spec, c.in, c.out, C.lang), sheet, 'en');
        why = [];
        if ~same
            why = say('accept_cell_differs', at(1), at(2));
        end
        it = readItem(names{k}, same, why);
    end
    items(end + 1) = it; %#ok<AGROW>
end
r = gbd.accept.outcome(items, [], [], {file});
end
