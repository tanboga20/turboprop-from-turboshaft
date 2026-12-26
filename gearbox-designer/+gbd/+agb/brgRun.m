function r = brgRun(in)
%BRGRUN How the bearings of the accessory gearbox run: one place for the choice and the checks.
%   r = gbd.agb.brgRun(in) for the inputs of the design (gbd.arch.baseInputs); in.brg is what
%   gbd.arch.brgRun says of the project (gbd.agb.run puts it there), the defaults of the app
%   without it. The bearings of the box run in the same oil and under the same rules as those
%   of the reduction gearbox:
%     class      the clearance class (ISO 5753-1)
%     gap        @(d) the largest clearance of that class for a roller bearing with the bore d
%                [mm], NaN for a bore without a row (gbd.therm.clearance); as in
%                gbd.goal.mainBearings
%     tilt_case  the tilt that comes from the housing [rad]
%     tilt_max   the largest tilt a cylindrical roller bearing may have, 4 minutes of arc
%                [rad]: up to there the life with tilt holds (the limit of the bearing page)
%     nu         viscosity of the oil at the temperature of the bearings [mm²/s], from the
%                default oil of the bearing page
%     clean      cleanliness class of the oil (gbd.calc.bearing.contamination)

persistent oil
if isempty(oil)
    oil = gbd.calc.defaults(gbd.calc.bearing.spec());
end
if isfield(in, 'brg')
    b = in.brg;
else
    b = gbd.arch.brgRun(struct());
end
r = struct('class', b.class, 'gap', @(d) gapOf(d, b.class), 'tilt_case', b.tilt_mrad / 1000, ...
    'tilt_max', gbd.audit.limit('roller_tilt', 'N') / 60 * pi / 180, 'nu', gbd.calc.shared.walther(oil.nu40_cSt, oil.nu100_cSt, b.T_C), ...
    'clean', b.clean);
end

function g = gapOf(d, class)
S = gbd.therm.clearance('roller', d, class);
g = S(2) / 1000;
end
