function r = readBack(files, M, lang)
%READBACK What gbd.maint.write has written, read again and compared with the plan.
%   r = gbd.maint.readBack(files, M, lang), files the output of gbd.maint.write, has the fields
%     ok       true when every file written holds what it should
%     pages    the pages of the PDF (gbd.report.checkPdf), NaN without one
%     diff     the cells of the workbook that differ from the plan (gbd.report.readData)
%     missing  the titles of the chapters that are not in the web page, when there is no PDF
%     why_tr, why_en   what is wrong, '' when all is well

r = struct('ok', true, 'pages', NaN, 'diff', [], 'missing', {{}}, 'why_tr', '', 'why_en', '');
if ~isempty(files.pdf)
    p = gbd.report.checkPdf(files.pdf);
    r.pages = p.pages;
    if ~p.ok
        r = because(r, {p.why_tr, p.why_en});
    end
end
if ~isempty(files.html)
    page = fileread(files.html, 'Encoding', 'UTF-8');
    B = gbd.maint.document(M);
    titles = cellfun(@gbd.ui.esc, {B.sections.(['title_' lang])}, 'UniformOutput', false);
    r.missing = titles(~cellfun(@(t) contains(page, t), titles));
    if ~isempty(r.missing)
        r = because(r, gbd.calc.shared.say('maintdoc_read_chapters', strjoin(r.missing, ', ')));
    end
end
if ~isempty(files.xlsx)
    [~, r.diff] = gbd.report.readData(files.xlsx, lang, gbd.maint.datasets(M));
    if ~isempty(r.diff)
        r = because(r, gbd.calc.shared.say('maintdoc_read_cells', numel(r.diff)));
    end
end
end

function r = because(r, text)
r.ok = false;
r.why_tr = strtrim([r.why_tr ' ' text{1}]);
r.why_en = strtrim([r.why_en ' ' text{2}]);
end
