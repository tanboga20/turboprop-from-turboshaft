function L = hs_loads(in)
%HS_LOADS  Limit loads on the propeller bearing seats of the step 2.8 case (LD-05 with the LD-03/04 thrust).
%   L = hs_loads(in)
%
%   in = hs_inputs. The propeller (mass in.m_prop, in.a beyond the outer
%   seat) at in.nz g, with the gyroscopic moment in.M_gyro, on a shaft whose
%   bearings are in.span apart (the step 2.5 layout). Reactions on the case,
%   y up: the outer seat is pushed down and the inner seat up, a moment pair
%   (R_in + R_out = -nz W). F_ax is the thrust on the outer seat (+z, towards
%   the propeller).
%   Output L: R_in, R_out, F_ax [N].
%   Source: Phase 2 report, Section 2.8 ("Loads").

W = in.m_prop * in.g;
L.R_out = -(in.nz * W * (1 + in.a / in.span) + in.M_gyro * 1e3 / in.span);
L.R_in = in.nz * W * in.a / in.span + in.M_gyro * 1e3 / in.span;
L.F_ax = in.F_ax;
end
