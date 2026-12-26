function r = dataStep(C)
%DATASTEP The numbers behind every calculation and drawing as Excel and CSV, read back.

say = @gbd.calc.shared.say;
folder = fullfile(C.folder, 'Veriler');
mkdir(folder);
items = gbd.accept.item();
files = {};
X = calcRuns(C);
for k = 1:numel(X)
    x = X(k);
    label = {[x.entry.title_tr ': ' x.label_tr], [x.entry.title_en ': ' x.label_en]};
    try
        own = fullfile(folder, sprintf('%03d', k));
        mkdir(own);
        D = gbd.report.calcDatasets(x.entry, x.entry.calc(), x.in, x.out);
        w = gbd.report.writeData(own, D, C.lang);
        files{end + 1} = w.file; %#ok<AGROW>
        full = [D.full];
        [~, diff] = gbd.report.readData(w.file, C.lang, D(~full));
        same = isempty(diff);
    catch err
        items(end + 1) = gbd.accept.item(label, 'error', errorText(err)); %#ok<AGROW>
        continue
    end
    why = [];
    if ~same
        d = diff(1);
        if isempty(d.row) && isnumeric(d.written)
            why = say('accept_data_rows', numel(diff), shown(d.title), d.written, d.read);
        else
            why = say('accept_data_differs', numel(diff), shown(d.title), shown(d.column), shown(d.row), ...
                shown(d.written), shown(d.read));
        end
    end
    it = readItem('', same, why);
    [it.label_tr, it.label_en] = deal(label{:});
    items(end + 1) = it; %#ok<AGROW>
end
if isempty(items)
    r = gbd.accept.outcome('not_evaluated', say('accept_no_calcs'));
else
    r = gbd.accept.outcome(items, [], [], files);
end
end

function t = shown(x)
% A cell that was written or read, as text for a message.
s = string(x);
s(ismissing(s) | strlength(s) == 0) = "–";
t = char(strjoin(s, ' '));
end
