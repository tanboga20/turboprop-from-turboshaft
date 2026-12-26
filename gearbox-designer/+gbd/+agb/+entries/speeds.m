function e = speeds(B, ~, ~)
%SPEEDS Step: the gear planes and the teeth that give every accessory its speed.
%   e = gbd.agb.entries.speeds(B, res, in) is the trace entry agb.speeds of the result B of
%   gbd.agb.run: the drive gear and the module of each plane, the teeth z_k and the speed n_k
%   of each accessory and its difference δ_k from the speed asked for. P_use is the power of the
%   accessories at the speeds they get.

A = B.duties;
p = B.plan;
inputs = {'n_0', B.takeoff.n, 'rpm', 'iz: agb.takeoff'};
rows = cell(0, 3);
hosts = {{}, {}};
for q = find(~isnan(p.host))
    s = sprintf('p%d', q);
    inputs = [inputs; {['z_' s], p.zd(q), '–', gbd.ui.str('srcnote_agb_search', 'tr'); ...
        ['m_' s], p.m(q), 'mm', gbd.ui.str('srcnote_agb_search', 'tr')}]; %#ok<AGROW>
    rows(end + 1, :) = {['n_' s], p.nd(q), 'rpm'}; %#ok<AGROW>
    w = gbd.calc.shared.say('agbstep_speeds_host_drive', q);
    if p.host(q) > 0
        w = gbd.calc.shared.say('agbstep_speeds_host', q, {A(p.host(q)).name_tr, A(p.host(q)).name_en});
    end
    hosts{1}{end + 1} = w{1};
    hosts{2}{end + 1} = w{2};
end
checks = gbd.trace.noChecks();
lines = {};
for k = 1:numel(A)
    s = sprintf('%d', k);
    n = B.W.shafts(find([B.W.shafts.acc] == k, 1)).n;
    inputs(end + 1, :) = {['n_req,' s], A(k).n, 'rpm', 'iz: agb.accessories'}; %#ok<AGROW>
    if p.at(k) > 0
        d = sprintf('p%d', p.at(k));
        rows(end + 1, :) = {['z_' s], p.z(k), '–'}; %#ok<AGROW>
        lines{end + 1} = {['n_' s], ['n_' d '·z_' d '/z_' s], ...
            @(v) v(['n_' d]) * v(['z_' d]) / v(['z_' s])}; %#ok<AGROW>
    end
    dn = 100 * abs(n / A(k).n - 1);
    rows = [rows; {['n_' s], n, 'rpm'; ['δ_' s], dn, '%'}]; %#ok<AGROW>
    lines{end + 1} = {['δ_' s], ['100·|n_' s '/n_req,' s ' - 1|'], ...
        @(v) 100 * abs(v(['n_' s]) / v(['n_req,' s]) - 1)}; %#ok<AGROW>
    checks(end + 1, 1) = gbd.trace.check(['δ_' s], dn, '<=', 100 * (A(k).n_hi / A(k).n - 1) + 1e-9); %#ok<AGROW>
end
rows(end + 1, :) = {'P_use', B.losses.P_acc / 1000, 'kW'};
e = step('speeds', 'm_p\,z_k\,n_k = m_p\,z_p\,n_p,\quad n_k = n_p\,\frac{z_p}{z_k},\quad \delta_k = 100\left|\frac{n_k}{n_{req,k}} - 1\right|', ...
    inputs, rows, checks, {{'method_1', 'n_k = n_p·z_p/z_k'}, {'method_2', ''}, {'method_3', ''}}, ...
    {[{'design_1'}, lines]}, {{strjoin(hosts{1}, ' '), strjoin(hosts{2}, ' ')}, ...
    gbd.calc.shared.say(['agbstep_speeds_idlers_' char('0' + min(B.W.idlers, 1))], B.W.idlers)}, legend(B));
end
