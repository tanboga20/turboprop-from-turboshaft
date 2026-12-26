function m = manufacturingType(part)
%MANUFACTURINGTYPE How the blank of a part is made: forged, from bar, cast or bought.
%   m = gbd.cad.manufacturingType(part) takes the first rule of
%   data/cad/manufacturing_rules.csv that holds for part (gbd.cad.newPart). Fields of m:
%     type         'forged', 'bar', 'casting' or 'bought': the stable id of the decision
%     ruleId       id of the rule, as 'gear_bar'
%     assumed      true when the rule is an assumption of the app, not of a document
%     value, limit the quantity the rule looks at and its limit [mm], NaN for none
%     evidence_tr, evidence_en   the value, the limit and the rule with its source
%   T = gbd.cad.manufacturingType() returns the table of the rules.
%
%   Columns of the table: id, kind (of the part), quantity ('da' the tip diameter of a
%   gear, else the name of a parameter of the part, 'd_o' or 'flange_d'; empty for a rule
%   on the kind alone), op ('<=', '>' or 'has': the part has the quantity), limit [mm],
%   type, source_tr, source_en, source_url and read_date (both empty for an assumption
%   that rests on no document). A value within 1e-9 of the limit counts as the limit.
%   Error gbd:cad:manufacturing for a part no rule holds for.

R = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), ...
    'data', 'cad', 'manufacturing_rules.csv'), {'limit'});
if nargin == 0
    m = R;
    return
end
say = @gbd.calc.shared.say;
for k = reshape(find(R.kind == string(part.kind)), 1, [])
    [x, limit] = deal(NaN, R.limit(k));
    if ~(strlength(R.quantity(k)) > 0)     % empty or missing
        why = say('cadbom_why_kind', word(['cadbom_kind_' char(R.kind(k))]));
    else
        x = quantityOf(part, char(R.quantity(k)));
        name = word(['cadbom_quantity_' char(R.quantity(k))]);
        [a, b] = apart(x, limit);
        switch R.op(k)
            case "has"
                holds = x > 0;
                why = say('cadbom_why_has', name, x);
            case "<="
                holds = x <= limit * (1 + 1e-9);
                why = say('cadbom_why_max', name, a, b);
            otherwise
                holds = x > limit * (1 + 1e-9);
                why = say('cadbom_why_above', name, a, b);
        end
        if ~holds                          % NaN, a quantity the part does not have, included
            continue
        end
    end
    source = {char(R.source_tr(k)), char(R.source_en(k))};
    text = say('cadbom_evidence', why, source);
    m = struct('type', char(R.type(k)), 'ruleId', char(R.id(k)), ...
        'assumed', startsWith(source{1}, 'uygulamanın varsayımı'), 'value', x, 'limit', limit, ...
        'evidence_tr', text{1}, 'evidence_en', text{2});
    return
end
error('gbd:cad:manufacturing', 'No manufacturing rule holds for the part %s (%s).', part.id, part.kind);
end

function x = quantityOf(part, name)
% A quantity of the part [mm], NaN when it has none of that name.
x = NaN;
if strcmp(name, 'da')
    if ~isempty(part.gear)
        x = part.gear.da;
    end
elseif ~isempty(part.params)
    row = part.params(strcmp({part.params.name}, name));
    if isscalar(row)
        x = row.value;
    end
end
if isempty(x)                              % NaN after a round through JSON
    x = NaN;
end
end

function t = word(key)
t = {gbd.ui.str(key, 'tr'), gbd.ui.str(key, 'en')};
end

function [a, b] = apart(x, limit)
% The value and its limit as texts {tr, en}, with as many digits as it takes to tell a value
% beside the limit from it.
digits = 5;
text = @(v, lang) gbd.ui.fmt(v, lang, 'Significant', digits);
while digits < 12 && abs(x - limit) > 1e-9 * limit && strcmp(text(x, 'en'), text(limit, 'en'))
    digits = digits + 1;
    text = @(v, lang) gbd.ui.fmt(v, lang, 'Significant', digits);
end
a = {text(x, 'tr'), text(x, 'en')};
b = {text(limit, 'tr'), text(limit, 'en')};
end
