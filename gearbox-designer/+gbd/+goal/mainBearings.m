function B = mainBearings(res)
%MAINBEARINGS The bearing of every main position of a design: the lightest that fits.
%   B = gbd.goal.mainBearings(res) gives the positions and designations gbd.maint.bearings
%   chooses (the bearing calculator with the duty and the running conditions of the design,
%   gbd.calc.bearing.designSets, else its default inputs), in a fraction of the time: only the catalogue rows with the bore of the shaft are judged
%   (gbd.calc.bearing.select), since no other can fit, and a duty already seen is not judged
%   again. B is a struct array with the fields position and designation, which gbd.maint.life
%   reads; a position nothing fits has no element.

persistent kept blank
if isempty(kept)
    kept = containers.Map('KeyType', 'char', 'ValueType', 'any');
    s = gbd.calc.bearing.spec();
    blank = cell2struct({s.inputs.default}, {s.inputs.id}, 2);
end
B = struct('position', {}, 'designation', {});
P = gbd.arch.parts(res);
run = gbd.arch.brgRun(res.params);
viscosity = @(T_C) gbd.calc.shared.walther(blank.nu40_cSt, blank.nu100_cSt, T_C);
for b = P.bearings
    type = 'cyl_roller';
    [Fr0, Fa0] = deal(b.P0, 0);
    if strcmp(b.type, 'QJ')
        type = 'four_point';
        [Fr0, Fa0] = deal(0, b.P0);
    end
    turn = struct('gap_um', [], 'shaft_tilt_mrad', [], 'case_tilt_mrad', []);
    gap = gbd.therm.clearance('roller', b.d, run.class);
    [gap, T_C, steel] = deal(gap(2), run.T_C, 'normal');
    own = gbd.size.runningOf(res, b.key);
    if ~isempty(own)                        % the clearance and the heat of its mission
        gap = max(0, round(own.gap, 1));
        steel = own.steel;
        [b.F, heat] = gbd.size.perStep(b.F, own, res);
        if ~isempty(heat)
            T_C = heat;
        end
    end
    if strcmp(type, 'cyl_roller') && isfinite(gap)
        turn = struct('gap_um', gap, 'shaft_tilt_mrad', 1000 * b.psi, 'case_tilt_mrad', run.tilt_mrad);
    end
    a_steel = 1;                            % the steel of the bearing (gbd.arch.steelFactors)
    if isfield(b.in, 'a_steel')
        a_steel = b.in.a_steel.ball;
        if strcmp(type, 'cyl_roller')
            a_steel = b.in.a_steel.roller;
        end
    end
    key = [type run.clean steel sprintf('|%.15g', b.d, b.n, b.F, Fr0, Fa0, b.in.overspeed, b.in.L10_req, ...
        b.in.s0_min, a_steel, T_C, turn.gap_um, turn.shaft_tilt_mrad, turn.case_tilt_mrad)];
    if ~isKey(kept, key)
        L = struct('spectrum', b.F, 'n', b.n, 'Fr0', Fr0, 'Fa0', Fa0, 'kos', b.in.overspeed, ...
            'L10req', b.in.L10_req, 's0min', b.in.s0_min, 'a1', 1, 'ec', NaN, 'nu', viscosity(T_C), 'ft', gbd.calc.bearing.heatFactor(T_C, steel), 'a_steel', a_steel);
        L = gbd.calc.bearing.withTilt(L, turn);
        req = struct('type', type, 'd', b.d, 'Dmax', blank.Dmax_mm, 'Bmax', blank.Bmax_mm, ...
            'cleanliness', run.clean);
        pick = gbd.calc.bearing.take(L, req);
        kept(key) = pick.designation;
    end
    if ~isempty(kept(key))
        position = regexprep(b.key, {'^inp_', '_QJ$'}, {'pinion_', '_qj'});
        B(end + 1) = struct('position', position, 'designation', kept(key)); %#ok<AGROW>
    end
end
end
