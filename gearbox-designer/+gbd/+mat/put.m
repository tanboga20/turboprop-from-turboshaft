function in = put(in, mat)
%PUT The values of the chosen materials in the inputs of a run.
%   in = gbd.mat.put(in, mat): in the inputs in the form of the sizing functions, mat a struct with
%   the grade of each part to set ('gear', 'ring', 'pin', 'shaft', 'carrier', 'housing',
%   'race'). It sets
%     mat          the grades, for the parts, the drawings and the reports (gbd.mat.of)
%     ring_sHlim, ring_sFlim   ring: the class of its heat treatment (gbd.mat.gearClass), in the
%                  quality of the gears (in.f.sHlim1). The class of the gears themselves is
%                  that of the input gear_steel, the same for every carburized steel
%     ring_steel, ring_ZNT_static, ring_YNT_static   ring: its life curve (gbd.arch.stage.ringSteel).
%                  A carburized ring has the static life factors of the gears, a nitrided one
%                  those of the app without a choice (ISO 6336-2 and -3:2019, 1.3 and 1.6)
%     shaft_su, shaft_sy, shaft_E, ka   shaft: tensile and yield strength, modulus and the surface
%                  factor of the shaft check (ground, 1.38 Su^-0.067). That check takes
%                  half the tensile strength, 700 MPa at the most, as the fatigue strength of a
%                  polished specimen, which holds for steel. For another metal ka also holds the
%                  ratio of its own fatigue strength to that value
%     rho_al       housing: its density
%     cast_sy      housing: its yield strength, for an alloy other than A357. It sets how many pins hold a
%                  ring gear in the housing (gbd.arch.layout.planetaryVolumes)
%     carrier_E, carrier_nu   carrier: its stiffness, for a metal other than steel. It sets how far the
%                  pins tilt under the torque, and with it the life of the planet rollers
%     carrier_plate   carrier: how many times thicker its plates are than those of 4340
%                  (gbd.mat.plateFactor), only where this is more than 1
%     shaft_rho, carrier_rho   the density of a shaft and a carrier that are no steel
%   A steel keeps the density of the mass model (rho_steel), and without a modulus of its own
%   the one in in. gbd.mat.rho reads the densities.

for p = reshape(fieldnames(mat), 1, [])
    [part, id] = deal(p{1}, mat.(p{1}));
    in.mat.(part) = id;
    OWN = struct('carrier', {{'carrier_E', 'carrier_nu', 'carrier_rho', 'carrier_plate'}}, 'shaft', {{'shaft_rho'}}, ...
        'housing', {{'cast_sy'}});
    if isfield(OWN, part)                      % nothing of the metal before it stays
        in = rmfield(in, intersect(OWN.(part), fieldnames(in)));
    end
    switch part
        case 'ring'
            quality = 'MQ';
            if in.f.sHlim1 < 1500
                quality = 'ML';
            end
            [in.ring_sHlim, in.ring_sFlim] = gbd.mat.gearClass(id, quality);
            G = gbd.mat.data('grades');
            if G.treatment(G.id == string(id)) == "carburize"
                in.ring_steel = 'case';
                [in.ring_ZNT_static, in.ring_YNT_static] = deal(in.ZNT_static, in.YNT_static);
            else
                in.ring_steel = 'nitrided';
            end
        case 'carrier'
            if ~strcmp(gbd.mat.grade(id).family, 'steel')
                [in.carrier_E, in.carrier_nu] = deal(gbd.mat.value(id, 'E', 20), gbd.mat.value(id, 'nu', 20));
                in.carrier_rho = gbd.mat.value(id, 'rho', 20);
            end
            f = gbd.mat.plateFactor(id);
            if f > 1
                in.carrier_plate = f;
            end
        case 'shaft'
            [in.shaft_su, in.shaft_sy] = deal(gbd.mat.value(id, 'Rm', 20), gbd.mat.value(id, 'Rp02', 20));
            in.ka = 1.38 * in.shaft_su^(-0.067);
            E = gbd.mat.value(id, 'E', 20);
            if ~isnan(E)
                in.shaft_E = E;
            end
            G = gbd.mat.data('grades');
            if G.family(G.id == string(id)) ~= "steel"
                in.shaft_rho = gbd.mat.value(id, 'rho', 20);
                in.ka = in.ka * min(1, gbd.mat.value(id, 'fatigue', 20) / min(0.5 * in.shaft_su, 700));
            end
        case 'housing'
            in.rho_al = gbd.mat.value(id, 'rho', 20);
            if ~strcmp(id, 'A357')
                in.cast_sy = gbd.mat.value(id, 'Rp02', 20);
            end
    end
end
end
