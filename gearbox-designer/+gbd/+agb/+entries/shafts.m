function e = shafts(B, ~, in)
%SHAFTS Step: the shafts and bearings of the accessory gearbox.
%   e = gbd.agb.entries.shafts(B, res, in) is the trace entry agb.shafts of the result B of
%   gbd.agb.run: for each shaft its diameter, bending moment, fatigue safety, critical speed and
%   the life of its shorter lived bearing: L_10 from the load alone and L_nm with the hot oil, its
%   dirt and, for a roller bearing, the tilt and the clearance. psi is the tilt of the roller
%   bearing. A shaft that is loaded only while the engine starts has no life to calculate.

inputs = {'L', B.L, 'mm', 'iz: agb.gears'
    'n_f,min', in.nf_min, '–', gbd.ui.str('srcnote_agb_design', 'tr')
    'L_10,req', in.L10_req, 'h', 'parametre: L10_req_h'
    'ψ_max', 1000 * gbd.agb.brgRun(in).tilt_max, 'mrad', gbd.ui.str('srcnote_agb_tilt', 'tr')
    'k_cr', in.ncr_margin * in.n_cont_max, '–', gbd.ui.str('srcnote_agb_design', 'tr')};
rows = cell(0, 3);
checks = gbd.trace.noChecks();
lines = {};
names = {{}, {}};
idle = [];
for j = find([B.shafts.own])
    w = B.W.shafts(j);
    x = B.shafts(j);
    s = tag(w);
    inputs = [inputs; {['n_' s], w.n, 'rpm', 'iz: agb.speeds'; ['T_' s], w.T, 'N·m', 'iz: agb.accessories'}]; %#ok<AGROW>
    life = min([x.b.brg.L10h]);
    rows = [rows; {['d_' s], x.s.sh.d_o, 'mm'; ['M_' s], x.s.M, 'N·m'; ['n_f,' s], x.s.sh.n_f, '–'}]; %#ok<AGROW>
    checks = [checks; gbd.trace.check(['n_f,' s], x.s.sh.n_f, '>=', in.nf_min)]; %#ok<AGROW>
    if isfinite(life)
        rows(end + 1, :) = {['L_10,' s], life, 'h'}; %#ok<AGROW>
        checks = [checks; gbd.trace.check(['L_10,' s], life, '>=', in.L10_req)]; %#ok<AGROW>
        full = min([x.b.brg.Lnm, x.b.brg.Lnmr]);        % NaN, the tilt of a ball bearing, is skipped
        rows(end + 1, :) = {['L_nm,' s], full, 'h'}; %#ok<AGROW>
        checks = [checks; gbd.trace.check(['L_nm,' s], full, '>=', in.L10_req)]; %#ok<AGROW>
    else                                    % loaded only while the engine starts
        idle = [idle, w.acc]; %#ok<AGROW>
    end
    roller = x.b.brg(strcmp({x.b.brg.type}, 'cyl_roller'));
    if ~isempty(roller)
        rows(end + 1, :) = {['ψ_' s], 1000 * roller.tilt, 'mrad'}; %#ok<AGROW>
        checks = [checks; gbd.trace.check(['ψ_' s], 1000 * roller.tilt, '<=', 1000 * gbd.agb.brgRun(in).tilt_max)]; %#ok<AGROW>
    end
    rows = [rows; {['n_cr,' s], x.s.n_cr, 'rpm'; ['n_lim,' s], in.ncr_margin * in.n_cont_max * w.n, 'rpm'}]; %#ok<AGROW>
    checks = [checks; gbd.trace.check(['n_cr,' s], x.s.n_cr, '>=', in.ncr_margin * in.n_cont_max * w.n)]; %#ok<AGROW>
    lines{end + 1} = {['n_lim,' s], ['k_cr·n_' s], @(v) v('k_cr') * v(['n_' s])}; %#ok<AGROW>
    label = [s ': ' strjoin({x.b.brg.designation}, ' + ')];
    names{1}{end + 1} = label;
    names{2}{end + 1} = label;
end
words = legend(B);
drive = gbd.calc.shared.say('agbstep_drive');
bearings = gbd.calc.shared.say('agbstep_shafts_bearings');
for k = 1:2
    words{k} = [words{k} ' d: ' drive{k} '. ' bearings{k} ' ' strjoin(names{k}, ', ') '.'];
end
if isempty(lines)
    lines = {{'k_cr', 'k_cr', @(v) v('k_cr')}};
end
meaning = {gbd.calc.shared.say(['agbstep_shafts_' B.takeoff.drive])};
for k = idle(idle > 0)
    meaning{end + 1} = gbd.calc.shared.say('agbstep_shafts_idle', {B.duties(k).name_tr, B.duties(k).name_en}); %#ok<AGROW>
end
e = step('shafts', ['\frac{1}{n_f} = \frac{\sigma_a}{S_e} + \frac{\sigma_m}{S_{ut}},\quad L_{10} = \left(\frac{C}{P}\right)^p ' ...
    '\frac{10^6}{60\,n},\quad L_{nm} = a_{ISO}\,L_{10},\quad n_{cr} \ge k_{cr}\,n'], inputs, rows, checks, ...
    {{'method_1', ''}, {'method_2', ''}, {'method_3', ''}, {'method_4', ''}}, {[{'design_1'}, lines]}, ...
    meaning, words);
end
