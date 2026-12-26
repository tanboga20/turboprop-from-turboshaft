function [t, other] = bearingMark(res, saved)
%BEARINGMARK The bearings a housing is drawn round, as text.
%   t = gbd.tools.cad.bearingMark(res): position, bore, outer diameter and width [mm] of each catalogue bearing chosen
%   for the design (res.detail.bearings), '' while none is.
%   [t, other] = gbd.tools.cad.bearingMark(res, saved): saved the inputs of the tool 'cad.mounts'. other says that the
%   housing was sized round other bearings than it is drawn with: its nose and seats are others, so the strength found
%   is not that of the housing drawn.

t = '';
d = gbd.calc.shared.detailOf(res);
if isstruct(d) && isscalar(d) && isfield(d, 'bearings') && ~isempty(d.bearings)
    [~, k] = sort({d.bearings.position});
    b = d.bearings(k);
    t = strjoin(arrayfun(@(x) sprintf('%s %g %g %g', x.position, x.d, x.D, x.B), b, 'UniformOutput', false), ', ');
end
if nargout > 1
    old = '';                                       % sized before the bearings counted: round the representative ones
    if isstruct(saved) && isfield(saved, 'bearings')
        old = char(saved.bearings);
    end
    other = isstruct(saved) && isfield(saved, 'walls') && istable(saved.walls) && ~strcmp(old, t);
end
end
