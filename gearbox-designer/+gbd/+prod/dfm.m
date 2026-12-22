function C = dfm(part, h, opts)
%DFM What of a part cannot be made as it is planned, with the evidence for every answer.
%   C = gbd.prod.dfm(part, h)
%   C = gbd.prod.dfm(part, h, opts)
%
%   part a gbd.cad.newPart, h its heat treatment (gbd.prod.heat; [] for none), opts those of
%   gbd.prod.measure and mfg, how the blank is made (without it gbd.cad.manufacturingType).
%   The rules are the rows of data/production/dfm.csv whose kinds and condition suit the
%   part. Columns: quantity (gbd.prod.measure), op (>= <= > <), limit, or limit_model for a
%   limit that follows from the part, unit, formula, explain (why it matters), action (what
%   to change; {fix} is the size that meets the limit). A rule whose question does not arise,
%   as a hob beside no shoulder, gives no row, and a bought part has none.
%
%   C is a list (gbd.prod.shape) with the fields of gbd.calc.check and
%     state      'pass', 'finding' or 'not_evaluated' where the value or its limit is not
%                known; such a rule is never passed
%     reason     why the finding matters, or why it could not be judged
%     evidence   the part, the sizes, the value, the limit and its source in one sentence,
%                for a finding with the reason
%     action     what to change, for a finding
%     basis      gbd.prod.basis of the limit. One the app assumes is called unverified in
%                the evidence
%     ruleId, formula, source

if nargin < 3 || isempty(opts)
    opts = struct();
end
C = reshape(gbd.prod.shape('dfm'), 1, []);
if strcmp(part.make_buy, 'buy')
    return
end
if ~isfield(opts, 'mfg') || isempty(opts.mfg)
    opts.mfg = gbd.cad.manufacturingType(part).type;
end
opts.heat = h;
F = gbd.prod.facts(part, h, opts.mfg);
say = @gbd.calc.shared.say;
for t = table2struct(gbd.prod.data('dfm')).'
    if ~any(strcmp(strtrim(strsplit(char(t.kinds), ',')), part.kind)) || ~gbd.prod.matches(t.when, F)
        continue
    end
    q = char(t.quantity);
    [v, why, M] = gbd.prod.measure(part, q, opts);
    if ~M.applies
        continue
    end
    limit = t.limit;
    if t.limit_model ~= ""
        limit = M.limit;
    end
    source = {char(t.source_tr), char(t.source_en)};
    if ~isempty(M.source{1})
        source = M.source;
    end
    label = say(['dfm_q_' q]);
    name = {part.name_tr, part.name_en};
    unit = char(t.unit);
    [x, y] = apart(v, limit);
    if ~strcmp(unit, '–')
        x = strcat(x, {[' ' unit]});
        y = strcat(y, {[' ' unit]});
    end
    if isnan(v)
        state = 'not_evaluated';
        evidence = say('dfm_open', name, label, why);
    elseif isnan(limit)
        state = 'not_evaluated';
        why = M.limit_why;
        evidence = say('dfm_open_limit', name, label, x, why);
    else
        state = 'finding';
        if holds(v, t.op, limit)
            state = 'pass';
        end
        what = label;
        if strcmp(unit, '–') && ~strcmp(q, 'tooth_count')
            what = say('dfm_ratio');
        end
        sizes = strcat(what, {' '}, x);
        for k = find(~cellfun(@isempty, M.from))
            sizes{k} = [M.from{k} ', ' sizes{k}];
        end
        evidence = say('dfm_evidence', name, sizes, sense(t.op), y, cited(source));
        why = {'', ''};
    end
    action = {'', ''};
    if strcmp(state, 'finding')
        why = {char(t.explain_tr), char(t.explain_en)};
        evidence = strcat(evidence, {' '}, why);
        up = startsWith(t.op, ">");
        if ~isempty(M.fix_up)
            up = M.fix_up;
        end
        action = advice({char(t.action_tr), char(t.action_en)}, M.fix(limit), up);
    end
    c = gbd.calc.check(char(t.id), label, state, v, limit, unit, why);
    c.ruleId = char(t.id);
    c.formula = char(t.formula);
    c.basis = gbd.prod.basis(source{1});
    [c.evidence_tr, c.evidence_en] = evidence{:};
    [c.action_tr, c.action_en] = action{:};
    [c.source_tr, c.source_en] = source{:};
    C(end + 1) = c; %#ok<AGROW>
end
end

function tf = holds(v, op, limit)
% A value within 1e-9 of the limit counts as the limit.
tol = 1e-9 * max(1, abs(limit));
switch op
    case ">="
        tf = v >= limit - tol;
    case "<="
        tf = v <= limit + tol;
    case ">"
        tf = v > limit + tol;
    otherwise
        tf = v < limit - tol;
end
end

function t = sense(op)
switch op
    case ">="
        key = 'dfm_at_least';
    case "<="
        key = 'dfm_at_most';
    case ">"
        key = 'dfm_above';
    otherwise
        key = 'dfm_below';
end
t = gbd.calc.shared.say(key);
end

function t = cited(source)
% The name of a source, what stands before its colon; an assumption is called one.
if strcmp(gbd.prod.basis(source{1}), 'assumption')
    t = gbd.calc.shared.say('dfm_unverified');
    return
end
t = regexprep(source, ':\s.*$', '');
end

function [x, y] = apart(v, limit)
% The value and its limit as texts {tr, en}, with as many digits as it takes to tell a value
% beside the limit from it.
digits = 4;
text = @(a, n) {gbd.ui.fmt(a, 'tr', 'Significant', n), gbd.ui.fmt(a, 'en', 'Significant', n)};
while digits < 12 && abs(v - limit) > 1e-9 * abs(limit) && isequal(text(v, digits), text(limit, digits))
    digits = digits + 1;
end
x = text(v, digits);
y = text(limit, digits);
end

function t = advice(t, fix, up)
% The action with the size that meets the limit, rounded to its safe side.
way = 'down';
if up
    way = 'up';
end
langs = {'tr', 'en'};
for k = 1:2
    t{k} = strrep(t{k}, '{fix}', gbd.ui.fmt(fix, langs{k}, 'Significant', 3, 'Round', way));
end
end
