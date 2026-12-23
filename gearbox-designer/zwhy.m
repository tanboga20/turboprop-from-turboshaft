function zwhy(n)
% every train of an engine with the bolts and pins it finds, and pictures of four of them
global ZZ
addpath('tests'); addpath(pwd); [~, ~] = mkdir('ci_out');
try
    ZZ = {};
    r = gbd.run(gbd.accept.inputsOf(n));
    A = gbd.agb.list(gbd.agb.defaults(n), r);
    b = gbd.agb.zrun(r, A);
    fprintf('@@ %s found %d ok %d %s\n', n, b.found, b.ok, b.msg_en);
    Y = ZZ{1}.site; fprintf('@@ nose D %.1f length %.1f ribs %.1f flange %.1f\n', Y.nose.D, Y.nose.length, Y.nose.ribs, Y.flange);
    kg = cellfun(@(q) q.kg, ZZ); S = cellfun(@(q) q.M.S, ZZ); S(isnan(S)) = -1;
    pins = cellfun(@(q) ~strcmp(q.M.pins.state, 'none'), ZZ);
    [~, i] = min(kg); [~, j] = max(S); k = [i j find(pins, 1) numel(ZZ)];
    for q = unique(k), picture(ZZ{q}, sprintf('ci_out/%s_%03d.png', n, q), q); end
    res = r; save(['ci_out/why_' n '.mat'], 'ZZ', 'res');
catch e
    fprintf('@@ %s ERROR %s\n', n, strrep(getReport(e, 'extended', 'hyperlinks', 'off'), newline, ' | '));
end
end

function picture(q, file, k)
f = figure('Visible', 'off', 'Position', [0 0 1000 1000], 'Color', 'w'); ax = axes(f); hold(ax, 'on'); axis(ax, 'equal'); grid(ax, 'on');
c = @(x, y, r, varargin) plot(ax, x + r * cosd(0:4:360), y + r * sind(0:4:360), varargin{:});
P = q.P; L = q.L; W = q.W; M = q.M;
for o = P.layout.cast.circles.', c(o(1), o(2), o(3) / 2, 'k-', 'LineWidth', 1.5); end
c(0, 0, P.layout.cast.zones(end, 3) / 2, 'k--');
for s = q.site.keep, if strcmp(s.side, L.take.side), c(s.xy(1), s.xy(2), s.r, 'm-'); end, end
for o = q.site.bosses.', c(o(1), o(2), o(3) / 2, 'm:'); end
for p = P.parts(startsWith({P.parts.id}, 'brg_')), for t = reshape(p.instances, 1, []), if t.t(3) < 0, c(t.t(1), t.t(2), p.bearing.D / 2, 'c-'); end, end, end
for o = L.circles.', c(o(1), o(2), o(3) / 2, 'b-'); end
for g = W.gears, xy = W.shafts(g.shaft).xy; c(xy(1), xy(2), (g.z + 2) * g.mn / 2, 'Color', [.6 .6 .6]); end
for x = L.shaft
    D = x.d; if ~isempty(x.brg), D = max([x.brg.D]); end
    c(x.xy(1), x.xy(2), D / 2, 'g-');
    if x.acc > 0, st = 'r-'; if x.pad.far, st = 'r--'; end, c(x.xy(1), x.xy(2), max(q.A(x.acc).D, x.pad.f.outline) / 2, st); end
end
col = {'b.', 'g.', 'r.', 'k+'};
for i = 1:numel(M.zp), if ~isempty(M.zp{i}), plot(ax, M.zp{i}(:, 1), M.zp{i}(:, 2), col{i}, 'MarkerSize', 16 - 3 * i); end, end
if ~isempty(M.bolts), plot(ax, M.bolts(:, 1), M.bolts(:, 2), 'ko', 'MarkerSize', 11, 'LineWidth', 1.5); end
title(ax, sprintf('%d: %s %s kg %.2f, %s %dx%s S %.2f pins %s | %s', k, q.t.id, q.t.side, q.kg, M.state, numel(M.kind), M.thread, M.S, M.pins.state, M.zz), 'Interpreter', 'none');
print(f, file, '-dpng', '-r90'); close(f);
end
