function q = quantityText(q, lang)
%QUANTITYTEXT The quantity of a check as a reader sees it, in its source form.
%   q = gbd.report.quantityText(q, lang) leaves the symbol of a check as it is (the page
%   typesets it) and reads a remark in parentheses after it as a source
%   (gbd.report.sourceText), a file of the folder sizing in words (sizing_file_*, as
%   gbd.report.citationWords): 'n_gap (tooth_sets)' is 'n_gap (uygulamanın diş sayısı
%   betiği)'. The check keeps its own text, which the example's fixture records.
q = char(q);
tok = regexp(q, '^(.*?) \(([^()]*)\)$', 'tokens', 'once');
if ~isempty(tok)
    T = gbd.ui.str(lang);
    script = ['sizing_file_' tok{2}];
    if isvarname(script) && isfield(T, script)
        q = [tok{1} ' (' T.(script) ')'];
    else
        q = [tok{1} ' (' gbd.report.citationWords(gbd.report.sourceText(tok{2}, lang), lang) ')'];
    end
end
end
