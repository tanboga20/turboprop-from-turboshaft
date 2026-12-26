function tf = isCurrent(R, res)
%ISCURRENT Whether a sensitivity result belongs to a design result.
%   tf = gbd.sens.isCurrent(R, res) is true when R (gbd.sens.run) was made from the inputs
%   and for the architecture of res (gbd.run), which has a design; false for an empty one.

tf = isstruct(R) && isstruct(res) && ~isempty(R.base) && res.ok && strcmp(R.arch, res.arch) ...
    && isequaln(R.params, res.params);
end
