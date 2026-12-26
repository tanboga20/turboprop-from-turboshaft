function a = steelFactors(S)
%STEELFACTORS What the steel of a design's bearings does to their fatigue life.
%   a = gbd.arch.steelFactors(S) for the inputs S of a design has the life factor of
%   gbd.calc.bearing.steel for
%     roller   the cylindrical roller bearings of the shafts
%     ball     their four-point ball bearings
%     planet   the rollers inside the planets
%   from the choices shaft_brg_steel (shafts), planet_steel (planets) and the factor brg_steel_a of a
%   steel of one's own. 1 is catalogue steel; a project saved before the choice existed has it.
%   Only the fatigue life takes these factors. The static safety, the speed limit, the running
%   clearance and the stresses of the shaft stay as they are.

run = gbd.arch.brgRun(S);
f = @(id, type) gbd.calc.bearing.steel(id, type, run.steel_a).a;
a = struct('roller', f(run.steel, 'cyl_roller'), 'ball', f(run.steel, 'four_point'), ...
    'planet', f(run.planet_steel, 'cyl_roller'));
end
