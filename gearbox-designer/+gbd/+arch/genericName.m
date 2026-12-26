function [s, short] = genericName(code, lang)
%GENERICNAME An architecture named by its code and short name, whatever its inputs.
%   s = gbd.arch.genericName(code, lang)
%   [s, short] = gbd.arch.genericName(code, lang)
%
%   s is '<code> · <short>', short being the dictionary row arch_<code>_short
%   (data/strings) in lang 'tr' or 'en': 'M1 · kaçık birinci kademe + planet'. The
%   row names no variant an input makes of the architecture (not the tooth type that
%   stage1_tooth gives the first stage of M1), so s holds whatever the inputs are. The
%   architecture choice of the app reads it, and the views name by it a candidate that
%   gave no design (gbd.report.writeHtml; the comparison of the window by short alone,
%   next to the code: gbd.ui.architectureRows); a candidate with a design takes the name
%   its description gives (describe of gbd.arch.catalog). s and short are '—' for a code
%   without that row (the stand-ins of the tests).
%   Error gbd:ui:lang for a language other than 'tr' and 'en'.

T = gbd.ui.str(lang);
code = char(code);
row = ['arch_' code '_short'];
if isfield(T, row)
    short = T.(row);
    s = [code ' · ' short];
else
    [s, short] = deal('—');
end
end
