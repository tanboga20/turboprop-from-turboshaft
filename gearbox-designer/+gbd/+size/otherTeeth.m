function [res, fault] = otherTeeth(res, progress, options, least)
%OTHERTEETH The lightest design whose teeth hold, in place of one whose teeth do not.
%   res = gbd.size.otherTeeth(res) for a gbd.run result comes back as it is when its teeth hold
%   (gbd.size.toothFault). Where they do not, the designs of every arrangement the run searched are
%   opened with every module and every face width (gbd.goal.search), the lightest first, and one counts
%   only when its teeth hold and its planet bearings last at the temperatures it runs at, which
%   its teeth fix as well (gbd.size.planetLives). The design found is run as a chosen one (gbd.run, 'Choice'), so that
%   the project keeps it; res.goal is the search, whose log names the designs left out and why.
%   res.R.sized.teeth then has
%     cause, value, limit   what the teeth of the first design did not withstand
%     from, to              its teeth and those of the design taken: arch, teeth and stage as
%                           gbd.arch.choice has them, and mass [kg]
%     proven                false when the search ran out of time: a lighter one may exist
%   fault is what the teeth do not withstand (gbd.size.toothFault), [] when they hold or when nothing was asked.
%   options is a cell of further options for the run of the design found, {} for none.
%   least is there when the design has been settled: what its shafts and planet bearings needed for
%   that (the option 'LeastBore' of gbd.run). The lives of its planet bearings then count too, with
%   the cause 'planet_life', and the search takes these needs for the designs of this arrangement.
%   A design the user chose, one found for another goal or under conditions, and one in whose
%   place the search finds none keeps its teeth: the check of the design says what they miss.

BUDGET = 120;                               % s, as the search for a goal has
fault = [];
if nargin < 3
    options = {};
end
if ~isempty(res.choice)
    return
end
q = gbd.goal.spec(res.params);
if ~strcmp(q.goal, 'mass') || ~all(isnan([q.eta_min, q.life_min, q.D_max, q.L_max]))
    return
end
fault = gbd.size.toothFault(gbd.calc.shared.oneDesign(res));
if isempty(fault) && nargin > 3
    fault = planetFault(gbd.calc.shared.oneDesign(res));
end
if isempty(fault)
    return
end
q.mass_pct = Inf;
if nargin < 2 || isempty(progress)
    progress = @(varargin) [];
end
known = res;
if nargin > 3 && isfield(least, 'planets')
    known.params.least_bore = struct('arch', least.arch, 'planets', least.planets);
end
F = gbd.goal.search(known, q, struct('budget', BUDGET, 'steps', [], 'others', false, 'skip', {{'cost'}}, 'Progress', @(varargin) progress('size_teeth', NaN, NaN), ...
    'fast', @(r, value) holds(r, value, true), 'final', @(r, value) holds(r, value, false)));
if isempty(F.designs)
    return
end
r = toldRun(res.params, [{'Choice', F.designs(1).choice, 'Known', res.candidates}, options], progress);
if ~r.ok || ~isempty(gbd.size.toothFault(r))
    return
end
r = inPlaceOf(r, res);
r.goal = F;
r.R.sized.teeth = struct('cause', fault.cause, 'value', fault.value, 'limit', fault.limit, ...
    'from', of(gbd.arch.choice(res, res.R.best, 'mass'), res), 'to', of(r.choice, r), 'proven', F.proven);
res = r;
end

function [ok, value, why] = holds(r, value, quick)
why = gbd.size.toothFault(r, quick);
if isempty(why) && ~quick
    warm = r;                               % one calculation of the temperatures, before any change of oil
    warm.R.sized.running = gbd.size.running(r);
    why = planetFault(warm);
    if ~isempty(why)                        % with all that oil and clearance can do
        why = planetFault(gbd.size.withRunning(r));
    end
end
ok = isempty(why);
end

function t = of(choice, r)
t = struct('arch', choice.arch, 'teeth', choice.teeth, 'stage', choice.stage, 'mass', gbd.arch.massOf(r.R.best));
end
