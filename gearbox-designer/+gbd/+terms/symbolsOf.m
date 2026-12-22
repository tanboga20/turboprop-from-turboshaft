function S = symbolsOf(id, spec, in, out, lang)
%SYMBOLSOF The symbols a page defines itself, for their explanations on it (gbd.terms.local).
%   S = gbd.terms.symbolsOf(id, spec, in, out, lang) are the symbols of the calculator id: those
%   of its inputs (spec, its page definition) with their values in, then those of the rows of
%   its result out ([] before any).
%   S = gbd.terms.symbolsOf(id, defs, [], [], lang) are those of the parameters of a design
%   (gbd.params.definitions), without values: they stand on the page of the engine.

persistent design
S = struct('symbol', {}, 'label', {}, 'unit', {}, 'help', {}, 'value', {});
if ~isfield(spec, 'inputs')
    if isfield(design, lang)
        S = design.(lang);
        return
    end
    for d = reshape(spec, 1, [])
        name = gbd.ui.symbolHtml(d.id);
        if ~isempty(name)
            name = regexprep(regexprep(name, '<sub>', '_{'), '</sub>', '}');
            S(end + 1) = struct('symbol', name, 'label', d.(['label_' lang]), 'unit', d.unit, 'help', '', 'value', ''); %#ok<AGROW>
        end
    end
    design.(lang) = S;
    return
end
for d = reshape(spec.inputs, 1, [])
    if ~isempty(d.symbol)
        value = '';
        if strcmp(d.type, 'number')
            value = number(in.(d.id), d.unit, lang);
        end
        S(end + 1) = struct('symbol', d.symbol, 'label', d.(['label_' lang]), 'unit', d.unit, ...
            'help', gbd.calc.helpText(id, d, lang), 'value', value); %#ok<AGROW>
    end
end
if ~isempty(out)
    for r = reshape(out.rows, 1, [])
        if ~isempty(r.symbol)
            S(end + 1) = struct('symbol', r.symbol, 'label', r.(['label_' lang]), 'unit', r.unit, 'help', '', ...
                'value', number(r.value, r.unit, lang)); %#ok<AGROW>
        end
    end
end
end

function s = number(x, unit, lang)
% A value with its unit, '' for none, an infinite one or several.
s = '';
if isnumeric(x) && isscalar(x) && isfinite(x)
    s = gbd.ui.fmt(x, lang, 'Significant', 4);
    if ~isempty(unit) && ~strcmp(unit, '–')
        s = [s ' ' unit];
    end
end
end
