function s = sym(tex, mode)
%SYM A symbol as a reader sees it: typeset in HTML, or in the plain form of ISO 6336.
%   s = gbd.ui.sym(tex, 'html')    for every place that shows HTML (the report, the
%                                  trace, the guide, the result cards): a real subscript
%                                  and superscript, S<sub>H</sub>, S<sub>H,min</sub>,
%                                  ε<sub>α</sub>, x<sup>2</sup> (gbd.ui.symbolHtml)
%   s = gbd.ui.sym(tex, 'plain')   for every place of plain text (table cells, labels,
%                                  lists, status lines, sheets, CSV and script output):
%                                  the subscript run on, a comma kept between its
%                                  groups: SH, SF, zs, mn, nf, d2, L10, εα, SH,min,
%                                  Mtip,max; the digits and signs of a superscript as
%                                  their small characters (x², 10⁻⁶), other superscripts
%                                  run on; \rightarrow as →, \pm as ±, \circ as °
%
%   tex is the source form the dictionaries and the code keep: TeX ('S_{H,min}',
%   '\sigma_H', 'x^2'), a trace symbol ('S_H,min', 'u_1,min', 'N,2') or a parameter id,
%   read as gbd.ui.symbolHtml reads them; a Greek letter may also be written by its name
%   without a backslash ('epsilon_alpha': εα). The sources keep that form, only what is
%   shown is converted, and neither form holds an underscore. '' gives ''.
%   Error gbd:ui:sym for a mode other than 'html' or 'plain'.

if ~any(strcmp(mode, {'html', 'plain'}))
    error('gbd:ui:sym', 'The mode of a symbol must be ''html'' or ''plain''.');
end
tex = char(tex);
if isempty(tex)
    s = '';
    return
end
greek = {'alpha', 'beta', 'gamma', 'delta', 'epsilon', 'zeta', 'eta', 'theta', 'kappa', ...
    'lambda', 'mu', 'nu', 'xi', 'pi', 'rho', 'sigma', 'tau', 'phi', 'chi', 'psi', 'omega', ...
    'Gamma', 'Delta', 'Theta', 'Lambda', 'Xi', 'Pi', 'Sigma', 'Phi', 'Psi', 'Omega'};
if ~isParameter(tex)                    % a name of a letter, as a whole part, written as TeX
    % a source that is TeX already ('x_2 \pm x_1', '\mu_G = \mu_K') keeps its own
    % subscripts; only a trace symbol made TeX here has its subscript braced whole
    wasTex = any(tex == '\') || any(tex == '{');
    tex = regexprep(tex, ['(?<![A-Za-z\\])(' strjoin(greek, '|') ')(?![A-Za-z])'], '\\$1');
    if ~wasTex && any(tex == '\')
        tex = braced(tex);
    end
end
s = gbd.ui.symbolHtml(tex);
if strcmp(mode, 'html')
    return
end
[parts, tags] = regexp(s, '<(sub|sup)>([^<]*)</\1>', 'split', 'tokens');
plain = parts{1};
for k = 1:numel(tags)
    small = tags{k}{2};
    if strcmp(tags{k}{1}, 'sup')                   % a subscript as it is: SH,min
        from = '0123456789+-−';
        to = char([8304 185 178 179 8308:8313 8314 8315 8315]);
        [is, at] = ismember(small, from);
        small(is) = to(at(is));
    end
    plain = [plain small parts{k + 1}]; %#ok<AGROW>
end
plain = regexprep(plain, '<[^>]*>', '');
for e = {'&lt;', '<'; '&gt;', '>'; '&quot;', '"'; '&#39;', ''''; '&amp;', '&'}'
    plain = strrep(plain, e{1}, e{2});
end
s = plain;
end

function tf = isParameter(name)
% Whether name is the id of a parameter (gbd.ui.symbolHtml gives its own symbol).
persistent ids
if isempty(ids)
    ids = {gbd.params.definitions().id};
end
tf = any(strcmp(ids, name));
end

function tex = braced(tex)
% A trace symbol made TeX by a Greek letter: its subscript, after the first underscore,
% braced whole, with a further underscore a comma, as gbd.ui.symbolHtml reads a trace
% symbol (\epsilon_\alpha, \sigma_H,sp: \sigma_{H,sp}).
k = find(tex == '_', 1);
if isempty(k)
    return
end
tex = [tex(1:k) '{' strrep(tex(k + 1:end), '_', ',') '}'];
end
