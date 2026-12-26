function p = parts()
%PARTS The parts of a search for a goal, in their order, as its progress names them.
%   p = gbd.goal.parts() is {'open', 'steps', 'others', 'measure'}: the lightest design over
%   every module and width, the best design for each step of the mass allowance, the best of
%   another arrangement, and the measures of the designs found.
%   gbd.run calls its progress function with the place of the part in this list; the texts
%   are goalpage_progress_<part> (data/strings/goalpage.csv).

p = {'open', 'steps', 'others', 'measure'};
end
