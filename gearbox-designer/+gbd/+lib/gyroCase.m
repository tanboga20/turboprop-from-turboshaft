function C = gyroCase(S)
%GYROCASE The manoeuvre that gives the propeller its gyroscopic load at limit load.
%   C = gbd.lib.gyroCase(S) for the parameter values S by id, a struct with
%     category   'cs23' or 'cs25': the choice aircraft_category, or with 'auto' (or without
%                the field) by the take-off mass: 'cs25' above limit, else 'cs23', also
%                while MTOW_kg is not given (its case is the more severe one)
%     yaw, pitch, nz   the rates [rad/s] and the load factor the design takes: gyro_yaw_rads,
%                gyro_pitch_rads and gyro_nz where they are given, else those of rule
%     rule       [yaw, pitch, nz] of the category
%     limit      8,618 kg, the largest take-off mass of the commuter category (EASA CS-23,
%                Amendment 4, CS 23.1(a)(2), PDF p. 8)
%   The rules:
%     cs23   2.5 rad/s yaw with 1.0 rad/s pitch at 2.5 g (EASA CS-23, Amendment 4, CS
%            23.371(a)(2), PDF p. 36; 14 CFR 23.371(a)(2), text before 2017)
%     cs25   1.5 rad/s yaw with 1.0 rad/s pitch at 3.2 g. CS 25.371 (EASA CS-25, Amendment
%            27, PDF p. 254) gives no rates: they follow from the manoeuvres, gusts and
%            landings of the aircraft itself. These are the "FAR 25 requirements" of a
%            published gearbox for a transport aircraft with 120 seats (Pratt & Whitney, NASA
%            CR-180883, PDF p. 34, Table 6, load case 6: 3.2 g with ±1 and ±1.5 rad/s). The
%            table does not name the axes; the moment depends on the root of the sum of the
%            squares alone.
%   The pitch rate of a steady pull-up is g (n - 1)/V: about 0.15 rad/s at
%   2.5 g and 100 m/s. The rates of the rules are far above it, as they also hold the
%   overshoot of the elevator, the yaw of a rudder step, gusts and the landing.

rules = struct('cs23', [2.5, 1.0, 2.5], 'cs25', [1.5, 1.0, 3.2]);
C = struct('category', 'cs23', 'yaw', [], 'pitch', [], 'nz', [], 'rule', [], 'limit', 8618);
choice = 'auto';
if isfield(S, 'aircraft_category') && ~isempty(S.aircraft_category)
    choice = char(S.aircraft_category);
end
if ~strcmp(choice, 'auto')
    C.category = choice;
elseif isfield(S, 'MTOW_kg') && isnumeric(S.MTOW_kg) && isscalar(S.MTOW_kg) && S.MTOW_kg > C.limit
    C.category = 'cs25';
end
C.rule = rules.(C.category);
C.yaw = given(S, 'gyro_yaw_rads', C.rule(1));
C.pitch = given(S, 'gyro_pitch_rads', C.rule(2));
C.nz = given(S, 'gyro_nz', C.rule(3));
end

function x = given(S, id, x)
% The value of input id where it is given, else x.
if isfield(S, id) && isnumeric(S.(id)) && isscalar(S.(id)) && ~isnan(S.(id))
    x = S.(id);
end
end
