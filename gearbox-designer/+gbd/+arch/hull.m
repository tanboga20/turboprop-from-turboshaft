function x = hull(architecture, axis_layout, prop_rotation, side)
%HULL An end of the ratio hull of the architectures a design may take.
%   x = gbd.arch.hull(architecture, axis_layout, prop_rotation, side)
%
%   With architecture 'auto' the hull spans the ratio windows of the selectable
%   architectures (gbd.arch.selectable(axis_layout, prop_rotation)); with an
%   architecture code it is that architecture's own window, whether or not it matches
%   the axis and the rotation (a mismatch is a conflict of the architecture, not of the
%   ratio). side 'lo' gives the smallest lower end, 'hi' the largest upper end of those
%   windows (gbd.arch.catalog); x is NaN when there is no window, as for 'auto' with no
%   selectable architecture. A ratio between two windows lies inside the hull although
%   no architecture reaches it: the screening of the run reports that gap.
%   The parameter model bounds the propeller speed by the hull (gbd.params.definitions).
%   Errors: gbd:arch:unknown (a code the catalog does not hold), gbd:arch:side (side
%   neither 'lo' nor 'hi').

C = gbd.arch.catalog();
architecture = char(architecture);
side = char(side);
if ~any(strcmp(side, {'lo', 'hi'}))
    error('gbd:arch:side', 'side must be ''lo'' or ''hi'', not %s.', side);
end
if strcmp(architecture, 'auto')
    codes = gbd.arch.selectable(axis_layout, prop_rotation);
elseif any(strcmp({C.code}, architecture))
    codes = {architecture};
else
    error('gbd:arch:unknown', 'Unknown architecture: %s.', architecture);
end
W = reshape([C(ismember({C.code}, codes)).window], 2, []);
if isempty(W)
    x = NaN;
elseif strcmp(side, 'lo')
    x = min(W(1, :));
else
    x = max(W(2, :));
end
end
