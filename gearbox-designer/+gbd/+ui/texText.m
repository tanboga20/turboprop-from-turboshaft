function s = texText(tex, lang)
%TEXTEXT A LaTeX formula as plain text, in the number format of an interface language.
%   s = gbd.ui.texText(tex, lang)    lang 'tr' or 'en'
%
%   For the formula texts of the app: the trace sheet and the computed sources of the
%   Excel workbook (gbd.report.writeWorkbook), the formula tooltips of the engine page
%   and the computed sources of the HTML report. Every command of the app's formulas
%   (the trace, the calculators' formula rows, the definitions, the dictionaries) is
%   mapped:
%     - \frac{a}{b} as (a)/(b), \sqrt{x} as √(x); a parenthesis around one name or
%       number dropped next to a slash unless it holds the argument of a function
%       (p(h_TO)/p_0 keeps it) or, after the slash, a product ((60 ω)/(2π)); a fraction
%       that a factor follows at once in parentheses, \frac{z_2}{z_1}\left(1 + u\right)
%       as (z_2/z_1)(1 + u), and a function of a fraction keeps it whole,
%       \sin\frac{\pi}{N} as sin(π/N);
%     - subscripts without braces (ω_out); a braced superscript of one number, letter
%       or command as it is (10^-6, k^*), a longer one in parentheses (^(10/3),
%       ^(1/p_b)); ^2 as ², ^\circ as °, ^\prime as ′;
%     - every Greek letter as its character, in a subscript too (K_{H\beta}: K_Hβ), a
%       variant as its letter (\varepsilon: ε, \vartheta: θ, \varphi: φ), as
%       gbd.ui.symbolHtml writes them; Δ runs on to what follows (ΔT);
%     - the signs ≤ ≥ ≠ ≈ · × ± ∓ ∈ ∨ ∧ ⇔ ⇒ → ∞ ∂ ′ ° … Ø (\emptyset) and ⌈x⌉ ⌊x⌋ (\le, \ge, \cdot, \in,
%       \pm, \Leftrightarrow, \vee, \lceil, ...); the set braces \{ \} as { }; \_ as _;
%     - a name in a font or as text as its letters (\mathrm{rad/s}, \mathbf{Z}: Z,
%       \text{...}, \operatorname{...});
%     - a function by its name (sin, cos, tan, ln, gcd, min, max, ...), set apart from a
%       name next to it (a_w sin α_wt, tan φ), the base of a logarithm run on
%       (\log_{10} x: log10 x); an operator with its index run on
%       (\sum_j: Σj, \prod_j: ∏j, \min_k: mink, \arg\min_k: argmink); \left and \right
%       go; each TeX space (\, \; \quad ...) is one space.
%   Never raw LaTeX: a command not listed keeps its name without the backslash, braces
%   go and no backslash stays. Decimals take the separator of lang (gbd.ui.texLocal): in
%   Turkish 288.15 reads 288,15, and the 0{,}5 of a Turkish formula row 0,5 (0.5 in
%   English); whole numbers and the commas between arguments stay.
%   Error gbd:ui:lang when lang is not 'tr' or 'en'.

OPEN = char(57344);                      % the set braces \{ \} while the braces go
CLOSE = char(57345);
FONTS = ['mathrm|mathbf|mathit|mathsf|mathtt|mathcal|mathbb|boldsymbol|text|textrm|textit|' ...
    'textbf|textsf|operatorname'];
FUNCTIONS = ['arcsin|arccos|arctan|sinh|cosh|tanh|sin|cos|tan|cot|sec|csc|exp|ln|lg|log|' ...
    'det|gcd|min|max|sup|inf|lim'];
% what starts a factor: a parenthesis, a bracket, a name, a number or a command that is
% no sign, space or closing delimiter (\right, \bigr, a \big before a closing one)
FACTOR = ['(?=[\(\[A-Za-z0-9]|\\(?!(?:right|quad|qquad|le|leq|ge|geq|ne|neq|in|notin|cdot|' ...
    'times|pm|mp|approx|vee|wedge|Leftrightarrow|Rightarrow|Leftarrow|leftrightarrow|' ...
    'rightarrow|to|leftarrow|ldots|cdots|dots|rceil|rfloor|' ...
    '[Bb]igg?(?:r|(?= *(?:[\)\]' CLOSE ']|\\r(?:ceil|floor)))))(?![a-zA-Z]))[a-zA-Z])'];

s = char(tex);
s = regexprep(s, '(?<=\d)\{,\}(?=\d)', '.');    % a decimal comma written for TeX: localized below
s = strrep(s, '{,}', ',');
s = strrep(s, '\\', ' ');                        % a line break
s = strrep(s, '\{', OPEN);
s = strrep(s, '\}', CLOSE);
s = strrep(s, '\_', '_');
s = strrep(s, '\|', '‖');
before = '';
while ~strcmp(before, s)                         % the innermost braces first
    before = s;
    s = regexprep(s, ['\\(' FONTS ')\*?\s*\{([^{}]*)\}'], '$2');
    s = regexprep(s, '_\{([^{}]*)\}', '_$1');
    s = superscripts(s);
    s = regexprep(s, ['\\(' FUNCTIONS ')\s*\\frac\{([^{}]*)\}\{([^{}]*)\}'], '\\$1(\\frac{$2}{$3})');
    s = regexprep(s, '\\sqrt\{([^{}]*)\}', '√($1)');
    % a fraction a factor follows at once is one factor: (z_2/z_1)(1 + z_r/z_s)
    s = regexprep(s, ['\\frac\{([^{}]*)\}\{([^{}]*)\}' FACTOR], '(($1)/($2))');
    s = regexprep(s, '\\frac\{([^{}]*)\}\{([^{}]*)\}', '($1)/($2)');
end
s = regexprep(s, '\\(left|right)(?![a-zA-Z])\.?', '');
s = regexprep(s, '\\[Bb]igg?[lr]?(?![a-zA-Z])', '');
% an operator with its index run on, as a plain text writes it: Σj, ∏j, mink, argmink
s = regexprep(s, '\\arg\s*\\(min|max)(?![a-zA-Z])', 'arg$1');
s = regexprep(s, '\\sum_', 'Σ');
s = regexprep(s, '\\prod_', '∏');
s = regexprep(s, '(?<![\w\\])(\\?)(argmin|argmax|min|max)_(\w+)', '$2$3');
% a function by its name, set apart from a name before and after it, but not from the
% underscore of a subscript it begins: T_max
s = regexprep(s, ['(?<=[\w\)\]])(?<!_)\\(' FUNCTIONS ')(?![a-zA-Z])'], ' \\$1');
s = regexprep(s, ['\\(' FUNCTIONS ')(?![a-zA-Z]) *(?=[A-Za-z0-9\\])'], '$1 ');
s = regexprep(s, ['\\(' FUNCTIONS ')(?![a-zA-Z])'], '$1');
s = regexprep(s, '(?<![\w\\])log_(?=\w)', 'log');  % its base run on: log10
% the Greek letters, Δ run on to what follows
s = regexprep(s, '\\Delta(?![a-zA-Z]) ?', 'Δ');
s = regexprep(s, '\\emptyset(?![a-zA-Z]) ?', 'Ø');
greek = {'alpha', 'α'; 'beta', 'β'; 'gamma', 'γ'; 'delta', 'δ'; 'epsilon', 'ε'; 'varepsilon', 'ε'; ...
    'zeta', 'ζ'; 'eta', 'η'; 'theta', 'θ'; 'vartheta', 'θ'; 'iota', 'ι'; 'kappa', 'κ'; ...
    'lambda', 'λ'; 'mu', 'μ'; 'nu', 'ν'; 'xi', 'ξ'; 'pi', 'π'; 'varpi', 'π'; 'rho', 'ρ'; ...
    'varrho', 'ρ'; 'sigma', 'σ'; 'varsigma', 'σ'; 'tau', 'τ'; 'upsilon', 'υ'; 'phi', 'φ'; ...
    'varphi', 'φ'; 'chi', 'χ'; 'psi', 'ψ'; 'omega', 'ω'; 'Gamma', 'Γ'; 'Theta', 'Θ'; ...
    'Lambda', 'Λ'; 'Xi', 'Ξ'; 'Pi', 'Π'; 'Sigma', 'Σ'; 'Upsilon', 'Υ'; 'Phi', 'Φ'; ...
    'Psi', 'Ψ'; 'Omega', 'Ω'};
for k = 1:size(greek, 1)
    s = regexprep(s, ['\\' greek{k, 1} '(?![a-zA-Z])'], greek{k, 2});
end
% the signs; a degree or prime as a superscript without its caret, the delimiters of
% ⌈x⌉ and ⌊x⌋ without the spaces inside them
s = regexprep(s, '\^ *\\circ(?![a-zA-Z])', '°');
s = regexprep(s, '\^ *\\prime(?![a-zA-Z])', '′');
s = regexprep(s, '\\lceil(?![a-zA-Z]) *', '⌈');
s = regexprep(s, '\\lfloor(?![a-zA-Z]) *', '⌊');
s = regexprep(s, ' *\\rceil(?![a-zA-Z])', '⌉');
s = regexprep(s, ' *\\rfloor(?![a-zA-Z])', '⌋');
signs = {'le', '≤'; 'leq', '≤'; 'ge', '≥'; 'geq', '≥'; 'ne', '≠'; 'neq', '≠'; 'approx', '≈'; ...
    'cdot', '·'; 'times', '×'; 'pm', '±'; 'mp', '∓'; 'in', '∈'; 'notin', '∉'; 'vee', '∨'; ...
    'wedge', '∧'; 'Leftrightarrow', '⇔'; 'Rightarrow', '⇒'; 'Leftarrow', '⇐'; ...
    'leftrightarrow', '↔'; 'rightarrow', '→'; 'to', '→'; 'leftarrow', '←'; 'infty', '∞'; ...
    'partial', '∂'; 'prime', '′'; 'circ', '°'; 'ldots', '…'; 'cdots', '⋯'; 'dots', '…'; ...
    'sum', 'Σ'; 'prod', '∏'; 'quad', ' '; 'qquad', ' '};
for k = 1:size(signs, 1)
    s = regexprep(s, ['\\' signs{k, 1} '(?![a-zA-Z])'], signs{k, 2});
end
for space = {'\,', '\;', '\:', '\>', '\ '}
    s = strrep(s, space{1}, ' ');
end
s = strrep(s, '\!', '');
s = regexprep(s, '\\([a-zA-Z]+)', '$1');         % a command not listed: its name
s = strrep(s, '\', '');                          % and never a backslash
s = regexprep(s, '\^2(?!\d|[.,]\d)', '²');
s = regexprep(s, '(?<![\w)])\(([\w.]+)\)/', '$1/');   % not a function's argument, p(h)/p_0
s = regexprep(s, '/\((\d+(?:\.\d+)?|(?!\d)\w[\w.]*)\)', '/$1');   % a product stays whole: /(2π)
s = gbd.ui.texLocal(s, lang);            % the decimals of the language, as {,} in Turkish
s = regexprep(s, '[{}]', '');
s = strrep(strrep(s, OPEN, '{'), CLOSE, '}');
s = strtrim(regexprep(s, ' {2,}', ' '));
end

function s = superscripts(s)
% Each innermost braced superscript as plain text writes it: one number, letter or
% command as it is (10^{-6}: 10^-6, k^{*}: k^*, ^{\circ}), anything longer in
% parentheses (^{10/3}: ^(10/3), ^{\,p_b}: ^(p_b)); the TeX spaces at its ends go.
[tok, at, to] = regexp(s, '\^\{([^{}]*)\}', 'tokens', 'start', 'end');
for k = numel(tok):-1:1
    x = strtrim(regexprep(tok{k}{1}, '\\([,;:> ]|q?quad(?![a-zA-Z]))', ' '));
    if isempty(regexp(x, '^([-+]?\d+(\.\d+)?|[-+]?[A-Za-z]|\*|\\[A-Za-z]+)$', 'once'))
        x = ['(' x ')'];
    end
    s = [s(1:at(k) - 1) '^' x s(to(k) + 1:end)];
end
end
