function e = entry(in, L, sized)
%ENTRY The step of the trace that says which shafts got other diameters, why and by how much.
%   e = gbd.size.entry(in, L, sized): in the sizing inputs, L the design with the sized
%   shafts and sized what gbd.size.apply returns. e is the entry 'layout.sizes'; it is empty when
%   every shaft keeps the diameters of the search. Inputs: per shaft that
%   changed or that misses a condition the diameters its strength asks for (d_o,<x>,0 and
%   d_i,<x>,0) and those of the design, and the estimate the search listed the design with (m_total,1)
%   when that is another one than before the change (m_total,0). Outputs: how many times its second moment of area grew
%   (k_I,<x>), its deflection, its tilt, the stress below its spline and the distance of the torsion after the change, and the mass
%   before and after. Checks: the conditions that hold now. One that does not hold is no check,
%   because the design is a valid one: the meaning says it with its value, its limit and the next
%   thing to try. Texts: data/strings/size.csv.

e = [];
if isempty(sized.records)
    return
end
T = sized.table(arrayfun(@(t) ~isempty(t.causes) || any(t.from ~= t.to), sized.table));
src = ['iz: layout.shafts (' gbd.ui.str('srcnote_size_strength', 'tr') ')'];
[inputs, rows] = deal(cell(0, 4), cell(0, 3));
checks = gbd.trace.noChecks();
rel = cell(1, 0);
for t = reshape(T, 1, [])
    x = t.tag;
    [a, b] = deal(['d_o,' x], ['d_i,' x]);
    inputs = [inputs; {[a ',0'], t.from(1), 'mm', src; [b ',0'], t.from(2), 'mm', src
        a, t.to(1), 'mm', 'iz: layout.shafts'; b, t.to(2), 'mm', 'iz: layout.shafts'}]; %#ok<AGROW>
    k = ['k_I,' x];
    rows(end + 1, :) = {k, (t.to(1)^4 - t.to(2)^4) / (t.from(1)^4 - t.from(2)^4), '–'}; %#ok<AGROW>
    rel{end + 1} = {word('size_design_i', 'tr', t.name{1}), word('size_design_i', 'en', t.name{2}), ...
        {k, sprintf('(%s⁴ − %s⁴)/(%s,0⁴ − %s,0⁴)', a, b, a, b), ...
        @(v) (v(a)^4 - v(b)^4) / (v([a ',0'])^4 - v([b ',0'])^4)}}; %#ok<AGROW>
    for c = {'deflection', ['y_' x], 'mm'; 'tilt', ['ψ_' x], 'mrad'; 'core', ['τ_' x], 'MPa'}'
        if ~any(strcmp(t.causes, c{1})) || isnan(t.values.(c{1})(2))
            continue
        end
        value = t.values.(c{1});
        inputs(end + 1, :) = {[c{2} ',lim'], value(3), c{3}, gbd.ui.str(['srcnote_size_' c{1}], 'tr')}; %#ok<AGROW>
        rows(end + 1, :) = {c{2}, value(2), c{3}}; %#ok<AGROW>
        checks = held(checks, c{2}, value(2), '<=', value(3));
    end
end
turn = sized.torsion;
if ~any(isnan(turn))
    rows(end + 1, :) = {'u_a', turn(2), '%'};
    inputs(end + 1, :) = {'u_a,max', turn(3), '%', gbd.ui.str('srcnote_size_torsion', 'tr')};
    checks = held(checks, 'u_a', turn(2), '<=', turn(3));
end
inputs(end + 1, :) = {'m_total,0', sized.mass_from, 'kg', src};
listed = isfield(sized, 'mass_listed') && sized.mass_listed ~= sized.mass_from;
if listed                                   % the estimate the step of the choice shows
    inputs(end + 1, :) = {'m_total,1', sized.mass_listed, 'kg', ...
        ['iz: select (' gbd.ui.str('srcnote_size_listed', 'tr') ')']};
end
rows = [rows; {'m_total', L.mass.total, 'kg'; 'Δm', L.mass.total - sized.mass_from, 'kg'}];
rel{end + 1} = {word('size_design_mass', 'tr'), word('size_design_mass', 'en'), ...
    {'Δm', 'm_total − m_total,0', @(v) v('m_total') - v('m_total,0')}};
assumed = {'size_assume_search', 'size_assume_listed'};
G = {guideOf('tr'), guideOf('en')};
source_tr = ['Dudley''s Handbook of Practical Gear Design and Manufacture, 4. baskı, bölüm 7, PDF s. 11 (dişlinin sehimi); ' ...
    'ISO 16281:2025, bölüm 4.3 (rulmandaki eğim); Budynas ve Nisbett, Shigley''s Mechanical Engineering Design, ' ...
    '11. baskı, Tablo A-9 (milin eğilmesi); ISO 4156-1:2021, A.4 (kama dişlerinin dibindeki çap)'];
source_en = ['Dudley''s Handbook of Practical Gear Design and Manufacture, 4th edition, chapter 7, PDF p. 11 (deflection of the gear); ' ...
    'ISO 16281:2025, section 4.3 (tilt in the bearing); Budynas and Nisbett, Shigley''s Mechanical Engineering Design, ' ...
    '11th edition, Table A-9 (bending of the shaft); ISO 4156-1:2021, A.4 (diameter at the root of the spline teeth)'];
INERTIA = 'I = π/64·(d_o⁴ − d_i⁴)';
e = gbd.trace.entry('layout.sizes', word('size_title', 'tr'), word('size_title', 'en'), ...
    ['I = \frac{\pi}{64}\left(d_o^4 - d_i^4\right),\quad y,\ \psi \propto \frac{1}{I},\quad k \propto I,\quad ' ...
     'y \le y_{lim},\ \psi \le \psi_{lim},\ u_a = \frac{T_a}{T_{a,max}} \le 1'], ...
    gbd.trace.inTable(inputs), gbd.trace.outTable(rows), source_tr, source_en, ...
    checks, word('size_note', 'tr', INERTIA), word('size_note', 'en', INERTIA), G{:});

    function g = guideOf(lang)
        n = @(x) gbd.ui.fmt(x, lang, 'Significant', 4);
        w = @(id, varargin) word(id, lang, varargin{:});
        lim = gbd.size.limits();
        method = {[w('size_method_i') newline 'I = π·(d_o⁴ − d_i⁴)/64'], w('size_method_deflection', n(lim.deflection)), ...
            w('size_method_tilt', n(lim.tilt)), w('size_method_bearing'), ...
            [w('size_method_core', 'D_i') newline 'τ = 16·T·D_i/(π·(D_i⁴ − d_i⁴))'], w('size_method_nose')};
        if any(arrayfun(@(t) isfield(t.values, 'box'), sized.table))
            method{end + 1} = w('size_method_box');
        end
        if ~any(isnan(turn))
            method{end + 1} = w('size_method_torsion', n(turn(3)));
        end
        method{end + 1} = w('size_method_least', lim.rounds);
        g = gbd.trace.guide(w('size_purpose'), method, gbd.trace.guideCalc(gbd.trace.guideValues(inputs, rows), rel, lang), ...
            [gbd.size.sentences(sized, lang), gbd.size.steelWay(sized, in, lang)], w('size_next'), {w('size_assume_thin', n(lim.thin)), w(assumed{1 + listed})});
    end
end

function checks = held(checks, name, value, op, limit)
% The checks with one more when it holds.
c = gbd.trace.check(name, value, op, limit);
if c.pass
    checks = [checks; c];
end
end

function s = word(id, lang, varargin)
s = gbd.ui.str(id, lang);
if ~isempty(varargin)
    s = sprintf(s, varargin{:});
end
end
