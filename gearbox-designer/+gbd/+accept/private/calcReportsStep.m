function r = calcReportsStep(C)
%CALCREPORTSSTEP The report of every calculation as PDF, HTML and CSV, the CSV read back.
%   An entry per calculation. Without Edge the PDF is not evaluated.

say = @gbd.calc.shared.say;
folder = fullfile(C.folder, 'Hesaplar');
mkdir(folder);
items = gbd.accept.item();
files = {};
X = calcRuns(C);
for k = 1:numel(X)
    x = X(k);
    label = {[x.entry.title_tr ': ' x.label_tr], [x.entry.title_en ': ' x.label_en]};
    base = fullfile(folder, sprintf('%03d-%s', k, strrep(extractAfter(x.entry.id, '.'), '.', '-')));
    S = x.entry.calc();
    try
        page = gbd.report.calcHtml(x.entry, S, x.in, x.out, C.lang);
        gbd.io.writeAtomic([base '.html'], page);
        gbd.report.writeCalcCsv([base '.csv'], x.entry, S, x.in, x.out, C.lang);
        files = [files, {[base '.html'], [base '.csv']}]; %#ok<AGROW>
        same = sameCells(gbd.report.calcSheet(x.entry, S, x.in, x.out, C.lang), csvCells([base '.csv']), C.lang);
        if ~same
            items(end + 1) = readItem([base '.csv'], false); %#ok<AGROW>
            [items(end).label_tr, items(end).label_en] = deal(label{:});
            continue
        end
        [ok, why] = gbd.report.printPdf([base '.html'], [base '.pdf']);
    catch err
        items(end + 1) = gbd.accept.item(label, 'error', errorText(err)); %#ok<AGROW>
        continue
    end
    if ok
        files{end + 1} = [base '.pdf']; %#ok<AGROW>
        items(end + 1) = gbd.accept.item(label, 'ok'); %#ok<AGROW>
    else
        items(end + 1) = pdfItem(label, why); %#ok<AGROW>
    end
end
if isempty(items)
    r = gbd.accept.outcome('not_evaluated', say('accept_no_calcs'));
else
    r = gbd.accept.outcome(items, [], [], files);
end
end
