function [T, n, n_lo] = sizingPoint(in, i2, paths)
%SIZINGPOINT The torque and speed a second-stage set is sized at, once for all the pairs it is in.
%   [T, n] = gbd.arch.stage.sizingPoint(in, i2)
%   [T, n] = gbd.arch.stage.sizingPoint(in, i2, paths)
%   [T, n, n_lo] = gbd.arch.stage.sizingPoint(...)
%
%   A search over the pairs of the tooth sets of two stages sizes each second-stage set of
%   ratio i2 once, at the largest torque and speed its pinion meets in its pairs. The
%   first stage of a pair has the ratio i1 = i/i2, the overall ratio i lying within the
%   window i_target (1 -/+ i_tol) (in.i_target, in.i_tol); the pinion of the second stage
%   takes the torque T_design i1 (in.T_PT), shared by paths power paths (1 by default), and
%   the speed n_out/i1 (in.n_PT). The torque is largest at the upper end of the window,
%   the speed at its lower end:
%     T = T_design i_target (1 + i_tol)/(paths i2)   [N·m]
%     n = n_out i2/(i_target (1 - i_tol))            [rpm]
%   Neither is below the torque and speed of any pair of the set, and each is at most
%   (1 + i_tol)/(1 - i_tol) times them. n_lo is the lowest speed the pinion meets, at the
%   upper end of the window with the largest torque:
%     n_lo = n_out i2/(i_target (1 + i_tol))         [rpm]
%   where the oil film of a plain planet bearing is thinnest
%   (gbd.arch.stage.plainPlanetarySize). gbd.arch.m2.run (its second planetary stage, one
%   path) and gbd.arch.m3.run (its idler pinions, two paths) size with it.

if nargin < 3
    paths = 1;
end
T = in.T_PT * in.i_target * (1 + in.i_tol) / i2 / paths;
n = in.n_PT * i2 / (in.i_target * (1 - in.i_tol));
n_lo = in.n_PT * i2 / (in.i_target * (1 + in.i_tol));
end
