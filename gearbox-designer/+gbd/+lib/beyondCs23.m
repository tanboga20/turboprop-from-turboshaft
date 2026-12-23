function [tf, limit] = beyondCs23(S)
%BEYONDCS23 Whether a design takes the gyroscopic manoeuvre of CS 23 for an aeroplane above it.
%   [tf, limit] = gbd.lib.beyondCs23(S) for the parameter values S by id: true when MTOW_kg is
%   above limit, 8,618 kg, the largest take-off mass of the commuter category (EASA CS-23,
%   Amendment 4, CS 23.1(a)(2), PDF p. 8), while the yaw and pitch rates and the load factor
%   of the manoeuvre are still those of CS 23.371(a)(2) (the defaults of gyro_yaw_rads,
%   gyro_pitch_rads and gyro_nz: 2.5 rad/s, 1.0 rad/s and 2.5). Values of the aeroplane's own
%   certification basis, once entered, are no rule of CS 23.

limit = 8618;                               % kg
tf = isfield(S, 'MTOW_kg') && isnumeric(S.MTOW_kg) && isscalar(S.MTOW_kg) && S.MTOW_kg > limit;
if tf && isfield(S, 'gyro_nz')
    defs = gbd.params.definitions();
    for id = {'gyro_yaw_rads', 'gyro_pitch_rads', 'gyro_nz'}
        tf = tf && isequal(S.(id{1}), defs(strcmp({defs.id}, id{1})).default);
    end
end
end
