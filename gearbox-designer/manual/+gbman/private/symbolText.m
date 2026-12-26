function html = symbolText(tex, lang)
%SYMBOLTEXT A $...$ inside a line as HTML text: symbols, sub- and superscripts, signs.
%   html = symbolText(tex, lang) sets letters, digits, Greek letters, _{...}, ^{...} and
%   the signs of SIGNS as text (gbd.ui.symbolHtml), the decimal mark that of lang. Error
%   gbman:format for a command it has no character for (\frac, \sqrt): such a formula
%   stands alone on its line and is drawn.

SIGNS = {'le', '≤'; 'leq', '≤'; 'ge', '≥'; 'geq', '≥'; 'ne', '≠'; 'neq', '≠'; 'approx', '≈'; ...
    'cdot', '·'; 'times', '×'; 'infty', '∞'; 'pm', '±'; 'rightarrow', '→'; 'circ', '°'; ...
    'ldots', '…'; 'sum', 'Σ'; 'lceil', '⌈'; 'rceil', '⌉'; 'lfloor', '⌊'; 'rfloor', '⌋'; ...
    'quad', ' '; 'max', 'max'; 'min', 'min'; 'sin', 'sin '; 'cos', 'cos '; 'tan', 'tan '; ...
    'left', ''; 'right', ''};
GREEK = ['varepsilon|varphi|vartheta|alpha|beta|gamma|delta|epsilon|zeta|eta|theta|kappa|lambda|mu|' ...
    'nu|xi|pi|rho|sigma|tau|phi|chi|psi|omega|Gamma|Delta|Theta|Lambda|Xi|Pi|Sigma|Phi|Psi|Omega'];
s = strtrim(tex);
if strcmp(lang, 'tr')
    s = regexprep(s, '(?<=\d)\.(?=\d)', ',');
end
for k = 1:size(SIGNS, 1)
    s = regexprep(s, ['\\' SIGNS{k, 1} '(?![a-zA-Z])'], SIGNS{k, 2});
end
s = regexprep(s, '\\[,;:! ]', ' ');
s = regexprep(s, ['(\\(?:' GREEK '))\s+(?=[A-Za-z])(?![^{}]*\})'], '$1{}');     % \Delta m is Δm
s = strrep(s, '\%', '%');
s = regexprep(s, '-', char(8722));                      % a minus sign, not a hyphen
bad = regexp(s, ['\\(?!(' GREEK ')(?![a-zA-Z]))[a-zA-Z{}]*'], 'match', 'once');
if ~isempty(bad)
    error('gbman:format', 'the formula $%s$ holds %s: put it alone on its line, where it is drawn', tex, bad);
end
html = ['<span class="sym">' gbd.ui.symbolHtml([s '{}']) '</span>'];
end
