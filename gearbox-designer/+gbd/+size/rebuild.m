function res = rebuild(src, choice, w, progress, options, run)
%REBUILD The settled design that a project file or a script holds.
%   res = gbd.size.rebuild(src, choice, w): src are the inputs, a registry or a struct as gbd.run
%   takes them, choice the chosen design (gbd.arch.choice; [] for the lightest of the search) and w what
%   gbd.size.written wrote of the settled design. The design is calculated again by the ordinary code,
%   but with the shaft needs and the materials of w: it is not settled a second time.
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
    needs = {'Grades', w.grades};
    if numel(fieldnames(w.least)) > 1       % beside the arrangement it is for
        needs = [needs, {'LeastBore', w.least}];
    end
    if isfield(w, 'goal')                   % the search for the goal found nothing better: not again
        needs = [needs, {'SearchGoal', false}];
    end
    res = run(src, 'Choice', choice, needs{:}, options{:});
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
