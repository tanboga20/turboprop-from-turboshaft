function [ok, value, why] = lasts(r, value, quick)
%LASTS Whether the teeth and the planet bearings of a design hold at the temperatures it runs at.
%   [ok, value, why] = gbd.size.lasts(r, value, quick) for a design r as gbd.run or gbd.goal.asResult
%   gives it. It has the form of a check of gbd.goal.search: value comes back as it came, and why is [] or
%   a struct with cause, value and limit of the first that does not hold: 'case_depth' or 'scuffing'
%   (gbd.size.toothFault), or 'planet_life', the life a planet bearing reaches and the one asked for [h].
%   The clearances of the bearings and the oil they get are set first (gbd.size.withRunning): only what
%   they cannot cure counts. The bearings of the shafts are not judged: a larger one from
%   the catalogue does where one is too short-lived.
%   A design that comes with its temperatures (gbd.size.withRunning) is judged by these.
%   With quick true only what fails at every temperature is asked, which takes less time.

why = gbd.size.toothFault(r, quick);
if isempty(why) && ~quick
    warm = r;
    known = isfield(r.R, 'sized') && isfield(r.R.sized, 'running') && ~isempty(r.R.sized.running);
    if ~known                               % one calculation of the temperatures, before any change of oil
        warm.R.sized.running = gbd.size.running(r);
    end
    why = planetFault(warm);
    if ~isempty(why) && ~known              % with all that oil and clearance can do
        why = planetFault(gbd.size.withRunning(r));
    end
end
ok = isempty(why);
end
