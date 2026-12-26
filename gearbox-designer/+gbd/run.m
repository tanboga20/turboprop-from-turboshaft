function res = run(src, varargin)
%RUN Top-level run of the preliminary design: parameters in, designs and their trace out.
%   res = gbd.run(src)
%   res = gbd.run(src, 'Catalog', C, 'Progress', f)
%   res = gbd.run(src, 'Choice', ch)
%
%   src is either a gbd.params.Registry (the UI path; conflicts, completeness of steps
%   1-3 and the revision come from it, and it is not modified) or a struct holding
%   parameter values under their ids (the script path; a registry is built from
%   gbd.params.definitions(), every non-derived field is set with the source 'betik',
%   derived fields are ignored as they are recomputed, and the revision is that
%   registry's). A field of an input the parameter model no longer has (aircraft_type,
%   m_max_kg, in saved runs and scripts of earlier versions) is dropped without a word;
%   any other unknown field stops the run. A struct without the inputs of the engine's own
%   data (mission_mode) gets them as gbd.lib.ownValues gives them; what it holds stays.
%   Options:
%     'Catalog'   the architectures the run screens and searches (gbd.arch.catalog by
%                 default; the tests give stand-ins)
%     'Progress'  a function f(code, k, K), called before the run of each candidate: the
%                 k-th of the K architectures that passed the screening (gbd.arch.eachOne). While it searches
%                 every face width of the architecture M1 it calls f('width_M1', n, NaN)
%                 about twice a second, n the designs calculated so far, and before it
%                 weighs a design f('weigh_M1', n, NaN), n the designs weighed so far
%                 (gbd.ui.progressText has the words). The run does not guard it: an
%                 error it raises stops the run as any unexpected error does (below),
%                 which lets a caller stop a long run
%     'Choice'    a chosen design (gbd.arch.choice): the run then does not search. It
%                 builds that design with the same code and describes it with the same
%                 entries, so every page, drawing and report reads it as it reads the
%                 lightest design of a search. When an input changed since the choice was
%                 made (gbd.arch.readChoice), the choice is out of date: the run is the
%                 ordinary one and says so in res.stale
%     'LeastBore' the least diameters of shafts that gbd.size.settle found for the running
%                 temperatures of the design: struct with arch and per shaft [d_o life asked];
%                 with span [mm] also the least distance between the bearings of the
%                 propeller shaft and the one before; with sump [mm] how much wider the
%                 housing is, so that its oil runs off (gbd.cad.oil.sumpRoom)
%     'Known'     res.candidates of a run with the same inputs: LeastBore changes one
%                 architecture only, so the others are taken from there and not run again,
%                 unless the complete proof is asked for and theirs ends below the new mass
%     'Keep'      a design that keeps its teeth while its shafts, bearings and materials are sized
%                 again: struct with arch, choice (gbd.arch.choice; [] searches this arrangement
%                 alone), candidates (res.candidates of the run whose search found it) and same,
%                 whether that search got the same numbers from its materials. The other
%                 arrangements are taken from candidates. Where same is false, their lightest
%                 designs are built again with the materials of this run. The arrangement kept is
%                 shown whatever its place, and the goal is not searched. gbd.size.settle gives it
%     'Seen'      what an earlier design showed of its materials (gbd.mat.review): the app then
%                 chooses with it (gbd.mat.choose). gbd.size.settle gives it
%     'Grades'    the grades of a design that is built again (gbd.size.written), a struct by part: the
%                 app takes them for its own choice (gbd.mat.choose). gbd.size.rebuild gives it
%     'SearchGoal' false leaves out the search for the goal the inputs ask for: the run shows the
%                 lightest design and goal stays []. gbd.size.rebuild asks for it where that search
%                 is known to have found nothing better (gbd.size.written)
%     'OwnSizes'  false leaves the shafts of the selected design as thin as their strength allows, as
%                 the search compares them (true: gbd.size.apply)
%     'Stop'      f(), true when the user wants no more: the search for a goal then ends with
%                 the best design found so far (gbd.goal.search, opt.Stop). The search for
%                 the lightest design before it is not stopped
%     'Limits'    the user's own limits of the full check (gbd.audit.limits), by which the
%                 designs for a goal are checked before one is shown (gbd.goal.quickCheck)
%
%   The input architecture makes the run automatic ('auto': every architecture of the
%   catalog that passes the screening is searched, the best is shown) or forced (a code:
%   that architecture only). The run, in this order:
%     1. the inputs, as checked before any architecture (below); a run that stops here
%        has no trace;
%     2. the entries every run starts with, derived.torque, derived.ratio and
%        derived.tip, after derived.flat when the power the aircraft needs or a flat
%        rating is given (gbd.arch.sharedEntries on gbd.arch.baseInputs); a failed
%        check stops the run, the message naming the check (gbd.trace.checkMessage);
%        once the run shows an architecture (forced, or the first of the ranking), the
%        part 'next' of derived.torque names its stage entries (sharedEntries 'stages')
%        and, when its teeth.rules counts pairs of tooth sets (n_pairs), derived.ratio
%        counts them too (sharedEntries 'pairs');
%     3. the screening, entry arch.screen (gbd.arch.screen); the run stops when the
%        forced architecture does not pass, or in an automatic run when none does, with a
%        message that names the architecture or each of them with its reason, a line
%        "- <code>: <reason>" each (the ratios it gives, its axis or direction of rotation);
%     4. each architecture that passed runs with a recorder of its own,
%        [R, ok, msg, msg_en] = C(k).run(S, rec) (the architecture run of
%        gbd.arch.catalog). While the inputs leave the face width ratio to the app, every
%        module and ratio is searched first (gbd.goal.everyWidth) and the run describes
%        the lightest design. A run that is not ok or raises an error drops out: its
%        message, or the text of the error, is its reason. So does a run whose selected
%        design lacks a field of the design key (mass, ratio, ratio_err, hunt, v, v_max,
%        offset), by which the designs are ranked: its reason names the field;
%     5. an automatic run ranks the candidates whose run gave a design (gbd.arch.rank,
%        entry arch.select) and shows the first; when none is left the run is not ok and
%        its message is "Hiçbir düzende geçerli bir tasarım bulunamadı:" with a line
%        "- <code>: <reason>" for each candidate. A forced run shows its architecture,
%        and its message is the architecture's own when it gave no design.
%
%   res is a struct with the fields
%     ok          true when an architecture gave a design and every check of the trace
%                 shown passed
%     message     Turkish text of why it did not run or did not pass; '' when ok
%     message_en  the same in English, with the same numbers in the English format
%     params      struct of every parameter value, derived ones included
%     sources     struct of the source of every value of params (Registry.source:
%                 'kullanıcı', 'varsayılan', a library text, 'betik' for a struct src,
%                 'hesap' for a derived value, '' for a blank input); struct() when the
%                 values are not known
%     R           result of the shown architecture (the architecture result of
%                 gbd.arch.catalog); [] unless ok
%     trace       calculation trace entries (gbd.trace.Recorder entries): the shared
%                 entries, arch.screen, the entries of the shown architecture and, in an
%                 automatic run, arch.select, as far as the run went; the empty entry array
%                 when it stopped at its inputs
%     revision    revision of the registry the values came from
%     arch        code of the shown architecture: the forced one once it has run, the
%                 first of the ranking in an automatic run; '' when none is shown
%     mode        'auto' or 'forced', from the input architecture; 'chosen' when the run shows
%                 a chosen design; '' when it is not known
%     candidates  1xK struct, one per architecture of the catalog in its order, once the
%                 screening has run (1x0 before), with the fields
%                   code       architecture code
%                   status     'screened' (removed by the screening), 'not_requested'
%                              (another architecture is forced), 'failed' (its run gave
%                              no design or raised an error), 'ranked' (its run gave a
%                              design: the forced one, or ranked by gbd.arch.rank) or
%                              'not_run' (an unexpected error stopped the run before it
%                              ran)
%                   reason_tr, reason_en   why it is screened out, not requested,
%                              failed or not run, in each language; '' when ranked
%                   mass       mass of its selected design by its drawn parts
%                              (gbd.arch.massOf(R.best)) [kg]; NaN
%                              without a design
%                   rank       its place, 1 the shown one; NaN when not ranked
%                   R          its result; [] without a design
%                   trace      its own trace entries (also those of the shown candidate
%                              in res.trace)
%     catalog     the catalog of the run
%     choice      the chosen design the run shows (gbd.arch.readChoice); [] when it shows
%                 the design of its own search
%     detail      the measures of the details of the chosen design (choice.detail); struct()
%                 for those every design starts with
%     stale       [] or, when the choice given is out of date, a struct with choice, that
%                 choice, and inputs, the ids of the inputs that changed (cellstr)
%     goal        [] for the ordinary run. When the input objective asks for another goal
%                 than the lightest design, or a condition is given (gbd.goal.spec), the
%                 result of gbd.goal.search: the lightest design of every module and face
%                 width (gbd.goal.lightest) is its reference, and the run shows its best design, with choice and mode as for
%                 a chosen one. Without a design that keeps the conditions the run is not
%                 ok, and its message says which condition the nearest one breaks
%     near        the designs of the search that are practically as light as its lightest one
%                 (gbd.goal.near); [] for a chosen design, whose run searches nothing
%     materials   the material of each main part, why it was taken and why the others were not
%                 (gbd.mat.choose); struct() when the run stopped before them
%   With a choice the architectures not chosen are 'not_requested' among the candidates.
%   The run never throws for bad input. Before any architecture it stops with ok = false,
%   in this order, for: bad options, a src that is neither a registry nor a struct,
%   unknown fields of a struct, a value a registry refuses, conflicts between parameters,
%   a blank required input of steps 1-3 or data a run needs that is missing (Registry
%   missing), which the message names with what it is for and where one finds it. Any unexpected error gives ok = false with its
%   text in the message ("Beklenmeyen hata: ...") and the trace so far; the candidates
%   that had not run by then are 'not_run', those that ran keep their status (a ranked
%   one without its rank, as the ranking did not run).

rec = gbd.trace.Recorder();
res = struct('ok', false, 'message', '', 'message_en', '', 'params', struct(), ...
    'sources', struct(), 'R', [], 'trace', rec.entries(), 'revision', 0, 'arch', '', ...
    'mode', '', 'candidates', noCandidates(), 'catalog', [], 'choice', [], 'detail', struct(), 'stale', [], ...
    'goal', [], 'near', [], 'materials', struct());
try
    [C, progress, choice, stop, least, own, known, limits, seen, grades, goals, keep] = options(varargin{:});
    res.catalog = C;
    [reg, tr, en] = toRegistry(src);
    if isempty(reg)
        [res.message, res.message_en] = deal(tr, en);
        return
    end
    res.params = reg.toStruct();
    res.sources = sourcesOf(reg, res.params);
    res.revision = reg.revision();
    res.mode = modeOf(res.params.architecture);
    [tr, en] = inputProblem(reg);
    if ~isempty(tr)
        [res.message, res.message_en] = deal(tr, en);
        return
    end
    S = res.params;
    [choice, changed] = gbd.arch.readChoice(choice, S);
    if ~isempty(changed)                    % made with other inputs: search as without it
        res.stale = struct('choice', choice, 'inputs', {changed});
        choice = [];
    end
    if ~isempty(least)
        S.least_bore = least;               % read by gbd.size.shafts; no input of the design
    end
    if ~isempty(seen)
        S.mat_seen = seen;                  % read by gbd.mat.choose
    end
    if ~isempty(grades)
        S.mat_held = grades;                % read by gbd.mat.choose
    end
    if ~own
        S.own_sizes = false;                % read by gbd.size.apply
    end

    [held, push] = gbd.agb.heldByBox(res);
    if held
        S.overhang_from = 'agb';            % gbd.arch.baseInputs: the propeller's own part is not in it
        S.box_push = push;                  % read by gbd.size.shafts: the box bends the propeller shaft too
    end

    % the entries every run starts with
    [in, res.materials] = gbd.arch.baseInputs(gbd.calc.shared.Reads.of(S));
    T = gbd.calc.shared.Reads.of(S);        % S for the candidates: writes down what they read of it
    for e = gbd.arch.entries.ownEntries(gbd.arch.sharedEntries(S, in), S, in)
        rec.add(e);
        if ~all([e.checks.pass])
            res.trace = rec.entries();
            [res.message, res.message_en] = gbd.trace.checkMessage(e);
            return
        end
    end

    % the screening
    [V, e] = gbd.arch.screen(S, C);
    rec.add(gbd.arch.entries.ownEntries(e, S, in));
    res.trace = rec.entries();
    res.candidates = screened(V);
    if ~all([e.checks.pass])
        [res.message, res.message_en] = screenMessage(V, S.architecture, strcmp(res.mode, 'auto'));
        return
    end

    % a chosen design: built and described, not searched
    if ~isempty(choice)
        res = showChoice(res, rec, C, V, S, T, in, choice, progress);
        return
    end

    % the run of each candidate
    head = rec.entries();
    run_k = find([V.pass]);
    done = false(1, numel(V));
    if isempty(keep)
        [res.candidates, done] = nextToEachOther(C, S, T, in, res.candidates, run_k, known, least, progress);
    end
    for j = 1:numel(run_k)
        k = run_k(j);
        if done(k)
            continue
        end
        if ~isempty(keep)
            res.candidates(k) = keptCandidate(C(k), S, T, in, res.candidates(k), progress, keep, res.candidates(run_k(1:j - 1)));
            continue
        end
        same = isKnown(known, C(k).code, least);
        before = res.candidates(run_k(1:j - 1));
        if any(same) && ~toProve(known(same), before, S)
            res.candidates(k) = known(same);
            res.candidates(k).rank = NaN;
            if isfield(in, 'mat') && isstruct(res.candidates(k).R) && isfield(res.candidates(k).R, 'in')
                res.candidates(k).R.in.mat = in.mat;    % another steel with the same numbers (gbd.size.settle)
            end
            continue
        end
        if ~isempty(progress)
            progress(C(k).code, j, numel(run_k));
        end
        res.candidates(k) = remembered(C(k), T, in, res.candidates(k), progress, proofFrom(before, S));
    end

    if strcmp(res.mode, 'forced')
        k = run_k(1);
        c = res.candidates(k);
        res = show(res, rec, c, []);
        res.near = gbd.goal.near(gbd.goal.near(res.candidates, res.params), res);
        if strcmp(c.status, 'ranked')
            res.candidates(k).rank = 1;
        else
            [res.message, res.message_en] = deal(c.reason_tr, c.reason_en);
        end
        if goals
            res = forGoal(res, head, C, V, S, T, in, progress, stop, limits);
        end
        return
    end

    % the ranking of an automatic run
    [order, e] = gbd.arch.rank(res.candidates, S);
    e = gbd.arch.entries.ownEntries(e, S, in);
    for j = 1:numel(order)
        res.candidates(order(j)).rank = j;
    end
    if isempty(order)
        rec.add(e);
        res.trace = rec.entries();
        [res.message, res.message_en] = candidateLines('Hiçbir düzende geçerli bir tasarım bulunamadı:', ...
            'No valid design was found in any arrangement:', res.candidates);
        return
    end
    first = order(1);
    if ~isempty(keep)
        first = find(strcmp({res.candidates.code}, keep.arch), 1);
        if ~any(first == order)
            rec.add(e);
            res.trace = rec.entries();
            [res.message, res.message_en] = deal(res.candidates(first).reason_tr, res.candidates(first).reason_en);
            return
        end
        goals = false;
    end
    res = show(res, rec, res.candidates(first), e);
    res.near = gbd.goal.near(gbd.goal.near(res.candidates, res.params), res);
    if goals
        res = forGoal(res, head, C, V, S, T, in, progress, stop, limits);
    end
catch err
    res.ok = false;
    res.R = [];
    res.arch = '';
    res.trace = rec.entries();
    res.message = ['Beklenmeyen hata: ' err.message];
    res.message_en = ['Unexpected error: ' err.message];
    for k = find(cellfun(@isempty, {res.candidates.status}))
        res.candidates(k).status = 'not_run';
        res.candidates(k).reason_tr = 'Hesap, sıra bu düzene gelmeden beklenmeyen bir hatayla durdu.';
        res.candidates(k).reason_en = ['The calculation stopped with an unexpected error before it reached ' ...
            'this arrangement.'];
    end
end
end

% ---------------------------------------------------------------- the run

function [C, progress, choice, stop, least, own, known, limits, seen, grades, goals, keep] = options(varargin)
% The options of the run: the catalog (gbd.arch.catalog by default), the progress
% function and the chosen design ([] for none). The candidates of an earlier run (known, keep) are taken
% out first: the parser takes most of a second for a list of thousands of designs.
[known, varargin] = takenOut(varargin, 'Known');
[keep, varargin] = takenOut(varargin, 'Keep');
p = inputParser;
p.FunctionName = 'gbd.run';
p.addParameter('Catalog', []);
p.addParameter('Progress', []);
p.addParameter('Choice', []);
p.addParameter('Stop', []);
p.addParameter('Limits', struct());
p.addParameter('LeastBore', []);
p.addParameter('OwnSizes', true);
p.addParameter('Seen', []);
p.addParameter('Grades', []);
p.addParameter('SearchGoal', true);
p.parse(varargin{:});
C = p.Results.Catalog;
if isempty(C)
    C = gbd.arch.catalog();
end
progress = p.Results.Progress;
choice = p.Results.Choice;
stop = p.Results.Stop;
limits = p.Results.Limits;
least = p.Results.LeastBore;
own = p.Results.OwnSizes;
seen = p.Results.Seen;
grades = p.Results.Grades;
goals = p.Results.SearchGoal;
end

function [x, rest] = takenOut(rest, name)
% The value of the option of this name, [] without it, and the other options.
x = [];
at = find(cellfun(@(x) (ischar(x) || isstring(x)) && strcmpi(x, name), rest), 1);
if ~isempty(at)
    x = rest{at + 1};
    rest(at:at + 1) = [];
end
end

function res = forGoal(res, head, C, V, S, T, in, progress, stop, limits)
% The run for the goal the inputs ask for: res itself, the lightest design, when the goal
% is the lightest one without a condition, or when there is no design. Else the designs of
% every module and face width are searched for the goal (gbd.goal.search, res.goal) and the
% best of them is shown as a chosen design is, after the entries head every run starts with.
% A design of the goal keeps what the quick part of the full check asks at its running temperatures
% (gbd.goal.quickCheck). The lightest design, with which they are compared, need not.
q = gbd.goal.spec(S);
if ~res.ok || ~gbd.goal.asked(S)
    return
end
g = gbd.goal.catalog(q.goal);
if ~g.available
    [res.ok, res.R, res.arch] = deal(false, [], '');
    [res.message, res.message_en] = deal(gbd.ui.str('goal_not_available', 'tr'), gbd.ui.str('goal_not_available', 'en'));
    return
end
report = [];
if ~isempty(progress)
    parts = gbd.goal.parts();
    report = @(what, share) progress(['goal_' g.id], find(strcmp(parts, what)), numel(parts));
end
first = [];
if ~isempty(report)
    first = @(what, share) report('open', share);
end
low = gbd.goal.lightest(res, struct('Progress', first, 'Stop', stop));
o = struct();
if isempty(stop) || ~stop()
    [~, o] = gbd.goal.quickCheck(low.r, limits);
end
[o.Progress, o.Stop, o.reference, o.budget] = deal(report, stop, low, gbd.goal.seconds(S));
known = res;
if isempty(stop) || ~stop()
    known.params = gbd.goal.warmSpace(res.params, low.r);
    [S, T] = deal(gbd.goal.warmSpace(S, low.r), gbd.goal.warmSpace(T, low.r));  % the design found is shown with
end                                         % the planet bearings it was found with
F = gbd.goal.search(known, q, o);
if isempty(F.designs)
    [res.ok, res.R, res.arch, res.goal] = deal(false, [], '', F);
    [res.message, res.message_en] = gbd.goal.noDesign(F);
    return
end
if F.designs(1).is_reference && isequaln(F.reference.L, res.R.best)    % res shows the best one already
    res.goal = F;
    return
end
rec = gbd.trace.Recorder();
for e = reshape(head, 1, [])              % entries() is a column
    rec.add(e);
end
res.candidates = screened(V);
res = showChoice(res, rec, C, V, S, T, in, F.designs(1).choice, []);
res.goal = F;
res.near = gbd.goal.near(res.near, res);    % those of the ordinary run, and this one
end

function res = showChoice(res, rec, C, V, S, T, in, choice, progress)
% res showing the chosen design: the run of its architecture alone, which builds it; the
% other architectures that suit the engine are not requested.
k = find(strcmp({C.code}, choice.arch), 1);
if isempty(k) || ~V(k).pass
    v = struct('code', choice.arch, 'reason_tr', 'Uygulamada böyle bir düzen yok.', ...
        'reason_en', 'The app has no such arrangement.');
    if ~isempty(k)
        v = V(k);
    end
    [res.message, res.message_en] = candidateLines('Seçilen tasarımın düzeni bu motora uymuyor:', ...
        'The arrangement of the chosen design does not suit this engine:', v);
    return
end
for j = find([V.pass] & (1:numel(V)) ~= k)
    [res.candidates(j).status, res.candidates(j).reason_tr, res.candidates(j).reason_en] = deal( ...
        'not_requested', gbd.ui.str('goal_other_arrangement', 'tr'), gbd.ui.str('goal_other_arrangement', 'en'));
end
if ~isempty(progress)
    progress(C(k).code, 1, 1);
end
res.candidates(k) = remembered(C(k), T, in, res.candidates(k), [], proofFrom(noCandidates(), S), 'Choice', choice);
c = res.candidates(k);
res = show(res, rec, c, []);
if strcmp(c.status, 'ranked')
    res.candidates(k).rank = 1;
    [res.choice, res.detail, res.mode] = deal(choice, choice.detail, 'chosen');
else
    [res.message, res.message_en] = deal(c.reason_tr, c.reason_en);
end
end

function m = modeOf(architecture)
% 'auto' or 'forced' for the input architecture; '' when it is blank.
architecture = char(architecture);
if isempty(architecture)
    m = '';
elseif strcmp(architecture, 'auto')
    m = 'auto';
else
    m = 'forced';
end
end

function c = noCandidates()
% The candidates of a run that has not screened yet: 1x0 with the fields of a candidate.
c = reshape(struct('code', {}, 'status', {}, 'reason_tr', {}, 'reason_en', {}, 'mass', {}, ...
    'rank', {}, 'R', {}, 'trace', {}), 1, 0);
end

function c = screened(V)
% The candidates after the screening V: those that do not pass with their status and
% reason, the others waiting for their run.
c = noCandidates();
none = gbd.trace.Recorder().entries();
for k = 1:numel(V)
    status = '';
    if ~V(k).forced_ok
        status = 'not_requested';
    elseif ~V(k).pass
        status = 'screened';
    end
    c(k) = struct('code', V(k).code, 'status', status, 'reason_tr', V(k).reason_tr, ...
        'reason_en', V(k).reason_en, 'mass', NaN, 'rank', NaN, 'R', [], ...
        'trace', none);
end
end

function [c, done] = nextToEachOther(C, S, T, in, c, run_k, known, least, progress)
% The candidates c of the architectures run_k of the catalog C that no earlier run knows, done where they got their
% run here. None of them needs another one (gbd.arch.eachOne).
done = false(1, numel(C));
is_known = arrayfun(@(k) any(isKnown(known, C(k).code, least)), run_k);
todo = run_k(~is_known);
if ~gbd.arch.eachOne(C(todo), S)
    return
end
before = noCandidates();
for k = run_k(is_known)
    before(end + 1) = known(isKnown(known, C(k).code, least)); %#ok<AGROW>
end
[~, at] = ismember(todo, run_k);
at = [at; repmat(numel(run_k), size(at))];
from = proofFrom(before, S);
ran = false;
c(todo) = gbd.calc.shared.remember('candidates', {C(todo), T, in, c(todo), from, at}, @run);
done(todo) = true;
if ~ran && ~isempty(progress)               % nothing that was read has changed: they are named all the same
    for k = 1:numel(todo)
        progress(C(todo(k)).code, at(1, k), at(2, k));
    end
end

    function x = run()
        ran = true;
        x = gbd.arch.eachOne(C(todo), T, in, c(todo), progress, from, at);
    end
end

function c = remembered(a, T, in, c, progress, from, varargin)
% The candidate of the architecture a (gbd.arch.candidate). It is calculated again only when something it reads
% of the inputs T has changed (gbd.calc.shared.Reads).
c = gbd.calc.shared.remember(['candidate_' a.code], {a, T, in, c, from, varargin}, ...
    @() gbd.arch.candidate(a, T, in, c, progress, from, varargin{:}));
end

function same = isKnown(known, code, least)
% The candidate of the earlier run that stands for the architecture code here: it had a run
% there, and the least diameters are not for it.
same = false;
if ~isempty(known) && ~isempty(least) && ~strcmp(least.arch, code)
    same = strcmp({known.code}, code) & ismember({known.status}, {'ranked', 'failed'});
end
end

function c = keptCandidate(a, S, T, in, c, progress, keep, before)
% The candidate of the architecture a in a run that keeps an earlier search (the option 'Keep'). The
% arrangement shown builds the design keep.choice again with the inputs S, or searches alone when there is
% none. Another one stays as it was found. When its materials get other numbers (keep.same false), its
% design is built again too. One without a design stays without one.
was = keep.candidates(strcmp({keep.candidates.code}, a.code));
if isempty(was) || ~any(strcmp(was.status, {'ranked', 'failed'}))
    return
end
shown = strcmp(a.code, keep.arch);
if shown && isempty(keep.choice)
    from = proofFrom(before, S);
    if ~gbd.arch.select.complete(S)
        from.work = min(from.work, 5);      % the settling needs the design more than its bound: a choice of the app
    end
    c = remembered(a, T, in, c, progress, from);
    return
end
if strcmp(was.status, 'failed') || ~shown && keep.same || ~isfield(was.R.in, 'variants')
    c = was;
    c.rank = NaN;
    if isfield(in, 'mat') && isstruct(c.R) && isfield(c.R, 'in') && keep.same
        c.R.in.mat = in.mat;                % another steel with the same numbers (gbd.size.settle)
    end
    return
end
choice = gbd.arch.readChoice(keep.choice);
if ~shown
    choice = gbd.arch.choice(struct('arch', a.code, 'params', S, 'R', was.R), was.R.best, 'mass');
end
choice.inputs = struct();                   % no arrangement reads them: without them only T tells what is read
new = remembered(a, T, in, c, progress, proofFrom(before, S), 'Choice', choice, 'Keep', was.R);
if strcmp(new.status, 'ranked')
    new.trace = searchSteps(new.trace, was, new.mass);
elseif ~shown                               % with the materials of the shown design it does not hold
    new = was;
    new.rank = NaN;
end
c = new;
end

function E = searchSteps(E, was, kg)
% The steps E of a kept design with those of its search: the tooth-count rules and the selection, both from
% the candidate was. The selection also tells the mass kg that the design has now.
for id = {'teeth.rules', 'select'}
    [j, k] = deal(find(strcmp({E.id}, id{1}), 1), find(strcmp({was.trace.id}, id{1}), 1));
    if ~isempty(j) && ~isempty(k)
        E(j) = was.trace(k);
    end
end
if isempty(j) || isempty(k)
    return
end
for lang = {'tr', 'en'}
    g = ['guide_' lang{1}];
    m = E(j).(g).meaning;
    if isfield(was.R, 'found')              % the sentence of the round before
        m(end) = [];
    end
    E(j).(g).meaning = [m, {sprintf(gbd.ui.str('width_select_settled', lang{1}), gbd.ui.fmtShort(kg, lang{1}))}];
end
end

function tf = toProve(c, before, S)
% Whether the complete proof is asked for and the one of the candidate c of an earlier run is not: the
% lightest design of the candidates before is heavier now than the mass it was compared with.
tf = gbd.arch.select.complete(S) && strcmp(c.status, 'ranked') && isfield(c.R, 'weighed') && ~isempty(c.R.weighed.proof);
if tf
    P = c.R.weighed.proof;
    tf = P.left < min(P.kg, proofFrom(before, S).below) * (1 - 1e-9);
end
end

function from = proofFrom(before, S)
% What the proof of the next arrangement starts from. below is the mass of the lightest design of the
% candidates before [kg], Inf without one, as its proof knows it: before its shafts grew for the working
% temperature (gbd.arch.select.weigher). work is the work that the proof may take, as gbd.goal.search
% counts it: a run has ALL for its proofs, the first one takes FIRST at the most and each one gets LEAST.
% These are choices of the app: the user waits for the proofs. ALL is about 20 s, some 15 to 25 % of a run.
% The complete proof takes the work it needs.
[ALL, FIRST, LEAST] = deal(30, 25, 5);
[kg, spent, n] = deal(min([before.mass, Inf]), 0, 0);
for c = reshape(before, 1, [])
    if strcmp(c.status, 'ranked') && isfield(c.R, 'weighed') && ~isempty(c.R.weighed.proof)
        kg = min(kg, c.R.weighed.proof.kg);
        [spent, n] = deal(spent + c.R.weighed.proof.work, n + 1);
    end
end
work = max(ALL - spent, LEAST);
if n == 0
    work = FIRST;
end
if gbd.arch.select.complete(S)
    work = Inf;
end
from = struct('below', kg, 'work', work);
end

function res = show(res, rec, c, select)
% res showing candidate c: its entries after the screening, then the entry select of
% an automatic run ([] in a forced one). The part 'next' of derived.torque then names
% the stage entries of c by id and title (gbd.arch.sharedEntries 'stages'), and
% derived.ratio counts pairs of tooth sets when the entry teeth.rules of c counts pairs
% (its output n_pairs; gbd.arch.sharedEntries 'pairs').
for e = reshape(c.trace, 1, [])
    rec.add(e);
end
if ~isempty(select)
    rec.add(select);
end
res.trace = rec.entries();
k = find(strcmp({res.trace.id}, 'derived.torque'), 1);
stages = ~cellfun(@isempty, regexp({res.trace.id}, '^stage\d+$', 'once'));
if ~isempty(k)
    res.trace(k) = gbd.arch.sharedEntries('stages', res.trace(k), res.trace(stages));
end
r = find(strcmp({res.trace.id}, 'derived.ratio'), 1);
t = find(strcmp({c.trace.id}, 'teeth.rules'), 1);
if ~isempty(r) && ~isempty(t) && any(strcmp(c.trace(t).outputs.name, 'n_pairs'))
    res.trace(r) = gbd.arch.sharedEntries('pairs', res.trace(r));
end
res.arch = c.code;
res.R = c.R;
res.ok = ~isempty(c.R) && all(arrayfun(@(e) all([e.checks.pass]), res.trace));
end

% ---------------------------------------------------------------- messages

function [tr, en] = screenMessage(V, architecture, auto)
% Why the screening stops the run: in an automatic run every architecture with its
% reason, in a forced one the forced architecture (or that the catalog does not hold it).
if auto
    [tr, en] = candidateLines('Hiçbir düzen bu motora uymuyor:', ...
        'No arrangement suits this engine:', V);
    return
end
v = V(strcmp({V.code}, char(architecture)));
if isempty(v)
    v = struct('code', char(architecture), 'reason_tr', 'Uygulamada böyle bir düzen yok.', ...
        'reason_en', 'The app has no such arrangement.');
end
[tr, en] = candidateLines('Seçilen düzen bu motora uymuyor:', ...
    'The chosen arrangement does not suit this engine:', v(1));
end

function [tr, en] = candidateLines(head_tr, head_en, c)
% A head and one line "- <code>: <reason>" for each element of c with a reason, the code
% written once (gbd.arch.reasonText).
c = c(~cellfun(@isempty, {c.reason_tr}));
tr = strjoin([{head_tr}, arrayfun(@(x) sprintf('- %s: %s', x.code, gbd.arch.reasonText(x, 'tr')), c, ...
    'UniformOutput', false)], newline);
en = strjoin([{head_en}, arrayfun(@(x) sprintf('- %s: %s', x.code, gbd.arch.reasonText(x, 'en')), c, ...
    'UniformOutput', false)], newline);
end

% ---------------------------------------------------------------- the inputs

function [reg, tr, en] = toRegistry(src)
% The registry behind src, or [] with the messages when src cannot give one.
reg = [];
tr = '';
en = '';
if isa(src, 'gbd.params.Registry')
    reg = src;
    return
elseif ~(isstruct(src) && isscalar(src))
    tr = 'Girdi bir gbd.params.Registry ya da tek elemanlı parametre yapısı olmalı.';
    en = 'The input must be a gbd.params.Registry or a scalar struct of parameter values.';
    return
end
[defs, rules] = gbd.params.definitions();
derived = strcmp({defs.kind}, 'derived');
% the inputs of earlier versions that the parameter model no longer has, which saved runs
% and scripts may still carry: dropped, so that they run as before
fields = setdiff(fieldnames(src)', {'aircraft_type', 'm_max_kg', 'm_accessory_kg'}, 'stable');
unknown = setdiff(fields, {defs.id}, 'stable');
if ~isempty(unknown)
    tr = ['Bilinmeyen parametre alanları: ' strjoin(unknown, ', ') '.'];
    en = ['Unknown parameter fields: ' strjoin(unknown, ', ') '.'];
    return
end
candidate = gbd.params.Registry(defs, rules);
inputIds = {defs(~derived).id};
[src, sources] = gbd.lib.ownValues(src, struct());
fields = union(fields, intersect(fieldnames(src)', inputIds), 'stable');
fields = fields(ismember(fields, inputIds));        % derived ones are recomputed
from = repmat({'betik'}, size(fields));
for k = find(isfield(sources, fields))
    from{k} = sources.(fields{k});                  % the engine's own row
end
try
    candidate.setAll(fields, cellfun(@(id) src.(id), fields, 'UniformOutput', false), from);
    reg = candidate;
    return
catch
    % one after the other then, to name the one that is refused
end
for k = 1:numel(fields)
    id = fields{k};
    try
        candidate.set(id, src.(id), from{k});
    catch err
        tr = ['Geçersiz değer (' id '): ' err.message];
        en = ['Invalid value (' id '): ' err.message];
        if strcmp(err.identifier, 'gbd:params:value')    % the registry words it in Turkish
            en = sprintf('Invalid value (%s): expected %s.', id, expected(defs(strcmp({defs.id}, id))));
        end
        return
    end
end
reg = candidate;
end

function s = expected(d)
% What the input of definition d takes, in English, as the registry says it in Turkish
% when it refuses a value (gbd:params:value): from the kind of the definition.
if strcmp(d.type, 'choice')
    s = ['one of the listed choices: ' strjoin(d.choices, ', ')];
elseif d.vector
    s = 'a row of finite real numbers';
else
    s = 'a finite real number';
end
end

function S = sourcesOf(reg, params)
% The source of every value of params, under the same field names.
S = struct();
for f = reshape(fieldnames(params), 1, [])
    S.(f{1}) = reg.source(f{1});
end
end

function [tr, en] = inputProblem(reg)
% Messages when the registry has conflicts, a blank required input or data a run needs
% missing; '' when the inputs are fit for a run. The inputs are named by their labels, and the reasons of the
% registry are written with gbd.ui.readableText, so that no parameter id is shown.
tr = '';
en = '';
C = reg.conflicts();
defs = gbd.params.definitions();
label = @(ids, lang) strjoin(cellfun(@(id) defs(strcmp({defs.id}, id)).(['label_' lang]), ids, ...
    'UniformOutput', false), ', ');
if ~isempty(C)
    lines_tr = cell(1, numel(C));
    lines_en = cell(1, numel(C));
    for k = 1:numel(C)
        lines_tr{k} = ['- ' gbd.ui.readableText(C(k).msg_tr, 'tr')];
        lines_en{k} = ['- ' gbd.ui.readableText(C(k).msg_en, 'en')];
        named = @(line, lang) all(cellfun(@(id) contains(line, label({id}, lang)), C(k).with));
        if ~named(lines_tr{k}, 'tr') || ~named(lines_en{k}, 'en')     % not when the message lists them
            lines_tr{k} = sprintf('%s İlgili girdiler: %s.', lines_tr{k}, label(C(k).with, 'tr'));
            lines_en{k} = sprintf('%s Inputs involved: %s.', lines_en{k}, label(C(k).with, 'en'));
        end
    end
    tr = ['Bazı girdiler çelişiyor, bu yüzden hesap başlamadı:' newline strjoin(lines_tr, newline)];
    en = ['Some inputs are in conflict, so the calculation did not start:' newline strjoin(lines_en, newline)];
    return
end
for k = 1:3
    if reg.stepComplete(k)
        continue
    end
    inStep = defs([defs.step] == k & ~strcmp({defs.kind}, 'derived'));
    blank = {inStep(arrayfun(@(d) isempty(reg.value(d.id)), inStep)).id};
    if isempty(blank) && any([reg.missing().blocks])
        break
    elseif isempty(blank)
        tr = sprintf('Adım %d tamamlanmadı. İzin verilen bir aralık hesaplanamıyor.', k);
        en = sprintf('Step %d is not complete. An allowed range cannot be calculated.', k);
    else
        tr = sprintf('Adım %d tamamlanmadı. Şu girdiler boş: %s.', k, label(blank, 'tr'));
        en = sprintf('Step %d is not complete. These inputs are empty: %s.', k, label(blank, 'en'));
    end
    break
end
M = reg.missing();
M = M([M.blocks]);
if ~isempty(M)
    lines = @(lang) arrayfun(@(m) sprintf('- %s: %s %s', label({m.id}, lang), m.(['why_' lang]), ...
        m.(['where_' lang])), M, 'UniformOutput', false);
    tr = strjoin([{tr}, {gbd.ui.str('input_run_missing', 'tr')}, lines('tr')], newline);
    en = strjoin([{en}, {gbd.ui.str('input_run_missing', 'en')}, lines('en')], newline);
    [tr, en] = deal(strtrim(tr), strtrim(en));
end
end
