function title = drawError(ax, lang, m, d, name, share)
%DRAWERROR The transmission error of the loudest mesh over one tooth, in cruise and at full torque.
%   title = drawError(ax, lang, m, d, name, share) draws into the axes ax the error of the mesh m
%   (gbd.calc.noise.meshes) with its values d (gbd.calc.noise.index) at the share of its torque and
%   at the whole, each less its mean. Returns the title in lang 'tr' or 'en', with the name
%   {tr, en} of the mesh. The texts are in data/strings/noise.csv.

say = @(key) gbd.ui.str(['noise_fig_' key], lang);
[~, D] = gbd.calc.noise.transmissionError(m.g.eps_alpha, m.g.eps_beta, d.c, d.w, d.C_a, d.L);
w = d.w / share;
s = gbd.calc.shared.meshStiffness(m.g, max(w * cos(m.g.alpha_t), 1));
[~, F] = gbd.calc.noise.transmissionError(m.g.eps_alpha, m.g.eps_beta, s.c_ga, w, d.C_a, d.L);
x = [D.phase(end) - 1; D.phase; 1 + D.phase(1)];
round_ = @(e) [e(end); e; e(1)] - mean(e);          % the tooth pitch repeats
hold(ax, 'on');
plot(ax, x, round_(D.e), '-', 'Color', [0.129 0.400 0.674], 'LineWidth', 1.8);
plot(ax, x, round_(F.e), '--', 'Color', [0.902 0.624 0], 'LineWidth', 1.8);
hold(ax, 'off');
grid(ax, 'on');
set(ax, 'XLim', [0 1]);
xlabel(ax, say('error_x'), 'Interpreter', 'none');
ylabel(ax, say('error_y'), 'Interpreter', 'none');
legend(ax, {say('cruise'), say('max')}, 'Location', 'best', 'Interpreter', 'none');
title = sprintf(say('error_title'), name{1 + strcmp(lang, 'en')});
end
