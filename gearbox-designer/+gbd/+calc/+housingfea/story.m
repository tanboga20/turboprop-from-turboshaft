function Y = story(in, out)
%STORY What the finite element analysis of the housing does, step by step, for its report.
%   Y = gbd.calc.housingfea.story(in, out) for the inputs in and their result out
%   (gbd.calc.housingfea.compute), with the fields of gbd.calc.tell. The mesh of teeth, the
%   seat and the pair of frequencies closest to their limits are shown. The texts:
%   data/strings/storyhousingfea.csv.

none = {'', ''};
ids = {out.rows.id};
has = @(id) any(strcmp(ids, id)) && isfinite(out.rows(strcmp(ids, id)).value);
value = @(id) out.rows(strcmp(ids, id)).value;
short = @(id) gbd.calc.shared.short(value(id));
s = gbd.calc.step();
if has('nodes')
    s(end + 1) = gbd.calc.step(say('1_title'), say('1_text', value('nodes'), short('mass')));
    s(end + 1) = gbd.calc.step(none, say('1_mesh', short('change')));

    % ---- the seat that gives most
    k = numbered(ids, 'u');
    if ~isempty(k)
        u = arrayfun(@(j) value(sprintf('u%d', j)), k);
        [~, at] = max(u);
        r = out.rows(strcmp(ids, sprintf('u%d', k(at))));
        s(end + 1) = gbd.calc.step(say('2_title'), say('2_text', {r.label_tr, r.label_en}, gbd.calc.shared.short(r.value)));
    end

    % ---- the mesh of teeth that suffers most
    if has('share')
        [K, KHb] = worstMesh(in, out, value('share'));
        s(end + 1) = gbd.calc.step(say('3_title'), say('3_text'));
        if ~isempty(K)
            V = [{'K_{H\beta}', KHb, '–'}, say('KHb')];
            s(end + 1) = gbd.calc.step(none, say('3_share'), ['100 («' K '» - 1)/(«K_{H\beta}» - 1)'], 'share', none, ...
                'Values', V);
        end
    end

    % ---- the stress
    if has('S')
        s(end + 1) = gbd.calc.step(say('4_title'), say('4_text'), '«R_{p0.2}»/(«C_{f}» «\sigma_{v}»)', 'S');
    end

    % ---- the vibration: the closest pair
    m = numbered(ids, 'mode');
    x = numbered(ids, 'exc');
    if ~isempty(m) && ~isempty(x)
        D = abs(arrayfun(@(j) value(sprintf('mode%d', j)), m(:)) ./ arrayfun(@(j) value(sprintf('exc%d', j)), x(:).') - 1);
        [~, i] = min(D(:));
        [i, j] = ind2sub(size(D), i);
        r = out.rows(strcmp(ids, sprintf('exc%d', x(j))));
        s(end + 1) = gbd.calc.step(say('5_title'), say('5_text', m(i), lower1({r.label_tr, r.label_en})), ...
            sprintf('100 abs(«f_{n%d}»/«f_{x%d}» - 1)', m(i), x(j)), '', none, 'Symbol', 'p', 'Unit', '%', 'Label', say('margin'));
    end
end

names = {'mesh_tilt', 'tilt', 'value', 'main'; 'teeth', 'teeth', 'value', 'main'; 'coupling_tilt', 'coupling', 'value', 'main'
    'yield', 'yield', 'safety', 'main'; 'resonance', 'resonance', 'value', 'main'
    'mesh_convergence', 'mesh', 'value', 'side'};
names(:, 2) = cellfun(@(id) say(['name_' id]), names(:, 2), 'UniformOutput', false);
unused = {};
if isempty(in.nmid_rpm)
    unused = {'nmid_rpm'};
end
Y = gbd.calc.tell('storyhousingfea', gbd.calc.shared.verdict(say('part'), out.checks, names), s, ...
    {'mesh_convergence', 'mesh'; 'mesh_tilt', 'tilt'; 'teeth', 'teeth'; 'coupling_tilt', 'coupling'
    'yield', 'yield'; 'resonance', 'resonance'}, unused);
end

function k = numbered(ids, word)
% The numbers of the rows word1, word2, ...
t = regexp(ids, ['^' word '(\d+)$'], 'tokens', 'once');
k = cellfun(@(x) str2double(x{1}), t(~cellfun(@isempty, t)));
end

function [symbol, KHb] = worstMesh(in, out, share)
% The mesh whose load distribution factor uses the share given: the symbol of its row and
% the factor of the sizing beside it.
symbol = '';
KHb = NaN;
ids = {out.rows.id};
for k = numbered(ids, 'KHb')
    r = out.rows(strcmp(ids, sprintf('KHb%d', k)));
    for x = reshape(in.meshes.KHb, 1, [])
        if abs(100 * (r.value - 1) / (x - 1) - share) <= 1e-7 * max(share, 1)
            symbol = r.symbol;
            KHb = x;
            return
        end
    end
end
end

function t = lower1(t)
t = {[lower(strrep(strrep(t{1}(1), 'I', 'ı'), 'İ', 'i')) t{1}(2:end)], [lower(t{2}(1)) t{2}(2:end)]};
end

function t = say(key, varargin)
t = gbd.calc.shared.say(['storyhousingfea_' key], varargin{:});
end
