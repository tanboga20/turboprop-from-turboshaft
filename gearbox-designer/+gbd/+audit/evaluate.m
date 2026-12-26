function rows = evaluate(k, R)
%EVALUATE What became of the criteria, from the checks that were calculated.
%   rows = gbd.audit.evaluate(k, R) is one gbd.audit.row per criterion of k
%   (gbd.audit.criteria). R has the fields
%     tier     'fast' or 'final', the tier that was calculated
%     checks   the checks, gbd.audit.result
%     tools    struct array, what became of each calculation: id, title_tr, title_en, state
%              ('ran', 'empty' without a set, 'error', 'absent', 'stopped'), reason_tr,
%              reason_en
%
%   A criterion fails when one of its checks found something; else it is not evaluated when one
%   of them could not be judged, or its calculation stopped, was not run or is not there; it
%   passes only when all of them passed. A check of needs that did not pass (the mesh did not
%   converge) makes the results of its set rough: those of its own tool, and all of the full
%   check itself or, where from does not name that tool, of any. A rough result cannot pass, it is then not evaluated; one that fails
%   still fails, and its reason says that the number is rough. A check without a limit ('value')
%   is shown, not judged, unless the user gave a limit. What gives nothing to judge, as a part no load reaches,
%   is left out.

rows = gbd.audit.row();
for j = 1:numel(k)
    rows(j) = one(k(j), R);
end
end

function r = one(k, R)
r = gbd.audit.row(k);
if strcmp(k.tier, 'none')
    r = open(r, 'none', {k.why_tr, k.why_en});
    return
end
x = named(R.checks, k.from);
if isempty(x) && strcmp(k.tier, 'final') && strcmp(R.tier, 'fast')
    r = open(r, 'later', gbd.calc.shared.say('audit_reason_later'));
    return
end
if k.changed
    x = judgedBy(x, k);
end
if ~(strcmp(k.tier, 'final') && strcmp(R.tier, 'fast'))     % what it needs runs with the detailed check
    x = trusted(x, k, R);
end
x = x(~strcmp({x.state}, 'nothing') | all(strcmp({x.state}, 'nothing')));
state = {x.state};
[margin, least] = marginOf(x);
found = strcmp(state, 'finding');
r.failed = nnz(found);
r.judged = nnz(found | strcmp(state, 'pass'));

if any(found)
    margin(isnan(margin)) = -Inf;                   % a rule that is broken comes first
    r = filled(r, k, x, found, margin, least);
    r.state = 'fail';
    return
end
[cause, why] = missing(k, R, x);
if any(strcmp(state, 'estimate'))
    r = filled(r, k, x, strcmp(state, 'estimate'), margin, least);
    r.cause = 'estimate';
elseif ~isempty(cause)
    r = open(r, cause, why);
    if strcmp(cause, 'part')
        r.state = 'info';
    end
elseif any(strcmp(state, 'not_evaluated'))
    r = filled(r, k, x, strcmp(state, 'not_evaluated'), margin, least);
    r.cause = 'data';
elseif any(strcmp(state, 'value'))
    r = filled(r, k, x, strcmp(state, 'value'), margin, least);
    [r.state, r.cause] = deal('info', 'company');
    if isempty(r.reason_tr)
        both = gbd.calc.shared.say('audit_reason_company');
        [r.reason_tr, r.reason_en] = deal(both{:});
    end
elseif any(strcmp(state, 'pass'))
    margin(isnan(margin)) = Inf;
    r = filled(r, k, x, strcmp(state, 'pass'), margin, least);
    r.state = 'pass';
else                                                % nothing to judge in any of its parts
    r = filled(r, k, x, true(size(x)), margin, least);
    [r.state, r.cause] = deal('info', 'part');
end
end

% ---------------------------------------------------------------- the checks of a criterion

function x = named(checks, list)
% The checks a list of '<tool>:<check>@<load>' names.
hit = false(size(checks));
for e = list
    [tool, id, load] = partsOf(e{1});
    hit = hit | (strcmp({checks.tool}, tool) & strcmp({checks.id}, id) & (isempty(load) | strcmp({checks.load}, load)));
end
x = checks(hit);
end

function [tool, id, load] = partsOf(e)
t = regexp(e, '^([^:]+):(\w+)@?(\w*)$', 'tokens', 'once');
[tool, id, load] = t{:};
end

function x = trusted(x, k, R)
% The checks x with those of a rough calculation: one that passed is not evaluated, one that
% found something says that its number is rough.
from = cellfun(@(e) partsOf(e), k.from, 'UniformOutput', false);
for e = k.needs
    [tool, ~, load] = partsOf(e{1});
    t = R.tools(strcmp({R.tools.id}, tool));
    if isempty(t) || strcmp(t.state, 'empty')
        continue                                    % the design has nothing of the kind, or an estimate
    end
    in = true(size(x));
    if any(strcmp(from, tool))
        in = strcmp({x.tool}, tool) | strcmp({x.tool}, 'design.audit');
    end
    y = named(R.checks, e);
    in = in & ismember({x.state}, {'pass', 'finding', 'value', 'estimate'});
    for j = find(in)
        own = strcmp(x(j).tool, tool);
        z = y;
        if own
            z = y([y.set] == x(j).set);
        end
        if own && ~isempty(load) && ~strcmp(x(j).load, load)
            continue
        end
        if isempty(z)
            why = gbd.calc.shared.say('audit_reason_missing_check', {t.title_tr, t.title_en});
            about = why;
        elseif all(strcmp({z.state}, 'pass'))
            continue
        else
            z = z(find(~strcmp({z.state}, 'pass'), 1));
            why = gbd.calc.shared.say('audit_reason_need', {z.label_tr, z.label_en}, {z.reason_tr, z.reason_en});
            about = {[z.label_tr ': ' z.reason_tr], [z.label_en ': ' z.reason_en]};
        end
        if strcmp(x(j).state, 'finding')
            rough = gbd.calc.shared.say('audit_reason_rough');
            x(j).reason_tr = strtrim([x(j).reason_tr ' ' rough{1} ' ' about{1}]);
            x(j).reason_en = strtrim([x(j).reason_en ' ' rough{2} ' ' about{2}]);
        else
            x(j).state = 'not_evaluated';
            [x(j).reason_tr, x(j).reason_en] = deal(why{:});
        end
    end
end
end

function x = judgedBy(x, k)
% The checks x that have the unit of the criterion against the limit the user gave.
for j = find(ismember({x.state}, {'pass', 'finding', 'value'}) & isfinite([x.value]) & strcmp({x.unit}, k.unit))
    x(j).limit = k.limit;
    ok = x(j).value >= k.limit;
    if strcmp(k.sense, 'max')
        ok = x(j).value <= k.limit;
    end
    x(j).state = 'finding';
    if ok
        x(j).state = 'pass';
    end
    both = gbd.calc.shared.limitReason(x(j).value, k.limit, x(j).unit, k.sense);
    [x(j).reason_tr, x(j).reason_en] = deal(both{:});
end
end

function [margin, least, room] = marginOf(x)
% How far each check is inside its limit, as a share of it, and whether the limit is a least
% one: a check does not say so, but it follows from its state and on which side the value is.
% room is the same in the unit of the check, for a limit of zero has no share.
[margin, room] = deal(nan(size(x)));
least = true(size(x));
for j = 1:numel(x)
    [v, l] = deal(x(j).value, x(j).limit);
    if ~any(strcmp(x(j).state, {'pass', 'finding', 'estimate'})) || ~isfinite(v) || ~isfinite(l)
        continue
    end
    least(j) = strcmp(x(j).state, 'estimate') || (v >= l) == strcmp(x(j).state, 'pass');
    room(j) = (2 * least(j) - 1) * (v - l);
    if l ~= 0
        margin(j) = (2 * least(j) - 1) * (v / l - 1) * sign(l);
    end
end
end

function [cause, why] = missing(k, R, x)
% Why the criterion cannot pass whatever its checks x say: a calculation behind it stopped, was
% not run or is not there, or gave none of its checks; '' when nothing is missing.
cause = '';
why = {'', ''};
from = unique(cellfun(@(e) partsOf(e), k.from, 'UniformOutput', false));
states = cell(size(from));
for j = 1:numel(from)
    t = R.tools(strcmp({R.tools.id}, from{j}));
    states{j} = 'absent';
    if ~isempty(t)
        states{j} = t.state;
    end
end
for s = {'error', 'stopped', 'absent'}
    j = find(strcmp(states, s{1}), 1);
    if isempty(j)
        continue
    end
    cause = s{1};
    if strcmp(cause, 'error')
        t = R.tools(strcmp({R.tools.id}, from{j}));
        why = {t.reason_tr, t.reason_en};
    else
        why = gbd.calc.shared.say(['audit_reason_' cause]);
    end
    return
end
for j = find(strcmp(states, 'ran'))                 % a check its calculation always gives
    due = setdiff(k.from(startsWith(k.from, [from{j} ':'])), k.optional);
    for e = reshape(due, 1, [])
        if isempty(named(R.checks, e))
            t = R.tools(strcmp({R.tools.id}, from{j}));
            cause = 'data';
            why = gbd.calc.shared.say('audit_reason_missing_check', {t.title_tr, t.title_en});
            return
        end
    end
end
if ~isempty(x)
    return
elseif all(strcmp(states, 'empty'))
    cause = 'part';
    why = gbd.calc.shared.say('audit_reason_part');
else
    t = R.tools(strcmp({R.tools.id}, from{find(strcmp(states, 'ran'), 1)}));
    cause = 'data';
    why = gbd.calc.shared.say('audit_reason_missing_check', {t.title_tr, t.title_en});
end
end

% ---------------------------------------------------------------- the row

function r = open(r, cause, why)
r.cause = cause;
[r.reason_tr, r.reason_en] = deal(why{:});
end

function r = filled(r, k, x, pick, margin, least)
% The row with the check of pick that has the smallest margin; of those with a limit of zero, in
% one unit, the one with the least room.
at = find(pick);
[m, j] = min(margin(at));                           % the first where no margin is known
if ~isfinite(m)
    at = at(isequaln(m, NaN) | margin(at) == m);
    j = 1;
    if isscalar(unique({x(at).unit}))
        [~, ~, room] = marginOf(x(at));
        [~, j] = min(room);
    end
end
j = at(j);
c = x(j);
r.value = c.value;
r.limit = c.limit;
r.unit = c.unit;
if any(strcmp(c.state, {'pass', 'finding'})) && isfinite(c.value) && isfinite(c.limit)
    r.sense = 'max';
    r.distance = c.limit - c.value;
    if least(j)
        r.sense = 'min';
        r.distance = -r.distance;
    end
    if c.limit ~= 0
        r.margin = margin(j);
    end
    [r.much_tr, r.much_en] = howMuch(r, strcmp(c.state, 'pass'));
end
[r.part_tr, r.part_en] = deal(c.part_tr, c.part_en);
if ~isscalar(unique(regexprep(k.from, '@\w+$', '')))
    [r.check_tr, r.check_en] = deal(c.label_tr, c.label_en);
end
[r.reason_tr, r.reason_en] = deal(c.reason_tr, c.reason_en);
if isempty(r.reason_tr) && isfinite(r.margin)
    both = gbd.calc.shared.limitReason(c.value, c.limit, c.unit, r.sense);
    [r.reason_tr, r.reason_en] = deal(both{:});
end
r.tool = c.page;
[r.detail_tr, r.detail_en] = deal(c.detail_tr, c.detail_en);
end

function [tr, en] = howMuch(r, pass)
% How far the value is from its limit, in words: a share of the limit, or beside a limit of
% zero in the unit of the value.
key = 'audit_much_inside';
if ~pass
    key = 'audit_much_below';
    if strcmp(r.sense, 'max')
        key = 'audit_much_above';
    end
end
short = @(v) {gbd.ui.fmtShort(v, 'tr'), gbd.ui.fmtShort(v, 'en')};
if isfinite(r.margin)
    t = gbd.calc.shared.say(key, short(100 * abs(r.margin)));
else
    unit = '';
    if ~any(strcmp(r.unit, {'–', '-', ''}))
        unit = [' ' r.unit];
    end
    t = gbd.calc.shared.say([key '_unit'], short(abs(r.distance)), unit);
end
[tr, en] = t{:};
end
