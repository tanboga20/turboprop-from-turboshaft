function low = lightest(res, opt)
%LIGHTEST The lightest design found for the inputs of a run.
%   low = gbd.goal.lightest(res)
%   low = gbd.goal.lightest(res, opt)
%   low = gbd.goal.lightest(res, 'run')
%
%   res is the result of an ordinary gbd.run. When the inputs leave the face width ratio to
%   the app, that run tried every width and module itself: low is the design of res. It
%   compares the designs with the shafts they are built with and sizes only the nearest ones
%   (gbd.arch.select), so another one may be a little lighter once sized. With a ratio fixed by the user (face_width_ratio) the run takes in
%   each stage only the smallest module that holds; then every module of the series is tried here with that ratio, in the same
%   architectures and with the same checks, so the design is never the heavier one. Every goal
%   is compared with it (gbd.goal.search, option reference). opt has the fields budget,
%   Progress and Stop of gbd.goal.search. The result is kept for the session while the inputs
%   stay the same. 'run' gives the design of res itself, without a search.
%   low has the fields
%     r        the design in the form of a run result (gbd.goal.asResult)
%     choice   the design as a choice for gbd.run (gbd.arch.choice)
%     stage    its stages: 1xS struct with mn, psi and KHb
%     proven   true when the search has shown that no design of the space is lighter; false for
%              a design of the ordinary run

persistent kept
if isempty(kept)
    kept = struct('S', {}, 'best', {}, 'codes', {}, 'low', {});
end
choice = gbd.arch.choice(res, res.R.best, 'mass');
[~, free] = gbd.arch.stage.widths(res.params);
low = struct('r', res, 'choice', choice, 'stage', choice.stage, 'proven', false);
if free                                     % the ordinary run searched every width itself
    return
end
if nargin < 2
    opt = struct();
elseif ischar(opt)
    return
end
S = designInputs(res.params);
codes = {res.arch};
if ~isempty(res.candidates)
    codes = {res.candidates.status};
end
for k = 1:numel(kept)
    if isequaln(kept(k).S, S) && isequaln(kept(k).best, res.R.best) && isequal(kept(k).codes, codes)
        low = kept(k).low;
        return
    end
end
opt.steps = [];
opt.others = false;
opt.reference = low;
F = gbd.goal.search(res, gbd.goal.spec(struct(), 'goal', 'mass', 'mass_pct', 0), opt);
if ~isempty(F.designs) && ~F.designs(1).is_reference
    d = F.designs(1);
    [d.choice.why_tr, d.choice.why_en] = deal('');
    low = struct('r', gbd.goal.asResult(res.params, d.arch, d.in, d.L, d.stage), 'choice', d.choice, 'stage', d.stage, ...
        'proven', false);
end
low.proven = F.proven;
if F.proven
    kept(end + 1) = struct('S', S, 'best', res.R.best, 'codes', {codes}, 'low', low);
    kept = kept(max(1, end - 7):end);
end
end

function S = designInputs(S)
% The inputs without those of the goal, which do not change the lightest design.
f = fieldnames(S);
S = rmfield(S, f(startsWith(f, 'goal_') | strcmp(f, 'objective')));
end
