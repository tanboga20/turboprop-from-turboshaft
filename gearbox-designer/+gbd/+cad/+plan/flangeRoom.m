function room = flangeRoom(params)
%FLANGEROOM The largest propeller shaft [mm] that the published flange of the propeller leaves room for.
%   room = gbd.cad.plan.flangeRoom(params), params the inputs of the run (res.params): the bolt
%   circle less two bolt diameters, half the width of a bolt head being one of them (gbd.cad.plan.
%   propFlange). Inf for a propeller whose flange is not published and for one that stands for a
%   class: its flange follows the shaft.

key = {NaN, NaN, NaN};                      % the propeller is found by these three
for f = {'D_prop_m', 'prop_mass_kg', 'prop_blades'; 1, 2, 3}
    if isfield(params, f{1})
        key{f{2}} = params.(f{1});
    end
end
room = gbd.calc.shared.known('flange_room', key, @() roomOf(params));
end

function room = roomOf(params)
F = gbd.cad.plan.propFlange(params, 1);
room = F.circle - 2 * F.d_bolt;
if isnan(room) || ~F.given
    room = Inf;
end
end
