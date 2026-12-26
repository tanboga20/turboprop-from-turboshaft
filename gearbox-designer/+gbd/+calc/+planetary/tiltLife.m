function [R, life, note] = tiltLife(s, brg, p, L)
%TILTLIFE Life of the planet bearing with tilt, clearance and oil: rows of the page.
%   [R, life, note] = gbd.calc.planetary.tiltLife(s, brg, p, L) for the stage s with its bearing
%   brg (planet_stage and planet_bearing), the inputs p of the page and L, their
%   gbd.calc.planetary.legacyInputs. The running conditions are those of the design
%   (gbd.arch.stage.rollerCase) with the page's play_um, case_tilt_mrad, T_brg_C, cleanliness and steel
%   and the stiffness of its carrier (Ec_MPa, nuc), the lives those of gbd.calc.bearing.sliceEffects (ISO 16281:2025). A mission with a
%   temperature for each step, its column T_C [°C], counts with these instead of T_brg_C.
%
%   R     result rows: the tilt, the largest clearance, κ, C_u, the lives with and without each
%         effect and the largest tilt of the housing for the life asked for
%   life  L_nm [h], NaN when it cannot be found
%   note  {tr, en}: which effect costs the most life

SRC = 'ISO 16281:2025, 4.3, (17)–(34)';
short = @gbd.calc.shared.short;
s.brg = brg;
in = L;
in.roller = struct('play_um', p.play_um, 'tilt_mrad', p.case_tilt_mrad, 'T_C', p.T_brg_C, ...
    'clean', char(p.cleanliness));
[in.carrier_E, in.carrier_nu] = deal(p.Ec_MPa, p.nuc);
if strcmp(char(p.planet_steel), 'vimvar')
    in.roller.steel = 'M50';
end
if istable(p.mission) && ismember('T_C', p.mission.Properties.VariableNames)
    in.roller.T_C = reshape(p.mission.T_C, 1, []);
end
t = struct('zs', p.zs, 'zp', p.zp, 'zr', p.zr, 'N', p.Np);
[b, q, c] = gbd.arch.stage.rollerCase(s, t, in);
q.rest = c.case;
e = gbd.calc.bearing.sliceEffects(b, q, p.L10req_h);
life = e.life;

list = {
    'psi',      '\psi',         1000 * c.tilt,           'mrad',  'Timoshenko; Cowper, J. Appl. Mech. 33 (1966)', {short(1000 * c.share * c.wind_up), short(1000 * c.case)}
    'play',     'S',            c.hot_um(2),             'µm',    'ISO 286-1:2010, IT4', {short(c.tol_um(1)), short(c.tol_um(2)), c.dT}
    'kappa',    '\kappa',       min(q.kappa),            '–',     'ISO 281:2007, 9.3.3', {short(min(c.nu)), short(c.nu1)}
    'Cu',       'C_u',          b.C_u,                   'N',     'ISO 281:2007, B.3', {}
    'L10r',     'L_{10r}',      e.without.oil,           'h',     SRC,   {}
    'Lnm',      'L_{nm}',       e.life,                  'h',     SRC,   {}
    'no_tilt',  'L_{nm}',       e.without.tilt,          'h',     SRC,   {}
    'no_gap',   'L_{nm}',       e.without.gap,           'h',     SRC,   {}
    'tilt_most', '\psi_{h,max}', 1000 * e.tilt_most,     'mrad',  SRC,   {p.L10req_h}
    };
if min(c.ft) < 1
    list = [list(1:4, :); {'ft', 'f_t', min(c.ft), '–', 'NSK, TI/E/0102', {short(max(c.T_C))}}; list(5:end, :)];
end
R = gbd.calc.row();
for k = 1:size(list, 1)
    [id, symbol, value, unit, source, args] = list{k, :};
    method = say(['planetary_m_' id], args{:});
    if strcmp(id, 'tilt_most') && isnan(value)
        method = say('planetary_m_tilt_none', args{:});
    end
    R(end + 1) = gbd.calc.row(id, say(['planetary_r_' id]), symbol, value, unit, method, source); %#ok<AGROW>
end
note = {'', ''};
if e.factor.(e.worst) > 1.05
    note = say(['planetary_note_most_' e.worst], short(e.without.(e.worst)));
end
end

function t = say(key, varargin)
t = gbd.calc.shared.say(key, varargin{:});
end
