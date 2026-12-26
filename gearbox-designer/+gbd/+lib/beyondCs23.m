function [tf, limit] = beyondCs23(S)
%BEYONDCS23 Whether a design takes the gyroscopic manoeuvre of CS 23 for an aeroplane above it.
%   [tf, limit] = gbd.lib.beyondCs23(S) for the parameter values S by id: true when MTOW_kg is
%   above limit, 8,618 kg, the largest take-off mass of the commuter category (EASA CS-23,
%   Amendment 4, CS 23.1(a)(2), PDF p. 8), while the yaw and pitch rates and the load factor
%   the design takes are those of CS 23.371(a)(2) (gbd.lib.gyroCase): the category CS 23 was
%   chosen for it, or its numbers were entered, as in a project of an earlier version. Values
%   of the aeroplane's own certification basis, once entered, are no rule of CS 23.

C = gbd.lib.gyroCase(S);
limit = C.limit;                            % kg
cs23 = gbd.lib.gyroCase(struct('aircraft_category', 'cs23')).rule;
tf = isfield(S, 'MTOW_kg') && isnumeric(S.MTOW_kg) && isscalar(S.MTOW_kg) && S.MTOW_kg > limit ...
    && isequal([C.yaw, C.pitch, C.nz], cs23);
end
