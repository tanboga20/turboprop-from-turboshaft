function s = rollerLife(s, t, in)
%ROLLERLIFE Gives the roller planet bearing of a stage its life with tilt, clearance and oil.
%   s = gbd.arch.stage.rollerLife(s, t, in) for a stage s (planet_stage), its tooth set t
%   and the inputs in of the search (gbd.arch.baseInputs) adds to s.brg:
%     L10r    basic reference rating life over the mission [h], ISO 16281:2025: the long
%             rollers, the clearance and the tilt are in it
%     L_nm    modified reference rating life [h]: the oil and its dirt too. The verdict is on it
%     slice   where they come from: b, q (gbd.calc.bearing.sliceLife) and the fields of c
%             (gbd.arch.stage.rollerCase)
%   and s.bearing_ok holds only when L_nm reaches the life asked for as well. The basic rating
%   life of ISO 281 (s.brg.L10_mission) must still reach it on its own.

s = gbd.arch.stage.rollerLives({s}, t, in);
s = s{1};
end
