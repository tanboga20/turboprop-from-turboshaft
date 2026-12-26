function t = defaults(engine)
%DEFAULTS The accessory list a design starts from: the published one of its engine.
%   t = gbd.agb.defaults(engine) for the id of an engine of gbd.lib.engines is a table with
%   one row per accessory, first those of the reduction gearbox, then those the engine drives
%   itself. An engine without a published list gives no rows. The page shows and changes this
%   table, a project keeps it, and gbd.agb.list reads it. Its columns:
%     use                 whether the accessory gearbox drives it (false for the engine's own)
%     on                  'rgb', or 'engine' for the gearbox of the engine itself
%     id, kind            its name in the list and its kind (gbd.agb.data 'kinds')
%     name_tr, name_en    its name on the screen
%     ratio, ref          speed over that of ref: 'power' (engine output), 'gas' or 'prop'
%     n_lo, n_hi          a speed range [rpm]; when given it goes before the ratio
%     rotation, side      'cw', 'ccw' or 'any', facing the pad; 'rear', 'front' or 'any'
%     P                   power it draws [W], for a torque that is not known
%     T, T_over, T_static     continuous, short overload and static torque [N·m]
%     M_over, pad         overhung moment [N·m] and standard pad (gbd.agb.pads)
%     D, L, m, cg         diameter and length [mm], mass [kg], centre of gravity from the pad [mm]
%     J                   inertia of what turns in it [kg·m²], for the torsion calculation
%     base                where the row comes from: '<engine>/<id>' or 'pad/<id>', '' for a
%                         row of the user. gbd.agb.list compares with it, so a value that was
%                         changed counts as the user's
%     applies_to, relation, source_tr, source_en, source_url   as in gbd.agb.engineList
%   What no document gives is NaN or "". Nothing is taken from another engine.

L = gbd.agb.engineList(engine);
A = [L.rgb; L.own];
t = pageRows(height(A));
t.use = A.on == "rgb";
for c = {'on', 'id', 'kind', 'name_tr', 'name_en', 'ratio', 'ref', 'n_lo', 'n_hi', 'rotation', 'side', ...
        'pad', 'applies_to', 'relation', 'source_tr', 'source_en', 'source_url'}
    t.(c{1}) = A.(c{1});
end
from = {'T', 'T_cont_Nm'; 'T_over', 'T_over_Nm'; 'T_static', 'T_static_Nm'; 'M_over', 'M_over_Nm'; ...
    'D', 'D_mm'; 'L', 'L_mm'; 'm', 'm_kg'; 'cg', 'cg_mm'; 'J', 'J_kgm2'};
for k = 1:size(from, 1)
    t.(from{k, 1}) = A.(from{k, 2});
end
t.base = A.engine + "/" + A.id;
t = named(t);
end
