function [M, rule] = limitMoment(in)
%LIMITMOMENT The moment of the propeller at limit load, without its weight [N·m].
%   M = gbd.arch.layout.limitMoment(in), in the sizing inputs (gbd.arch.baseInputs),
%   comes from the gyroscopic moment in.M_gyro and the 1P moment in.M_1P. The weight at the
%   load factor nz_gyro comes on top, in each place that uses it.
%   [M, rule] = gbd.arch.layout.limitMoment(in) names the rule that applies:
%     'sum'   M_gyro + M_1P, for a propeller above 2.74 m in diameter. CS 23.371(a) (EASA
%             CS-23, Amendment 4, PDF p. 36) asks for the gyroscopic, inertial and aerodynamic
%             loads that result together, and AMC 23.371(a) (PDF p. 178) counts the
%             asymmetric flow through the propeller disc, the 1P moment, among them.
%             gbd.arch.baseInputs gives such a propeller the field in.D_prop. The two are
%             taken in the same direction, the worst case. The same for every propeller of an
%             aircraft of CS 25: CS 25.371 (EASA CS-25, Amendment 27, PDF p. 254) asks for the
%             loads of the manoeuvre including the gyroscopic ones, and leaves none out.
%     'gyro'  M_gyro, the larger of the two, and
%     '1P'    M_1P, the larger of the two, for a propeller of 2.74 m or less: there AMC
%             23.371(a) lets the 1P moment be discounted. The sizing functions take M_gyro alone. The
%             gyroscopic moment grows with the propeller speed and the 1P moment falls with
%             it, so on a slow propeller the flight at 1 g with the 1P moment can load the
%             shaft and its bearings more than that. With the larger one the limit load is
%             never below the load of the flight.
%   The rule is written for the engine mount and its supporting structure; the app applies it
%   to the propeller shaft, its bearings, its flange and the housing.
%   NaN when M_gyro is NaN.

if isfield(in, 'D_prop')
    M = in.M_gyro + in.M_1P;
    rule = 'sum';
elseif in.M_1P > in.M_gyro
    M = in.M_1P;
    rule = '1P';
else
    M = in.M_gyro;
    rule = 'gyro';
end
end
