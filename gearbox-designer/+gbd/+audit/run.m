function A = run(res, opt)
%RUN One design through every criterion of the full check.
%   A = gbd.audit.run(res)
%   A = gbd.audit.run(res, opt)
%
%   res   a gbd.run result with a design; error gbd:audit:noDesign without one. An accessory
%         gearbox that was calculated beside it (res.agb) is judged too
%   opt   a struct, every field optional:
%     tier       'fast' (default): the calculations that take seconds. 'final': the finite
%                elements and the temperatures too, a few minutes
%     limits     the user's own limits (gbd.audit.limits)
%     slopes     A.slopes of another design of the same arrangement: the fast check then
%                estimates with them what the bending of its housing will do to the teeth. An
%                estimate is shown and never judges
%     only       ids of criteria, a cellstr: the others are left out of A.rows and what they
%                alone need is not calculated
%     stop       true: no further calculation once a blocking criterion has failed
%     Progress   stop = f(p), called before each calculation with a struct: k of K, title_tr,
%                title_en. true stops the check: what is there stays, the rest is not evaluated
%     heat       false: the design as it stands in res, without its temperatures. That saves most
%                of the seconds where many designs are compared; the bearings then have the clearance
%                class and the one temperature of the inputs, so their lives come out too long. The
%                design that is shown needs the check with them
%     Sources    another table of calculations (gbd.audit.sources), for the tests
%
%   Unless opt.heat is false the design is judged with the bearing clearances and the oil its
%   temperatures ask for (gbd.size.withRunning), whether res has them already or not.
%
%   No physics is written here: every number comes from the calculators of the app
%   (gbd.audit.sources), called as their pages call them, each once. An error of a calculation,
%   a missing input or a missing toolbox leaves its criteria not evaluated and says why; it is
%   never a pass.
%
%   A has the fields
%     rows         one per criterion, in their order (gbd.audit.row)
%     counts       how many rows are pass, cured, fail, not_evaluated and info
%     tier, complete   the tier asked for, and whether every calculation of it ran
%     ok           no blocking criterion failed. It says nothing about those not evaluated
%     load_margin  how many times the design torque the teeth carry until the first of their
%                  criteria is at its limit (the tooth root grows with the torque, the contact
%                  stress with its square root), load_margin_id that criterion; NaN and '' when
%                  no tooth was judged. Shafts, bearings and joints are not in it
%     slopes       struct array per mesh, from the finite elements of the housing: name, a, b,
%                  theta [rad], the slope of the two shafts against each other in the direction
%                  of the tooth force, and width [mm]; those of opt without them
%     K            struct array per mesh: name, the load distribution factor of the sizing
%                  (assumed), the one with the tilt of the housing (K), and the safety factors
%                  left with it, SH and SF
%     gears        struct array per kind of gear with the vibration of its body (gbd.audit.gearRows), empty
%                  without that calculation
%     used         struct array, one per calculation: id, title_tr, title_en, state ('ran',
%                  'error', 'empty', 'absent', 'stopped'), seconds and sets
%     unused       checks that were calculated and that no criterion uses and none leaves out:
%                  empty, or the table of the criteria has a gap
%     checks       what the rows were judged from, for gbd.audit.judge: tier, checks, tools (as
%                  gbd.audit.evaluate reads them) and ids, the criteria asked for
%     seconds      duration

if nargin < 2
    opt = struct();
end
o = options(opt);
if ~(isstruct(res) && isscalar(res) && isfield(res, 'ok') && isequal(res.ok, true) && isfield(res, 'R') ...
        && isfield(res.R, 'best') && ~isempty(res.R.best))
    error('gbd:audit:noDesign', '%s', strjoin(gbd.calc.shared.say('audit_no_design'), ' / '));
end
timer = tic;
res = gbd.calc.shared.oneDesign(res);       % no check reads the other designs of the search
if o.heat                               % bearings and oil as its temperatures ask
    res = gbd.size.withRunning(res);
end
k = gbd.audit.criteria(o.limits);
if ~isempty(o.only)
    k = k(ismember({k.id}, o.only));
end
S = o.Sources;
if isempty(S)
    S = gbd.audit.sources();
end
tiers = {'fast', 'final'};
tiers = tiers(1:find(strcmp(tiers, o.tier)));
asked = k(ismember({k.tier}, tiers));
list = [asked.from, asked.needs];
if strcmp(o.tier, 'fast')               % checks of the detailed tier the sizing or an estimate answers
    early = [{}, k(strcmp({k.tier}, 'final')).from];        % {} when none is asked for
    list = [list, early(startsWith(early, 'calc.thermal:') | ~isempty(o.slopes))];
end
S = S(ismember({S.id}, neededTools(list, S)) & ismember({S.tier}, tiers));

C = struct('res', res, 'tier', o.tier, 'slopes', o.slopes, 'runs', struct(), 'bearings', [], 'more', struct(), 'failed', struct());
R = struct('tier', o.tier, 'checks', gbd.audit.result(), 'tools', struct('id', {}, 'title_tr', {}, 'title_en', {}, ...
    'state', {}, 'reason_tr', {}, 'reason_en', {}, 'seconds', {}, 'sets', {}));
stopped = false;
for j = 1:numel(S)
    s = S(j);
    if ~stopped && ~isempty(o.Progress)
        stopped = isequal(o.Progress(struct('k', j, 'K', numel(S), 'title_tr', s.title_tr, 'title_en', s.title_en)), true);
    end
    t = struct('id', s.id, 'title_tr', s.title_tr, 'title_en', s.title_en, 'state', 'stopped', 'reason_tr', '', ...
        'reason_en', '', 'seconds', 0, 'sets', 0);
    if ~stopped
        [t, C, found] = calculated(t, s, C);
        R.checks = [R.checks, found];
    end
    R.tools(j) = t;
    if o.stop && ~stopped
        done = {R.tools.id};
        ready = arrayfun(@(c) all(ismember(neededTools([c.from, c.needs], S), done)), asked);
        rows = gbd.audit.evaluate(asked(ready), R);
        stopped = any(strcmp({rows.state}, 'fail') & [rows.blocking]);
    end
end

R.checks = beforeSizing(R.checks, res);
R.ids = {k.id};
A = struct('rows', gbd.audit.row(), 'counts', struct(), 'tier', o.tier, 'complete', ~stopped && isempty(o.only), ...
    'ok', false, 'load_margin', NaN, 'load_margin_id', '');
A.slopes = o.slopes;
A.K = struct('name_tr', {}, 'name_en', {}, 'assumed', {}, 'K', {}, 'SH', {}, 'SF', {});
if isfield(C.more, 'slopes')
    [A.slopes, A.K] = deal(C.more.slopes, C.more.K);
end
A.gears = [];
if isfield(C.more, 'gears')
    A.gears = C.more.gears;
end
A.used = rmfield(R.tools, {'reason_tr', 'reason_en'});
A.unused = unusedOf(R.checks);
A.checks = R;
A = gbd.audit.judge(A, o.limits);
A.seconds = toc(timer);
end

% ---------------------------------------------------------------- the calculations

function [t, C, found] = calculated(t, s, C)
% The checks of the source s, and what became of it; the results others need go into C.
found = gbd.audit.result();
if ~s.there
    t.state = 'absent';
    return
end
timer = tic;
try
    [found, C, t.sets] = s.run(C);
    t.state = 'ran';
    if t.sets == 0
        t.state = 'empty';
    end
catch err
    t.state = 'error';
    text = strtrim(regexprep(err.message, '\s+', ' '));
    if isempty(text)
        text = err.identifier;
    end
    both = gbd.calc.shared.say('audit_reason_error', {t.title_tr, t.title_en}, text);
    [t.reason_tr, t.reason_en] = deal(both{:});
    C.failed.(strrep(s.id, '.', '_')) = both;
end
t.seconds = toc(timer);
end

function x = beforeSizing(x, res)
% The checks x of a housing with the walls from before its sizing: what does not hold says so, and which page
% sizes it. A housing that is sized (gbd.calc.housingfea.withWalls) gets nothing.
detail = gbd.calc.shared.detailOf(res);
if isstruct(detail) && isfield(detail, 'walls') && ~isempty(detail.walls)
    return
end
say = @gbd.calc.shared.say;
why = say('audit_reason_housing_unsized', say('tool_cad_mounts_title'));
judged = ismember({x.state}, {'finding', 'not_evaluated'}) & isfinite([x.value]);
for k = find(judged & strcmp({x.page}, 'advanced.housingfea'))
    x(k).reason_tr = strtrim([why{1} ' ' x(k).reason_tr]);
    x(k).reason_en = strtrim([why{2} ' ' x(k).reason_en]);
end
end

function ids = toolsOf(list)
% The tool ids of '<tool>:<check>' entries, each once.
ids = unique(extractBefore(reshape(list, 1, []), ':'));
end

function ids = neededTools(list, S)
% The tools of the entries of list, and those whose results the full check itself reads.
ids = toolsOf(list);
own = S(strcmp({S.id}, 'design.audit'));
if isempty(own)
    return
end
if any(ismember(ids, {'cad.parts', 'production.dfm', 'production.heat'}))   % their plan has the bearings chosen
    ids{end + 1} = 'calc.bearing';
end
for id = extractAfter(regexprep(list(startsWith(list, 'design.audit:')), '@\w+$', ''), ':')
    ids = [ids, {own.uses.(id{1})}]; %#ok<AGROW>
end
end

% ---------------------------------------------------------------- the table without a gap

function ids = unusedOf(checks)
% The checks no criterion names and data/audit/outside.csv does not leave out.
k = gbd.audit.criteria();
known = regexprep([k.from, k.needs], '@\w+$', '');
T = gbd.lib.readLibrary(fullfile(fileparts(fileparts(fileparts(mfilename('fullpath')))), 'data', 'audit', ...
    'outside.csv'), {});
ids = setdiff(strcat({checks.tool}, ':', {checks.id}), [known, reshape(cellstr(T.check), 1, [])]);
end

% ---------------------------------------------------------------- the options

function o = options(opt)
o = struct('tier', 'fast', 'limits', struct(), 'slopes', [], 'only', {{}}, 'stop', false, 'heat', true, 'Progress', [], 'Sources', []);
for f = reshape(fieldnames(opt), 1, [])
    if ~isfield(o, f{1})
        error('gbd:audit:opt', 'Unknown option: %s.', f{1});
    end
    o.(f{1}) = opt.(f{1});
end
if ~any(strcmp(o.tier, {'fast', 'final'}))
    error('gbd:audit:opt', 'tier must be ''fast'' or ''final''.');
end
if isempty(o.slopes)
    o.slopes = struct('name_tr', {}, 'name_en', {}, 'a', {}, 'b', {}, 'theta', {}, 'width', {});
end
end
