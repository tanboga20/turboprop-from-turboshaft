function [d, di] = designSection(part)
%DESIGNSECTION The outer and inner diameter the design's strength check was made for [mm]:
%   d_o and d_i of a shaft, d and bore of a pin; NaN for a part without them.

if strcmp(part.kind, 'pin')
    d = paramOf(part, 'd');
    di = paramOf(part, 'bore');
else
    d = paramOf(part, 'd_o');
    di = paramOf(part, 'd_i');
end
end
