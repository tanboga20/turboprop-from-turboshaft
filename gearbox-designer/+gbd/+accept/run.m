function M = run(engines, opts)
%RUN Engines of the library through every step of the app, with what became of each step.
%   M = gbd.accept.run()                  every engine of gbd.lib.engines
%   M = gbd.accept.run(engines)           the ids of a cellstr; [] or {} for every engine
%   M = gbd.accept.run(engines, opts)
%
%   opts is a struct, every field optional:
%     architectures  'shown' (default): the design the example of the engine asks for.
%                    'all': after it every other architecture whose ratio window holds the
%                    ratio of the engine, each forced, with the axis and the direction of
%                    rotation free
%     folder         where the steps write their files, one folder per design. The summary
%                    (gbd.accept.write) is written there after every design, so a run that
%                    ends early leaves what it has. '' (default): a temporary folder, deleted
%                    at the end, and no summary
%     lang           language of the files, 'tr' (default) or 'en'
%     Progress       stop = f(p), called before each step with a struct: k (the step, counted
%                    over all designs) of K (those known so far: a design of 'all' joins when
%                    the first one of its engine is done), engine, name_tr, name_en, arch,
%                    step, title_tr, title_en. true stops the run: the steps done stay, the
%                    others are 'skipped'. A step under way is not interrupted
%     Steps          another table of steps (gbd.accept.steps), for the tests
%     InputsOf       another function for the inputs (gbd.accept.inputsOf), for the tests
%
%   A step runs when every step it needs gave a value. An error of one step is its result;
%   the other steps go on. A step that could not be judged, was not run or has findings
%   always says why; one that does not is an error of that step.
%
%   M has the fields
%     started        date and time, 'yyyy-MM-dd HH:mm'
%     seconds        duration
%     cancelled      Progress stopped the run
%     architectures  as asked
%     steps          1xS struct array: id, title_tr, title_en. The first, 'inputs', is the
%                    inputs of the engine themselves
%     rows           1xR struct array, one per design: engine, name_tr, name_en, arch (of the
%                    design shown, '' without one), forced, missing (gbd.accept.inputsOf),
%                    folder ('' for a temporary one) and results, a 1xS struct array with
%                      step, state (gbd.accept.states), reason_tr, reason_en, seconds
%                      cause   why it was not run: 'absent' (the app does not have it yet),
%                              'needs' (a step it needs gave nothing), 'cancelled'; else ''
%                      where   for an error the function and line it came from, else ''
%                      items   its entries (gbd.accept.item)
%                      files   the files it wrote
%   Errors: gbd:accept:opts for an unknown option or value; gbd:accept:steps for a step that
%   needs one that does not stand before it.

if nargin < 1
    engines = {};
end
if nargin < 2
    opts = struct();
end
o = options(opts);
L = gbd.lib.engines();
if isempty(engines)
    engines = cellstr(L.id);
end
engines = reshape(cellstr(engines), 1, []);
S = [inputsStep(), o.Steps];
checkNeeds(S);

timer = tic;
M = struct('started', char(datetime('now', 'Format', 'yyyy-MM-dd HH:mm')), 'seconds', 0, ...
    'cancelled', false, 'architectures', o.architectures, ...
    'steps', struct('id', {S.id}, 'title_tr', {S.title_tr}, 'title_en', {S.title_en}), 'rows', []);
root = o.folder;
if isempty(root)
    root = tempname();
    clean = onCleanup(@() dropFolder(root));
end

K = numel(engines) * numel(S);
done = 0;
for e = engines
    name = {e{1}, e{1}};
    k = find(L.id == string(e{1}), 1);
    if ~isempty(k)
        name = {char(L.name_tr(k)), char(L.name_en(k))};
    end
    [reg, missing, failure] = inputs(o.InputsOf, e{1});
    codes = {''};
    j = 0;
    while j < numel(codes)
        j = j + 1;
        row = struct('engine', e{1}, 'name_tr', name{1}, 'name_en', name{2}, 'arch', codes{j}, ...
            'forced', j > 1, 'missing', missing, 'folder', '', 'results', []);
        C = struct('engine', e{1}, 'reg', designInputs(reg, codes{j}), 'missing', missing, ...
            'failure', failure, 'lang', o.lang, 'folder', ...
            fullfile(root, regexprep([e{1} '-' codes{j}], '-$', '')), 'got', struct());
        makeFolder(C.folder);
        if ~isempty(o.folder)
            row.folder = C.folder;
        end
        results = struct('step', {}, 'state', {}, 'reason_tr', {}, 'reason_en', {}, 'seconds', {}, ...
            'cause', {}, 'where', {}, 'items', {}, 'files', {});
        for s = 1:numel(S)
            done = done + 1;
            if ~M.cancelled && ~isempty(o.Progress)
                M.cancelled = isequal(o.Progress(struct('k', done, 'K', K, 'engine', e{1}, ...
                    'name_tr', name{1}, 'name_en', name{2}, 'arch', row.arch, 'step', S(s).id, ...
                    'title_tr', S(s).title_tr, 'title_en', S(s).title_en)), true);
            end
            [results(s), C] = oneStep(S, s, C, results, M.cancelled);
            if isfield(C.got, 'design') && isstruct(C.got.design) && isfield(C.got.design, 'arch')
                row.arch = C.got.design.arch;
            end
        end
        row.results = results;
        M.rows = [M.rows, row];
        if j == 1 && strcmp(o.architectures, 'all') && strcmp(results(1).state, 'ok') && ~M.cancelled
            codes = [codes, reshape(setdiff(fitting(reg), {row.arch}, 'stable'), 1, [])]; %#ok<AGROW>
            K = K + (numel(codes) - 1) * numel(S);
        end
        M.seconds = toc(timer);
        if ~isempty(o.folder)
            gbd.accept.write(o.folder, M, o.lang);
        end
    end
end
end

% ---------------------------------------------------------------- one step

function [r, C] = oneStep(S, k, C, before, cancelled)
% Step k of the table S with the context C, after the results before; C with its value.
s = S(k);
r = struct('step', s.id, 'state', 'skipped', 'reason_tr', '', 'reason_en', '', 'seconds', 0, ...
    'cause', '', 'where', '', 'items', gbd.accept.item(), 'files', {{}});
if cancelled
    r = why(r, 'cancelled', 'accept_why_cancelled');
    return
elseif ~isa(s.run, 'function_handle') || ~all(cellfun(@exists, s.uses))
    r = why(r, 'absent', 'accept_why_absent');
    return
end
for n = s.needs
    if ~isfield(C.got, fieldOf(n{1}))
        j = find(strcmp({S.id}, n{1}), 1);
        r = why(r, 'needs', 'accept_why_needs', {S(j).title_tr, S(j).title_en});
        if ~strcmp(before(j).state, 'skipped')
            r.state = 'not_evaluated';
        end
        return
    end
end
t = tic;
try
    out = checked(s.run(C));
    for f = {'state', 'reason_tr', 'reason_en', 'items', 'files'}
        r.(f{1}) = out.(f{1});
    end
    if ~isempty(out.value)
        C.got.(fieldOf(s.id)) = out.value;
    end
catch err
    r.state = 'error';
    text = strtrim(regexprep(err.message, '\s+', ' '));
    if isempty(text)
        text = err.identifier;
    end
    both = gbd.calc.shared.say('accept_why_error', text);
    [r.reason_tr, r.reason_en] = deal(both{:});
    r.where = placeOf(err);
end
r.seconds = toc(t);
end

function r = why(r, cause, key, varargin)
r.cause = cause;
both = gbd.calc.shared.say(key, varargin{:});
[r.reason_tr, r.reason_en] = deal(both{:});
end

function out = checked(out)
% The outcome of a step, once it keeps its contract: a known state, and in both languages a
% reason for any but 'ok', for its entries too.
judge(out, '');
for k = 1:numel(out.items)
    judge(out.items(k), out.items(k).label_en);
end
end

function judge(x, label)
if ~any(strcmp(x.state, gbd.accept.states()))
    error('gbd:accept:outcome', 'Unknown state ''%s'' %s', char(x.state), label);
elseif ~strcmp(x.state, 'ok') && (isempty(strtrim(x.reason_tr)) || isempty(strtrim(x.reason_en)))
    error('gbd:accept:outcome', 'No reason given for the state ''%s'' %s', x.state, label);
end
end

function p = placeOf(err)
% The function of the app and the line an error came from; '' when it is not known.
p = '';
for s = reshape(err.stack, 1, [])
    if contains(s.file, [filesep '+gbd' filesep]) || contains(s.file, [filesep 'legacy' filesep])
        file = extractAfter(s.file, max([strfind(s.file, [filesep '+gbd']), strfind(s.file, [filesep 'legacy'])]));
        p = sprintf('%s:%d', strrep(file, filesep, '/'), s.line);
        return
    end
end
end

function tf = exists(h)
% Whether the app has the function of the handle h.
tf = ~isempty(which(func2str(h)));
end

function f = fieldOf(id)
% The field of C.got with the value of step id.
f = strrep(id, '.', '_');
end

% ---------------------------------------------------------------- the inputs

function s = inputsStep()
title = gbd.calc.shared.say('accept_step_inputs');
s = struct('id', 'inputs', 'title_tr', title{1}, 'title_en', title{2}, 'needs', {{}}, 'uses', {{}}, ...
    'run', @inputsOutcome);
end

function r = inputsOutcome(C)
% What is missing or contradicts itself in the inputs; the value true when a design can start.
if ~isempty(C.failure)
    rethrow(C.failure);
end
if ~isempty(C.missing)
    names = @(lang) strjoin({C.missing.(['label_' lang])}, ', ');
    items = arrayfun(@(m) gbd.accept.item({m.label_tr, m.label_en}, 'not_evaluated', ...
        reasonOf({m.why_tr, m.why_en})), C.missing);
    r = gbd.accept.outcome(items, gbd.calc.shared.say('accept_why_missing', {names('tr'), names('en')}));
    return
end
X = C.reg.conflicts();
if ~isempty(X)
    defs = gbd.params.definitions();
    items = gbd.accept.item();
    for c = X
        d = defs(strcmp({defs.id}, c.id));
        items(end + 1) = gbd.accept.item({d.label_tr, d.label_en}, 'finding', ...
            {gbd.ui.readableText(c.msg_tr, 'tr'), gbd.ui.readableText(c.msg_en, 'en')}); %#ok<AGROW>
    end
    r = gbd.accept.outcome(items);
    return
end
r = gbd.accept.outcome('ok', [], true);
end

function why = reasonOf(why)
% The reason of a missing input that has none of its own.
if any(cellfun(@isempty, why))
    why = gbd.calc.shared.say('accept_missing_input');
end
end

function [reg, missing, failure] = inputs(inputsOf, engine)
% The inputs of engine; an error of reading them is kept for the step 'inputs'.
failure = [];
try
    [reg, missing] = inputsOf(engine);
catch err
    [reg, failure] = deal([], err);
    missing = reshape(struct('id', {}, 'label_tr', {}, 'label_en', {}, 'why_tr', {}, 'why_en', {}), 1, 0);
end
end

function reg = designInputs(reg, code)
% A copy of the inputs, for the forced architecture code when there is one.
if isempty(reg) || ~isa(reg, 'gbd.params.Registry')
    return
end
reg = copy(reg);
if ~isempty(code)
    reg.set('axis_layout', 'any');
    reg.set('prop_rotation', 'any');
    reg.set('architecture', code);
end
end

function codes = fitting(reg)
% The architectures whose ratio window holds the ratio of the inputs.
S = reg.toStruct();
[S.architecture, S.axis_layout, S.prop_rotation] = deal('auto', 'any', 'any');
V = gbd.arch.screen(S, gbd.arch.catalog());
codes = {V([V.pass]).code};
end

% ---------------------------------------------------------------- the options

function o = options(opts)
o = struct('architectures', 'shown', 'folder', '', 'lang', 'tr', 'Progress', [], 'Steps', [], ...
    'InputsOf', @(engine) gbd.accept.inputsOf(engine));
for f = reshape(fieldnames(opts), 1, [])
    if ~isfield(o, f{1})
        error('gbd:accept:opts', 'Unknown option: %s.', f{1});
    end
    o.(f{1}) = opts.(f{1});
end
o.folder = char(o.folder);
if ~any(strcmp(o.architectures, {'shown', 'all'}))
    error('gbd:accept:opts', 'architectures must be ''shown'' or ''all''.');
elseif ~any(strcmp(o.lang, {'tr', 'en'}))
    error('gbd:accept:opts', 'lang must be ''tr'' or ''en''.');
end
if isempty(o.Steps)
    o.Steps = gbd.accept.steps();
end
o.Steps = reshape(o.Steps, 1, []);
end

function checkNeeds(S)
% Every step needs only steps that stand before it.
for k = 1:numel(S)
    wrong = setdiff(S(k).needs, {S(1:k - 1).id});
    if ~isempty(wrong)
        error('gbd:accept:steps', 'Step %s needs %s, which does not stand before it.', S(k).id, wrong{1});
    end
end
end

function makeFolder(folder)
if ~isfolder(folder)
    mkdir(folder);
end
end

function dropFolder(folder)
if isfolder(folder)
    [~] = rmdir(folder, 's');
end
end
