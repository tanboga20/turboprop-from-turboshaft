function w = written(res)
%WRITTEN A settled design as a few numbers and names, from which it is built again.
%   w = gbd.size.written(res): res is a design that gbd.size.settle settled. The project file and
%   the MATLAB script keep w, and gbd.size.rebuild builds the same design from it. So the design does
%   not depend on how fast a computer searches. w is a struct of texts, numbers and structs:
%     inputs    the SHA-256 of the inputs as text (gbd.arch.inputTexts): with other inputs w is out
%               of date
%     arch, teeth, stage   the design as gbd.arch.choice names it
%     mass_kg   its mass (gbd.arch.massOf)
%     least     the needs of its shafts and planet bearings (res.R.sized.least)
%     grades    the grade of each part whose material the app chose, a field per part
%     search    what the search was run with that found it (res.R.sized.search)
%     others    only where other arrangements were settled beside it (private/lighterHot): arch, teeth, stage,
%               least, grades and holds of each
%     out       only where an arrangement of an automatic run has no design in the list: arch, reason_tr and
%               reason_en of each
%     told      why it is not the first design of the search: searched, planets, teeth and hot of
%               res.R.sized
%     goal      only where the inputs ask for a goal (gbd.goal.asked) and its search found nothing better
%               than the lightest design, which is this one: id, the goal, and mass_pct, how much
%               heavier a design was allowed to be [%], left out when it was free
%   A design found for a goal, taken for its teeth or chosen by the user is a choice as well
%   (res.choice), which gbd.size.rebuild asks for beside w. A result that was not settled, or without a
%   design, gives [].

w = [];
if ~isstruct(res) || ~isscalar(res) || ~isfield(res, 'R') || ~isstruct(res.R) || ~isfield(res.R, 'sized') ...
        || ~isfield(res.R.sized, 'least')
    return
end
c = gbd.arch.choice(res, res.R.best, '');
told = struct();
for f = {'searched', 'planets', 'teeth', 'hot'}
    if isfield(res.R.sized, f{1}) && ~isempty(res.R.sized.(f{1}))
        told.(f{1}) = res.R.sized.(f{1});
    end
end
w = struct('inputs', gbd.fea.sha256(jsonencode(gbd.arch.inputTexts(res.params))), 'arch', c.arch, 'teeth', c.teeth, ...
    'stage', c.stage, 'mass_kg', gbd.arch.massOf(res.R.best), 'least', res.R.sized.least, 'grades', gradesOf(res), 'told', told);
if isfield(res.R.sized, 'search')
    w.search = res.R.sized.search;
end
for c = reshape(res.candidates, 1, [])
    if strcmp(c.code, res.arch)
        continue
    elseif isstruct(c.R) && isfield(c.R.sized, 'grades')
        [~, o] = nameOf(res, c.code, c.R.best);
        w = added(w, 'others', struct('arch', o.arch, 'teeth', o.teeth, 'stage', o.stage, 'least', c.R.sized.least, ...
            'grades', c.R.sized.grades, 'holds', c.R.sized.holds));
    elseif strcmp(c.status, 'failed') && strcmp(res.mode, 'auto')
        w = added(w, 'out', struct('arch', c.code, 'reason_tr', c.reason_tr, 'reason_en', c.reason_en));
    end
end
if gbd.goal.asked(res.params) && (~isfield(res, 'choice') || isempty(res.choice))
    q = gbd.goal.spec(res.params);
    w.goal = struct('id', q.goal);
    if isfinite(q.mass_pct)
        w.goal.mass_pct = q.mass_pct;
    end
end
end

function w = added(w, name, x)
% w with x at the end of its list name.
if isfield(w, name)
    w.(name)(end + 1) = x;
else
    w.(name) = x;
end
end
