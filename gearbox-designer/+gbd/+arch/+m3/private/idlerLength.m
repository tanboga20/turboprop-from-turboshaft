function [L, at] = idlerLength(s1, s2, in)
% The span L of an idler shaft and the places of its gear and its pinion on it, from the rear
% bearing [mm].
L = s1.b + s2.b + idlerGap() + in.span1_extra;
at = [in.span1_extra / 2 + s1.b / 2, L - in.span1_extra / 2 - s2.b / 2];
end
