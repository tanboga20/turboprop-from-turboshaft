function G = digest(res)
%DIGEST The digest of a run: what a comparison of two results needs of it, in a small struct.
%   G = gbd.diff.digest(res) takes the result res of gbd.run, also one without a design,
%   and keeps its numbers without its formulas, notes, guides and other designs. It holds
%   plain MATLAB types only, so that the history of the window can store it. Its fields:
%     version      1, the version of this form
%     ok, message_tr, message_en   as the run gave them; a run without a design whose
%                  message is empty takes that of the check of the trace that failed
%     arch, mode   the architecture shown and whether it was forced ('auto', 'forced'). A design
%                  that is not the one of the search (res.choice) has 'chosen' when it was chosen
%                  by hand or for a goal, and 'taken' when the app took it itself: the first
%                  design of the search got too heavy or did not hold (res.R.sized.teeth), or a
%                  search for a goal ended without one (stand_in of gbd.goal.search)
%     params, sources   every parameter value and its source (derived values included)
%     steps        1xK struct array of the trace entries: id, title_tr, title_en
%     rows         1xK struct array, the rows of the calculation trace in its order:
%                  step (trace entry id), name (symbol), value (a number, a row or a text),
%                  unit and from: where an input row comes from, the ids of its trace steps
%                  and parameters joined by spaces ('derived.torque', 'thrust_N assumption'),
%                  with 'assumption' for a value of the app, 'document' for one of a cited
%                  document and 'computed' for one the step computes itself; '' for a result
%                  of the step
%     checks       1xK struct array, the checks of the trace: step, name, value, op,
%                  limit, unit, margin, about and pass (gbd.diff.margins). The fatigue of
%                  the propeller shaft is not among them where the inputs leave its 1P moment
%                  out (onep_mode): its number then holds for a load that is not all there
%     candidates   1xK struct array, the architectures of the run: code, status, mass [kg],
%                  rank, near, ratio_err, hunt, reason_tr, reason_en
%     design       the design by its parts (gbd.arch.parts): ratio, ratio_err (relative),
%                  hunt, offset [mm] and the struct arrays
%                    stages   key, kind ('parallel' or 'planetary'), z (tooth counts), N, m
%                             and b [mm], beta [deg], bearing (of the planets, 'roller',
%                             'plain' or '') and d_pin, the diameter of the pin it runs on
%                    shafts   key, tag, d_o, d_i [mm]
%                  both empty without a design
%     masses       1xK struct array of the mass breakdown: name (the part), mass [kg]; the
%                  last one is 'total'
%     band         the band of the estimated installed mass [lo hi] in kg
%                  (gbd.arch.massEstimate): what the rough mass model can say
%     eta          the efficiency at the maximum continuous power, 0 to 1
%     box          the mass of the accessory gearbox (gbd.diff.boxOf), [] where none was calculated;
%                  a digest of an earlier version lacks the field
%   Without a design the masses are empty and band and eta NaN.

G = struct('version', 1, 'ok', logical(res.ok), 'message_tr', char(res.message), ...
    'message_en', char(res.message_en), 'arch', char(res.arch), 'mode', char(res.mode), ...
    'params', res.params, 'sources', res.sources);
if isfield(res, 'choice') && ~isempty(res.choice)
    G.mode = whoTook(res);
end
if ~G.ok && isempty(G.message_tr)
    for e = reshape(res.trace, 1, [])
        if ~all([e.checks.pass])
            [G.message_tr, G.message_en] = gbd.trace.checkMessage(e);
            break
        end
    end
end
G.steps = reshape(struct('id', {res.trace.id}, 'title_tr', {res.trace.title_tr}, 'title_en', ...
    {res.trace.title_en}), 1, []);
[G.rows, G.checks] = ofTrace(res.trace);
if isfield(res.params, 'onep_mode') && strcmp(res.params.onep_mode, 'left_out')
    G.checks = G.checks(~strcmp({G.checks.name}, 'n_f,prop'));
end
G.candidates = candidatesOf(res.candidates);
[L, P] = deal([], gbd.arch.parts(res));
if res.ok && isstruct(res.R) && isfield(res.R, 'best')
    L = res.R.best;
end
G.design = designOf(L, P);
G.masses = massesOf(L);
G.box = gbd.diff.boxOf(res);
[G.band, G.eta] = deal([NaN NaN], NaN);
if ~isempty(P.arch)
    E = gbd.arch.massEstimate(res);
    G.band = [E.lo, E.hi];
    G.eta = gbd.calc.efficiency.designLosses(res).eta;
end
end

function mode = whoTook(res)
% Who took the design of res in place of that of the search: 'chosen' or 'taken'. The settling
% may keep the design of the search with its own shafts ('hot_own'): that is still the design of the search.
mode = 'chosen';
if isfield(res.R, 'sized') && isfield(res.R.sized, 'teeth') && ~isempty(res.R.sized.teeth)
    mode = 'taken';
    if strcmp(res.R.sized.teeth.cause, 'hot_own')
        mode = char(res.mode);
    end
elseif isfield(res, 'goal') && ~isempty(res.goal) && ~isempty(res.goal.designs) && isfield(res.goal.designs, 'stand_in') ...
        && res.goal.designs(1).stand_in
    mode = 'taken';
end
end

function [rows, checks] = ofTrace(E)
% The rows and the checks of the trace entries E.
[step, name, value, unit, from] = deal(cell(1, 0));
C = cell(1, 0);
for e = reshape(E, 1, [])
    [in, out] = deal(e.inputs, e.outputs);
    names = [textRow(in.name), textRow(out.name)];
    units = [textRow(in.unit), textRow(out.unit)];
    step = [step, repmat({e.id}, 1, numel(names))]; %#ok<AGROW>
    name = [name, names]; %#ok<AGROW>
    value = [value, reshape(in.value, 1, []), reshape(out.value, 1, [])]; %#ok<AGROW>
    unit = [unit, units]; %#ok<AGROW>
    from = [from, cellfun(@originOf, textRow(in.source), 'UniformOutput', false), ...
        repmat({''}, 1, height(out))]; %#ok<AGROW>
    C{end + 1} = checksOf(e, names, units); %#ok<AGROW>
end
rows = reshape(struct('step', step, 'name', name, 'value', value, 'unit', unit, 'from', from), 1, []);
none = struct('step', {}, 'name', {}, 'value', {}, 'op', {}, 'limit', {}, 'unit', {}, 'margin', {}, 'about', {}, ...
    'pass', {});
checks = gbd.diff.margins([reshape(none, 1, 0), C{:}]);
end

function c = textRow(t)
c = reshape(cellstr(string(t)), 1, []);
end

function s = originOf(source)
% The trace steps and parameters a source text names, in its order, then the word for a
% value that no input sets.
hits = regexp(source, '(?<=iz: )[\w.]+(, [\w.]+)*|(?<=parametre: )\w+', 'match');
ids = {};
if ~isempty(hits)
    ids = unique(strsplit(strjoin(hits, ', '), ', '), 'stable');
end
if contains(source, {'varsayım', 'genel: '})
    ids{end + 1} = 'assumption';
elseif isempty(ids) && ~isempty(regexp(source, '^(rgb_\w+\(|arama )', 'once'))
    ids = {'computed'};
elseif isempty(ids)
    ids = {'document'};
end
s = strjoin(ids, ' ');
end

function c = checksOf(e, names, units)
% The checks of entry e, each with the unit of its row.
c = cell(1, numel(e.checks));
for k = 1:numel(c)
    q = e.checks(k);
    unit = '–';
    at = find(strcmp(names, q.quantity), 1);
    if ~isempty(at)
        unit = units{at};
    end
    c{k} = struct('step', e.id, 'name', q.quantity, 'value', q.value, 'op', q.op, 'limit', q.limit, ...
        'unit', unit, 'margin', NaN, 'about', '', 'pass', q.pass);
end
c = [c{:}];
end

function c = candidatesOf(cands)
c = reshape(struct('code', {}, 'status', {}, 'mass', {}, 'rank', {}, 'ratio_err', {}, 'hunt', {}, ...
    'reason_tr', {}, 'reason_en', {}), 1, 0);
for x = reshape(cands, 1, [])
    key = struct('ratio_err', NaN, 'hunt', false);
    if isstruct(x.R) && isfield(x.R, 'best') && ~isempty(x.R.best)
        key = x.R.best.key;
    end
    c(end + 1) = struct('code', x.code, 'status', x.status, 'mass', x.mass, 'rank', x.rank, ...
        'ratio_err', key.ratio_err, 'hunt', logical(key.hunt), 'reason_tr', x.reason_tr, ...
        'reason_en', x.reason_en); %#ok<AGROW>
end
end

function d = designOf(L, P)
d = struct('ratio', NaN, 'ratio_err', NaN, 'hunt', false, 'offset', NaN, ...
    'stages', struct('key', {}, 'kind', {}, 'z', {}, 'N', {}, 'm', {}, 'b', {}, 'beta', {}, 'bearing', {}, 'd_pin', {}), ...
    'shafts', struct('key', {}, 'tag', {}, 'd_o', {}, 'd_i', {}));
if isempty(L)
    return
end
[d.ratio, d.ratio_err, d.hunt, d.offset] = deal(L.key.ratio, L.key.ratio_err, logical(L.key.hunt), L.key.offset);
for m = reshape(P.meshes, 1, [])
    if isempty(m.tag)                       % the meshes of a planetary stage are tagged
        d.stages(end + 1) = struct('key', m.key, 'kind', 'parallel', 'z', [m.z1 m.z2], 'N', NaN, 'm', m.mn, ...
            'b', m.b, 'beta', m.beta, 'bearing', '', 'd_pin', NaN);
    end
end
for s = reshape(P.planetary, 1, [])
    d.stages(end + 1) = struct('key', s.key, 'kind', 'planetary', 'z', [s.zs s.zp s.zr], 'N', s.N, 'm', s.m, ...
        'b', s.b, 'beta', 0, 'bearing', s.bearing, 'd_pin', s.ref.brg.d_pin);
end
[~, k] = sort({d.stages.key});
d.stages = d.stages(k);
for x = reshape(P.shafts, 1, [])
    d.shafts(end + 1) = struct('key', x.key, 'tag', x.tag, 'd_o', x.d_o, 'd_i', x.d_i);
end
end

function m = massesOf(L)
% The mass breakdown of design L: its parts by the estimate of the search, what the drawn parts
% weigh more or less (details) and the total, that of the drawn parts (gbd.arch.massOf).
% prop_shaft is a share of the shafts, named by the trace and not added again.
m = struct('name', {}, 'mass', {});
if isempty(L)
    return
end
for f = setdiff(reshape(fieldnames(L.mass), 1, []), {'prop_shaft', 'total', 'drawn'}, 'stable')
    m(end + 1) = struct('name', f{1}, 'mass', L.mass.(f{1})); %#ok<AGROW>
end
[total, weighed] = gbd.arch.massOf(L);
if weighed
    m(end + 1) = struct('name', 'details', 'mass', total - L.mass.total);
end
m(end + 1) = struct('name', 'total', 'mass', total);
end
