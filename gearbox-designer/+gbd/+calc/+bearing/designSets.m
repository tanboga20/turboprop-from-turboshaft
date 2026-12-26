function sets = designSets(res, which)
%DESIGNSETS The input sets of the bearing calculator from the main bearings of a design.
%   sets = gbd.calc.bearing.designSets(res) is a struct array with one set per bearing
%   of gbd.arch.parts(res), in its order, each with the fields
%     label_tr, label_en   the label of the bearing
%     values               the inputs of gbd.calc.bearing.spec the bearing gives: the
%                          selector mode; the type (the design's roller a cylindrical
%                          roller bearing, its QJ a four-point contact ball bearing); the
%                          duty as the load spectrum (time shares in per cent); the speed;
%                          the bore (the shaft's outer diameter); the design's static load
%                          P0, unchanged, as the static radial load of a roller and the
%                          static axial load of a QJ (the design sizes the QJ with
%                          P0 = Fa); the design's required life, least static safety,
%                          overspeed factor and DN limit; the temperature of the bearings
%                          and the cleanliness of the oil; for a roller also what its life
%                          with tilt and clearance needs: the slope of the shaft in it
%                          (psi of the part), the tilt from the housing and the largest
%                          clearance of its class (gbd.therm.clearance). The fits and the heat
%                          make it smaller while the bearing runs, so the life is on the safe
%                          side. A result that knows the heat of its bearings
%                          (gbd.size.withRunning) gives each bearing the largest clearance
%                          its own class, the fits and the heat leave it while it runs, and
%                          a temperature for each step of the duty, the column T_C
%                          The steel is that of the design (shaft_brg_steel); the accessory gearbox has
%                          catalogue bearings
%     entry                the trace entry of each value, by input id: the bearings'
%                          entry
%   An empty result, a run without a design or a design without bearings gives a 0x0
%   array with these fields.
%   gbd.calc.bearing.designSets(res, 'all') has those of the accessory gearbox (res.agb) behind them.

if nargin < 2
    which = 'reducer';
end
sets = gbd.calc.shared.ofDesign('bearing_sets', res, @(r) setsOf(r, which), which);
end

function sets = setsOf(res, which)
P = gbd.arch.parts(res, which);
sets = struct('label_tr', {}, 'label_en', {}, 'values', {}, 'entry', {});
if isempty(P.bearings)
    return
end
S = gbd.calc.bearing.spec();
blank = S.inputs(strcmp({S.inputs.id}, 'load_spectrum')).default;
run = gbd.arch.brgRun(res.params);
for k = 1:numel(P.bearings)
    b = P.bearings(k);
    own = gbd.size.runningOf(res, b.key);
    [b.F, T_C] = gbd.size.perStep(b.F, own, res);
    t = blank(ones(size(b.F, 1), 1), :);
    t.share_pct = 100 * b.F(:, 1);
    t.Fr_N = b.F(:, 2);
    t.Fa_N = b.F(:, 3);
    if strcmp(b.type, 'QJ')
        type = 'four_point';
        Fr0 = 0;
        Fa0 = b.P0;
    elseif strcmp(b.type, 'ball')           % of the accessory gearbox: radial and axial load
        type = 'deep_groove';
        [Fr0, Fa0] = deal(b.P0(1), b.P0(2));
    else
        type = 'cyl_roller';
        Fr0 = b.P0;
        Fa0 = 0;
    end
    v = struct('brg_mode', 'select', 'brg_type', type, 'd_mm', b.d, 'load_spectrum', t, ...
        'n_rpm', b.n, 'Fr0_N', Fr0, 'Fa0_N', Fa0, 'kos', b.in.overspeed, ...
        'L10req_h', b.in.L10_req, 's0min', b.in.s0_min, 'DNmax', b.in.DN_max, ...
        'Top_C', run.T_C, 'cleanliness', run.clean, 'steel', 'normal', 'shaft_brg_steel', run.steel, ...
        'brg_steel_a', run.steel_a);
    if startsWith(b.key, 'agb_')
        v.shaft_brg_steel = 'catalogue';
    end
    if strcmp(v.shaft_brg_steel, 'vimvar')
        v.steel = 'M50';
    end
    class = run.class;
    if ~isempty(own)                        % its own class and heat (gbd.size.running)
        class = own.class;
        v.steel = own.steel;
        if ~isempty(T_C)
            v.load_spectrum = heated(t, T_C);
        end
    end
    S_um = gbd.therm.clearance('roller', b.d, class);
    if ~isempty(own) && isfinite(own.gap)   % what fits and heat leave of it
        S_um(2) = max(0, round(own.gap, 1));
    end
    if strcmp(type, 'cyl_roller') && isfinite(S_um(2))
        v.shaft_tilt_mrad = 1000 * b.psi;
        v.case_tilt_mrad = run.tilt_mrad;
        v.gap_um = S_um(2);
    end
    names = fieldnames(v);
    entry = cell2struct(repmat({b.entry}, numel(names), 1), names, 1);
    sets(k) = struct('label_tr', b.label_tr, 'label_en', b.label_en, 'values', v, 'entry', entry);
end
end

function t = heated(t, T)
% The load spectrum with the temperature of each step, a column of its own.
t.T_C = T;
t.Properties.VariableUnits{end} = '°C';
t.Properties.CustomProperties.label_tr{end} = gbd.ui.str('bearing_col_T_C', 'tr');
t.Properties.CustomProperties.label_en{end} = gbd.ui.str('bearing_col_T_C', 'en');
end
