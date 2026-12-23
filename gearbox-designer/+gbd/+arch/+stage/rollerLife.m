function s = rollerLife(s, t, in)
%ROLLERLIFE Gives the roller planet bearing of a stage its life with tilt, clearance and oil.
%   s = gbd.arch.stage.rollerLife(s, t, in) for a stage s (legacy planet_stage), its tooth set t
%   and the inputs in of the search (gbd.arch.baseInputs) adds to s.brg:
%     L10r    basic reference rating life over the mission [h], ISO 16281:2025: the long
%             rollers, the clearance and the tilt are in it
%     L_nm    modified reference rating life [h]: the oil and its dirt too. The verdict is on it
%     slice   where they come from: b, q (gbd.calc.bearing.sliceLife) and the fields of c
%             (gbd.arch.stage.rollerCase)
%   and s.bearing_ok holds only when L_nm reaches the life asked for as well. The basic rating
%   life of ISO 281 (s.brg.L10_mission) must still reach it on its own.

[b, q, c] = gbd.arch.stage.rollerCase(s, t, in);
L = gbd.calc.bearing.sliceLife(b, q);
s.brg.L10r = L.L10r_h;
s.brg.L_nm = L.Lnm_h;
c.b = b;
c.q = q;
s.brg.slice = c;
s.bearing_ok = s.bearing_ok && L.Lnm_h >= in.L10_req;
end
