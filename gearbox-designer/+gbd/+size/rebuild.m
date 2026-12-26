function res = rebuild(src, choice, w, progress, options, run)
%REBUILD The settled design that a project file or a script holds.
%   res = gbd.size.rebuild(src, choice, w): src are the inputs, a registry or a struct as gbd.run
%   takes them, choice the chosen design (gbd.arch.choice; [] for the lightest of the search) and w what
%   gbd.size.written wrote of the settled design. The design is calculated again by the ordinary code,
%   but with the shaft needs and the materials of w: it is not settled a second time.
%   The lightest design of a search is found by that search first (w.search), so that the designs beside it
%   are there too. Then its teeth, and those of the other arrangements settled with it (w.others), get the needs
%   and the materials that w holds. Beside a design that the settling took by itself, which is a choice,
%   they are built by their teeth too, without the search. The arrangements that did not hold (w.out) have
%   their reasons again.
%   When an input has changed, or when the app now finds other teeth or another mass (a newer version),
%   w is out of date. The design is then searched and settled as "Hesapla" does.
%   A choice without the texts of its inputs is up to date when w is.
%   progress is the function of gbd.size.settle, options a cell of further options for the runs, and run
%   the function that runs the design (@gbd.run).

if nargin < 4
    progress = [];
end
if nargin < 5
    options = {};
end
if nargin < 6
    run = @gbd.run;
end
S = src;
if isa(src, 'gbd.params.Registry')
    S = src.toStruct();
end
now = gbd.arch.inputTexts(S);
if isstruct(w) && isscalar(w) && all(isfield(w, {'inputs', 'arch', 'teeth', 'stage', 'mass_kg', 'least', 'grades', 'told'})) ...
        && strcmp(w.inputs, gbd.fea.sha256(jsonencode(now)))
    if isstruct(choice)
        choice.inputs = now;
    end
    given = options;
    if isfield(w, 'goal')                   % the search for the goal found nothing better: not again
        given = [{'SearchGoal', false}, options];
    end
    if isempty(choice) && isfield(w, 'search')
        res = ofSearch(src, w, given, run);
    else
        needs = needsOf(w);
        res = run(src, 'Choice', choice, needs{:}, given{:});
        if res.ok && (isfield(w, 'others') || isfield(w, 'out'))
            res = besideChoice(res, src, w, now, given, run);
        end
    end
    if res.ok && gbd.size.isWritten(res, w)
        res = gbd.size.settle(res, progress, options, w);
        return
    end
elseif isstruct(choice) && ~isfield(choice, 'inputs')
    choice.inputs = struct();               % out of date: gbd.run says so and searches
end
res = run(src, 'Choice', choice, options{:});
if res.ok
    res = gbd.size.settle(res, progress, options);
end
end

function o = needsOf(w)
% The materials of w and its needs, where it has some beside the arrangement they are for, as options of
% gbd.run.
o = {'Grades', w.grades};
if numel(fieldnames(w.least)) > 1
    o = [o, {'LeastBore', w.least}];
end
end

function res = ofSearch(src, w, options, run)
% The design of w beside the others of its search: the search, then the design itself and the other
% arrangements that were settled, each with its own needs and materials.
needs = needsOf(w.search);
res = run(src, needs{:}, options{:});
if ~res.ok || ~isfield(w, 'others') && isequal(needs, needsOf(w)) && gbd.size.isWritten(res, w)
    res = withOthers(res, w, @(x) kept(x, true));
    return
end
res = kept(w, isequal(w.search.grades, w.grades));
res = withOthers(res, w, @(x) kept(x, true));

    function r = kept(x, same)
        choice = struct('arch', x.arch, 'teeth', x.teeth, 'stage', x.stage, 'goal', 'mass');
        o = needsOf(x);
        r = run(src, 'Keep', struct('arch', x.arch, 'choice', choice, 'candidates', res.candidates, ...
            'same', same), o{:}, options{:});
    end
end

function res = besideChoice(res, src, w, texts, options, run)
% The chosen design of the run res beside the other arrangements of w, each built by its own teeth. The
% settling took this design in an automatic run: the user chose none.
res = withOthers(res, w, @built);

    function r = built(x)
        o = needsOf(x);
        r = run(src, 'Choice', struct('arch', x.arch, 'teeth', x.teeth, 'stage', x.stage, 'goal', 'mass', ...
            'inputs', texts), o{:}, options{:});
    end
end

function res = withOthers(res, w, built)
% The result res with the other arrangements of w (w.others, w.out) and all of them ranked; built(x) is the
% run that builds x of w.others.
if ~res.ok || ~isfield(w, 'others') && ~isfield(w, 'out')
    return
end
if isfield(w, 'others')
    for x = reshape(w.others, 1, [])
        r = built(x);
        k = strcmp({r.candidates.code}, x.arch) & strcmp({r.candidates.status}, 'ranked');
        if any(k)
            res.candidates(k) = r.candidates(k);
            res.candidates(k).R.sized.holds = res.candidates(k).R.sized.holds && x.holds;
            res.candidates(k).R.sized.least = x.least;
            res.candidates(k).R.sized.grades = x.grades;
        end
    end
end
if isfield(w, 'out')
    for x = reshape(w.out, 1, [])
        k = strcmp({res.candidates.code}, x.arch);
        if any(k)
            [res.candidates(k).status, res.candidates(k).R, res.candidates(k).mass, res.candidates(k).reason_tr, ...
                res.candidates(k).reason_en] = deal('failed', [], NaN, x.reason_tr, x.reason_en);
        end
    end
end
res = rankedAgain(res, 'auto');
end
