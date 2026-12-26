function r = runningOf(res, key)
%RUNNINGOF The clearance class and the heat of one bearing of a design.
%   r = gbd.size.runningOf(res, key) is the element of gbd.size.running for the bearing with
%   this key, this id of its part or this name on the temperature page, from a result that holds it
%   (gbd.size.withRunning); [] without one.

r = [];
if ~isfield(res, 'R') || ~isfield(res.R, 'sized') || ~isfield(res.R.sized, 'running')
    return
end
for x = reshape(res.R.sized.running, 1, [])
    if strcmp(x.key, key) || any(strcmp([x.part, x.at], key))
        r = x;
        return
    end
end
end
