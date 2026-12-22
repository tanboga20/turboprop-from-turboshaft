function e = necks(B, ~, ~)
%NECKS Step: the shear neck of every accessory.
%   e = gbd.agb.entries.necks(B, res, in) is the trace entry agb.necks of the result B of
%   gbd.agb.run: the diameter of each neck, the torques between which it breaks, and the
%   static torque the train behind it holds (gbd.agb.neck, gbd.agb.quill).

A = B.duties;
mat = gbd.agb.quillSteel();
note = gbd.ui.str('srcnote_agb_steel', 'tr');
inputs = {'τ_u', mat.tau_u_ratio * mat.su, 'MPa', note
    'k_τ', mat.scatter, '–', note
    'Δd', mat.tol, 'mm', note};
rows = cell(0, 3);
checks = gbd.trace.noChecks();
lines = {};
for k = 1:numel(A)
    a = A(k);
    q = a.q.neck;
    s = sprintf('%d', k);
    inputs(end + 1, :) = {['T_' s], a.T, 'N·m', 'iz: agb.accessories'}; %#ok<AGROW>
    rows = [rows; {['d_' s], q.d, 'mm'; ['T_lo,' s], q.T_lo, 'N·m'; ['T_hi,' s], q.T_hi, 'N·m'; ...
        ['T_st,' s], q.T_train, 'N·m'; ['n_f,' s], q.n_f, '–'}]; %#ok<AGROW>
    lines{end + 1} = {['T_lo,' s], ['π·(d_' s ' - Δd)^3·(1 - k_τ)·τ_u/16000'], ...
        @(v) pi * (v(['d_' s]) - v('Δd'))^3 * (1 - v('k_τ')) * v('τ_u') / 16000}; %#ok<AGROW>
    lines{end + 1} = {['T_hi,' s], ['π·(d_' s ' + Δd)^3·(1 + k_τ)·τ_u/16000'], ...
        @(v) pi * (v(['d_' s]) + v('Δd'))^3 * (1 + v('k_τ')) * v('τ_u') / 16000}; %#ok<AGROW>
    least = 1.5 * a.T;
    if a.starter
        least = a.T;                        % its full torque lasts for seconds only
    end
    checks = [checks; gbd.trace.check(['T_lo,' s], q.T_lo, '>=', least); ...
        gbd.trace.check(['T_hi,' s], q.T_hi, '<=', q.T_train * (1 + 1e-12))]; %#ok<AGROW>
end
e = step('necks', ['T_{lo} = \frac{\pi (d - \Delta d)^3 (1 - k_\tau)\,\tau_u}{16000},\quad ' ...
    'T_{hi} = \frac{\pi (d + \Delta d)^3 (1 + k_\tau)\,\tau_u}{16000},\quad 1.5\,T \le T_{lo} \le T_{hi} \le T_{st}'], ...
    inputs, rows, checks, {{'method_1', ''}, {'method_2', ''}, {'method_3', ''}}, {[{'design_1'}, lines]}, ...
    {gbd.calc.shared.say(['agbstep_necks_' B.isolation])}, legend(B));
end
