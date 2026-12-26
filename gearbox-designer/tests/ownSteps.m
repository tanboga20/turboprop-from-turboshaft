function S = ownSteps(which)
%OWNSTEPS Further steps for gbd.accept.run: what the app does with a design beyond gbd.accept.steps.
%   S = ownSteps() is the table of gbd.accept.steps followed by the steps of this file, so that
%   opts.Steps = ownSteps() takes an engine of the user through both. S = ownSteps(which) takes
%   only the steps that the row cellstr which names, with those they need. The steps of this file:
%     own.agb        an accessory gearbox for three accessories on standard pads (gbd.agb.run)
%     own.check      the full check with the finite elements (gbd.audit.run)
%     own.fea        the analyses of the FEA page (gbd.fea.casesOf, compute)
%     own.goals      the goals efficiency, life and size (gbd.goal.search), 60 s each
%     own.recompute  the written script run: the same design to 1e-6 kg
%     own.reopen     the project file read into new inputs: the same inputs as those of the design
%     own.housing    the housing sized with finite elements (gbd.calc.housingfea.sizeDesign);
%                    minutes long, so only where it is asked for by name
%   Shared helper of the tests (not a test itself).

E = {
    'own.agb',       {'design'},        {@gbd.agb.run},                         @agbStep
    'own.check',     {'design'},        {@gbd.audit.run},                       @checkStep
    'own.fea',       {'design'},        {@gbd.fea.casesOf, @gbd.fea.compute},   @feaStep
    'own.goals',     {'design'},        {@gbd.goal.search},                     @goalsStep
    'own.recompute', {'report.script'}, {@gbd.run},                             @recomputeStep
    'own.reopen',    {'report.project'}, {@gbd.project.read},                   @reopenStep
    'own.housing',   {'design'},        {@gbd.calc.housingfea.sizeDesign},      @housingStep
    };
own = reshape(struct('id', E(:, 1), 'title_tr', E(:, 1), 'title_en', E(:, 1), 'needs', E(:, 2), ...
    'uses', E(:, 3), 'run', E(:, 4)), 1, []);
S = gbd.accept.steps();
if nargin < 1
    S = [S, own(~strcmp({own.id}, 'own.housing'))];
    return
end
S = [S, own];
want = which;
grew = true;
while grew                              % with what they need in turn
    more = unique([want, S(ismember({S.id}, want)).needs]);
    grew = numel(more) > numel(want);
    want = more;
end
S = S(ismember({S.id}, want));
end

function r = agbStep(C)
% No published list for an engine of the user: three accessories on standard pads stand for his.
res = C.got.design;
assert(height(gbd.agb.defaults(res.params.engine_id)) == 0, 'the list of another engine was given');
acc = gbd.agb.list([gbd.agb.fromPad('MS3325-1', 'tachometer'); gbd.agb.fromPad('MS3326-2', 'starter_generator'); ...
    gbd.agb.fromPad('MS3327-1', 'hydraulic_pump')], res);
B = gbd.agb.run(res, acc);
if B.ok
    r = gbd.accept.outcome('ok', both('%.2f kg, take-off %s', B.drawn.total, B.takeoff.id), B);
else
    r = gbd.accept.outcome('finding', {B.msg_tr, B.msg_en}, B);
end
end

function r = checkStep(C)
A = gbd.audit.run(C.got.design, struct('tier', 'final'));
items = gbd.accept.item();
as = struct('pass', 'ok', 'cured', 'ok', 'info', 'ok', 'fail', 'finding', 'not_evaluated', 'not_evaluated');
for w = reshape(A.rows, 1, [])
    state = as.(w.state);
    why = {[w.cause ' ' w.reason_tr], [w.cause ' ' w.reason_en]};
    if strcmp(w.cause, 'error')
        state = 'error';
    end
    items(end + 1) = gbd.accept.item({w.name_tr, w.name_en}, state, why); %#ok<AGROW>
end
r = gbd.accept.outcome(items, [], A);
end

function r = feaStep(C)
items = gbd.accept.item();
cases = arrayfun(@(a) gbd.fea.casesOf(C.got.design, a.id), gbd.fea.analyses(), 'UniformOutput', false);
for c = [cases{:}]
    label = {c.analysis, c.analysis};
    try
        x = gbd.fea.compute(c);
        state = strrep(strrep(x.out.headline.state, 'info', 'ok'), 'pass', 'ok');
        items(end + 1) = gbd.accept.item(label, state, {x.out.summary_tr, x.out.summary_en}); %#ok<AGROW>
    catch err
        items(end + 1) = gbd.accept.item(label, 'error', both('%s', errorOf(err))); %#ok<AGROW>
    end
end
r = gbd.accept.outcome(items);
end

function r = goalsStep(C)
res = C.got.design;
items = gbd.accept.item();
for g = {'efficiency', 'overhaul', 'size'}
    try
        F = gbd.goal.search(res, gbd.goal.spec(res.params, 'goal', g{1}), struct('budget', 60));
        items(end + 1) = gbd.accept.item(g([1 1]), 'ok', both('%d designs', numel(F.designs))); %#ok<AGROW>
        if isempty(F.designs)
            items(end).state = 'finding';
        end
    catch err
        items(end + 1) = gbd.accept.item(g([1 1]), 'error', both('%s', errorOf(err))); %#ok<AGROW>
    end
end
r = gbd.accept.outcome(items);
end

function r = recomputeStep(C)
% The script as a user runs it: from its folder, with nothing but what it holds.
file = fullfile(C.folder, 'tasarim_betigi.m');
x = ranScript(file);
r = same(C.got.design, x, 'script');
end

function res = ranScript(file)
evalc('run(file)');
end

function r = reopenStep(C)
P = gbd.project.read(fullfile(C.folder, 'proje.rgbproj.json'), C.lang);
reg = gbd.params.Registry();
in = P.design.inputs;
for id = reshape(fieldnames(in), 1, [])
    if ~isempty(in.(id{1}).value)
        reg.set(id{1}, in.(id{1}).value);
    end
end
[a, b] = deal(reg.toStruct(), C.got.design.params);
ids = fieldnames(b).';
differ = ids(~cellfun(@(f) isfield(a, f) && isequaln(a.(f), b.(f)), ids));
if ~isempty(differ)
    r = gbd.accept.outcome('error', both('inputs differ: %s', strjoin(differ, ', ')));
    return
end
r = gbd.accept.outcome('ok', both('%d inputs read again, all the same', numel(ids)));
end

function r = housingStep(C)
R = gbd.calc.housingfea.sizeDesign(C.got.design);
state = 'ok';
if ~R.ok
    state = 'finding';
end
r = gbd.accept.outcome(state, both('%.2f kg instead of %.2f kg', R.kg, R.kg0), R);
end

function r = same(a, b, what)
[ma, mb] = deal(gbd.arch.massOf(a.R.best), NaN);
if isstruct(b) && isfield(b, 'ok') && b.ok
    mb = gbd.arch.massOf(b.R.best);
end
state = 'ok';
if ~(abs(ma - mb) < 1e-6)
    state = 'finding';
end
r = gbd.accept.outcome(state, both('%s: %.6f kg, design %.6f kg', what, mb, ma));
end

function t = both(form, varargin)
t = repmat({sprintf(form, varargin{:})}, 1, 2);
end

function t = errorOf(err)
t = err.message;
if ~isempty(err.stack)
    t = sprintf('%s (%s:%d)', t, err.stack(1).name, err.stack(1).line);
end
end
