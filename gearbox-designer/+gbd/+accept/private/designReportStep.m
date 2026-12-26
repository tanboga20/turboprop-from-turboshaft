function r = designReportStep(C)
%DESIGNREPORTSTEP The report of the design as HTML in both languages and as PDF.
%   Every picture the page names must be there, and every step of the calculation must have
%   its section.

say = @gbd.calc.shared.say;
res = C.got.design;
items = gbd.accept.item();
files = {};
for lang = {'tr', 'en'}
    folder = fullfile(C.folder, ['Rapor-' lang{1}]);
    file = gbd.report.writeHtml(res, folder, lang{1});
    files{end + 1} = file; %#ok<AGROW>
    page = fileread(file, 'Encoding', 'UTF-8');
    pictures = unique(regexp(page, '(?<=src=")img/[^"]+(?=")', 'match'));
    there = cellfun(@(p) isfile(fullfile(folder, strrep(p, '/', filesep))), pictures);
    sections = cellfun(@(id) contains(page, ['id="' id '"']), {res.trace.id});
    items(end + 1) = readItem(['Rapor-' lang{1}], all(there) && all(sections), ...
        say('accept_report_incomplete', nnz(~there), nnz(~sections))); %#ok<AGROW>
end
pdf = fullfile(C.folder, 'Rapor.pdf');
[ok, why] = gbd.report.printPdf(fullfile(C.folder, ['Rapor-' C.lang], 'index.html'), pdf);
if ok
    files{end + 1} = pdf;
    items(end + 1) = gbd.accept.item({'PDF', 'PDF'}, 'ok');
else
    items(end + 1) = pdfItem({'PDF', 'PDF'}, why);
end
r = gbd.accept.outcome(items, [], [], files);
end
