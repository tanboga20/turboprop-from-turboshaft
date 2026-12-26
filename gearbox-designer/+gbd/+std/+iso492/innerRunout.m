function K = innerRunout(d)
%INNERRUNOUT The largest run-out of the inner ring of a bearing of class 5 (P5).
%   K = gbd.std.iso492.innerRunout(d) is the limit of K_ia [µm], the radial run-out of the
%   inner ring of the assembled bearing, for the bore diameter d [mm]: ISO 492:2023, Table 8.
%   The mean axis of the shaft lies at most K/2 beside the axis it turns about. Above 250 mm,
%   which no bearing of the app reaches, and for a d that is no size, K is NaN.

K = NaN;
if d > 0 && d <= 250
    ends = [30 80 120 180 250];
    limits = [4 5 6 8 10];
    K = limits(find(d <= ends, 1));
end
end
