function c = contacts()
%CONTACTS How often a tooth meets a mate in one turn of its gear, stages 1 and 2 of M3.
%   c = gbd.arch.m3.contacts() is {[pinion gear], [pinion gear]}. The input pinion drives both
%   idler gears and the propeller gear is driven by both idler pinions: two mates. An idler
%   shaft carries a gear and a pinion that each have one mate. The life of a gear over the
%   mission counts these contacts (gbd.arch.stage.parallelSize).

c = {[2 1], [1 2]};
end
