function s = planetarySize(set, Ts, ns, in)
%PLANETARYSIZE Smallest module a planetary stage passes with.
%   s = gbd.arch.stage.planetarySize(set, Ts, ns, in)
%
%   set is a tooth-count set of the stage (gbd.arch.stage.planetarySets, or any struct
%   with zs, zp, zr, N and gap), Ts [N·m] and ns [rpm] the torque and speed of its sun
%   and in the legacy-form inputs (gbd.arch.baseInputs; in.N_list must hold set.N). The
%   stage (sun input, fixed ring, carrier output) is sized by legacy size_stage2, which
%   takes the sun torque T_PT u1 and speed n_PT/u1 from a first-stage ratio u1: here on
%   the set with u1 = 1 and on a copy of in with T_PT = Ts and n_PT = ns. It returns the
%   first module of in.modules that leaves post_gap_min between the planets and at which
%   the gears (rated and static) and the planet bearing pass.
%   s is the size_stage2 output (legacy planet_stage); [] when no module passes.

t = set;
t.u1 = 1;
in.T_PT = Ts;
in.n_PT = ns;
s = size_stage2(t, in);
end
