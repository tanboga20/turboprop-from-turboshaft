function in = hotPlanets(in, S, arch)
%HOTPLANETS The planet bearings of a search at the temperatures the design has while it runs.
%   in = gbd.size.hotPlanets(in, S, arch): in are the sizing inputs of the architecture arch,
%   S the inputs of the run. A planet bearing is part of its gear, so its life is judged where the
%   teeth are chosen (gbd.arch.stage.rollerLife), with the clearance and the one temperature of the
%   inputs, in.roller. Where a design found so does not last at the temperatures it then has,
%   gbd.size.settle runs the search again with S.least_bore.planets, and in.roller gets
%     tight_K   how much warmer pin and rollers are than the planet in the worst operating point
%               [K]. From it and the size of its bearing each design of the search gets the
%               smallest clearance it is ground to (gbd.size.planetPlay), not below play_um of
%               the inputs. 0 where the user gave that clearance: it stays
%     T_C       its temperature at each step of the mission [°C], a row
%   A design with two planetary stages has one pair for both, that of the worse one at each step.

if ~isfield(in, 'roller') || ~isfield(S, 'least_bore') || ~isfield(S.least_bore, 'planets') ...
        || ~strcmp(S.least_bore.arch, arch)
    return
end
p = S.least_bore.planets;
in.roller.tight_K = p.tight_K;
in.roller.T_C = p.T_C;
end
