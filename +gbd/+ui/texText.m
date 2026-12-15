function s = texText(tex, lang)
%TEXTEXT A LaTeX formula as plain text, in the number format of an interface language.
%   s = gbd.ui.texText(tex, lang)    lang 'tr' or 'en'
%
%   For the formula tooltips of the app: \frac{a}{b} as (a)/(b), \sqrt{x} as √(x), Greek
%   letters and spacing as characters, subscripts without braces (ω_out), ^2 as ², a
%   parenthesis around one name or number dropped next to a slash unless it holds the
%   argument of a function (p(h_TO)/p_0 keeps it). Never raw LaTeX:
%   other commands lose their backslash, braces go. Decimals take the separator of lang
%   (gbd.ui.texLocal): in Turkish 288.15 reads 288,15; whole numbers and the commas
%   between arguments stay. \left and \right go; an operator keeps its index run on
%   (\sum_j: Σj, \prod_j: ∏j, \min_k: mink, \arg\min_k: argmink).
%   Error gbd:ui:lang when lang is not 'tr' or 'en'.

s = regexprep(char(tex), '\\mathrm\{([^{}]*)\}', '$1');
s = regexprep(s, '([_^])\{([^{}]*)\}', '$1$2');
before = '';
while ~strcmp(before, s)
    before = s;
    s = regexprep(s, '\\sqrt\{([^{}]*)\}', '√($1)');
    s = regexprep(s, '\\frac\{([^{}]*)\}\{([^{}]*)\}', '($1)/($2)');
end
s = regexprep(s, '\\(left|right)(?![a-zA-Z])', '');
% an operator with its index run on, as a plain text writes it: Σj, ∏j, mink, argmink
s = regexprep(s, '\\arg\s*\\min', 'argmin');
s = regexprep(s, '\\sum_', 'Σ');
s = regexprep(s, '\\prod_', '∏');
s = regexprep(s, '(?<![\w\\])(\\?)(argmin|min|max)_(\w+)', '$2$3');
pairs = {'\omega', 'ω'; '\Omega', 'Ω'; '\pi', 'π'; '\delta', 'δ'; '\Delta ', 'Δ'; '\Delta', 'Δ'; '\max', 'max'; ...
    '\quad', ' '; '\;', ' '; '\,', ' '; '\ ', ' '; '^2', '²'};
for k = 1:size(pairs, 1)
    s = strrep(s, pairs{k, 1}, pairs{k, 2});
end
s = regexprep(s, '\\([a-zA-Z]+)', '$1');
s = regexprep(s, '(?<![\w)])\(([\w.]+)\)/', '$1/');   % not a function's argument, p(h)/p_0
s = regexprep(s, '/\(([\w.]+)\)', '/$1');
s = gbd.ui.texLocal(s, lang);            % the decimals of the language, as {,} in Turkish
s = regexprep(s, '[{}]', '');
s = strtrim(regexprep(s, ' {2,}', ' '));
end
