function m = linerMetal(in, id)
%LINERMETAL The metal of the housing as the choice of its liners needs it (gbd.cad.plan.linerSize).
%   m = gbd.cad.plan.linerMetal(in) for the inputs in of the part plan is gbd.mat.physics of the
%   housing with the field T_seat more: in.liner_T, the temperatures at the seats of a hot design
%   (gbd.size.linerHeat), [] for one that is not hotter than the rule.
%   m = gbd.cad.plan.linerMetal(in, id) is the same for another grade of the housing.

if nargin < 2
    m = gbd.mat.physics(in, 'housing');
else
    m = gbd.mat.physics(id);
end
m.T_seat = [];
if isfield(in, 'liner_T')
    m.T_seat = in.liner_T;
end
end
