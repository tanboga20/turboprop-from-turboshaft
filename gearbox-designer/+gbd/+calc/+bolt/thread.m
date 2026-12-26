function t = thread(d, P)
%THREAD The basic dimensions of an ISO metric thread.
%   t = gbd.calc.bolt.thread(d, P) for the nominal diameter d [mm] and the pitch P [mm]
%   (scalars or arrays of one size) has the fields, in this order:
%     d, P  the inputs
%     d2    pitch diameter, d - 0.6495 P
%     d3    minor diameter of the external thread, d - 1.2269 P
%     d0    stress diameter, (d2 + d3)/2
%     As    stress area, pi d0^2/4 [mm²]
%   The coefficients are those of ISO 724 (BS ISO 724:2023, 5: d2 = d - (3/4) H,
%   d3 = d - (17/12) H) on the basic profile of ISO 68-1 (BS ISO 68-1:2023, 5:
%   H = (sqrt 3/2) P), rounded to four places (0.649519 and 1.226869 exactly; the
%   rounding moves d2 and d3 by less than 1e-4 P).

d2 = d - 0.6495 * P;
d3 = d - 1.2269 * P;
d0 = (d2 + d3) / 2;
t = struct('d', d, 'P', P, 'd2', d2, 'd3', d3, 'd0', d0, 'As', pi * d0.^2 / 4);
end
