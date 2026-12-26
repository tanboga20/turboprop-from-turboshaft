function s = symbolOf(tex, lang, mode)
%SYMBOLOF A symbol for a reader, its decimals with the mark of the language.
%   s = symbolOf(tex, lang, mode): tex as gbd.ui.sym reads it (R_{p0.2}: Rp0,2 in
%   Turkish); mode 'plain', 'html' (sub, sup) or 'mathml' (msub, msup). A difference (\Delta T)
%   is written as one word, ΔT: in a formula a space stands for a multiplication.

if strcmp(mode, 'plain')
    s = joined(decimals(gbd.ui.sym(tex, 'plain'), lang));
    return
end
s = joined(decimals(gbd.ui.symbolHtml(tex), lang));
if strcmp(mode, 'html')
    return
end
runs = regexp(s, '([^<]+)((?:<sub>.*?</sub>)?)((?:<sup>.*?</sup>)?)', 'tokens');
s = '';
for r = runs
    [base, sub, sup] = deal(r{1}{1}, regexprep(r{1}{2}, '</?sub>', ''), regexprep(r{1}{3}, '</?sup>', ''));
    base = ['<mi>' base '</mi>'];
    if ~isempty(sub) && ~isempty(sup)
        base = ['<msubsup>' base '<mtext>' sub '</mtext><mtext>' sup '</mtext></msubsup>'];
    elseif ~isempty(sub)
        base = ['<msub>' base '<mtext>' sub '</mtext></msub>'];
    elseif ~isempty(sup)
        base = ['<msup>' base '<mtext>' sup '</mtext></msup>'];
    end
    s = [s base]; %#ok<AGROW>
end
end

function s = joined(s)
s = regexprep(s, 'Δ (?=\S)', 'Δ');
end

function s = decimals(s, lang)
if strcmp(lang, 'tr')
    s = regexprep(s, '(?<=\d)\.(?=\d)', ',');
end
end
