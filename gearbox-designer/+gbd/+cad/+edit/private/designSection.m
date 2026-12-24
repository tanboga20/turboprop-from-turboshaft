function [d, di, nose] = designSection(part)
%DESIGNSECTION The outer and inner diameter the design's strength check was made for [mm]:
%   d_o and d_i of a shaft, d and bore of a pin; NaN for a part without them. nose is the outer
%   diameter of the end between the last shoulder and the propeller flange, where the design made
%   it thinner and checked it on its own (gbd.cad.plan.flangeNose), else NaN.

if strcmp(part.kind, 'pin')
    d = paramOf(part, 'd');
    di = paramOf(part, 'bore');
else
    d = paramOf(part, 'd_o');
    di = paramOf(part, 'd_i');
end
nose = paramOf(part, 'd_nose');
end
