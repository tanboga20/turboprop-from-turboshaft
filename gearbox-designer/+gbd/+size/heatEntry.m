function e = heatEntry(sized)
%HEATENTRY The step of the trace that says what the heat asks of the bearings and of the oil.
%   e = gbd.size.heatEntry(sized): sized is res.R.sized of gbd.size.withRunning. e is the entry
%   'layout.heat', empty without temperatures. Inputs: per rolling bearing the clearance that was
%   given (S,<x>,0) and the clearance the worst operating point takes (ΔS,<x>). Outputs: the
%   smallest clearance it gets (S,<x>) and what the worst point leaves of the interference of its
%   inner ring (I,<x>). Checks: S > ΔS and I > 0 where they hold. One that does not hold is no
%   check, because the design is a valid one: the meaning says it with its values and the next
%   thing to try, as it says what was done for the teeth (gbd.size.scuffing) and why they are not
%   those of the lightest design (gbd.size.otherTeeth). Texts: data/strings/size.csv.

e = [];
if ~isfield(sized, 'running') || isempty(sized.running)
    return
end
R = sized.running;
[inputs, rows] = deal(cell(0, 4), cell(0, 3));
rel = cell(1, 0);
checks = gbd.trace.noChecks();
for k = 1:numel(R)
    x = R(k);
    tag = regexprep(x.key, '_(\w+)$', ',$1');
    from = 'parametre: brg_class';
    if isempty(x.class)
        from = 'parametre: planet_play_um';
    end
    inputs = [inputs; {['S_' tag ',0'], x.S(1), 'µm', from; ['ΔS_' tag], x.needed, 'µm', ...
        gbd.ui.str('srcnote_size_heat', 'tr')}]; %#ok<AGROW>
    rows(end + 1, :) = {['S_' tag], x.S(2), 'µm'}; %#ok<AGROW>
    [a, b] = deal(['S_' tag], ['ΔS_' tag]);
    rel{end + 1} = {sprintf(gbd.ui.str('size_heat_design', 'tr'), x.name{1}), ...
        sprintf(gbd.ui.str('size_heat_design', 'en'), x.name{2}), ...
        {['S_' tag ',min'], [a ' − ' b], @(v) v(a) - v(b), 'µm'}}; %#ok<AGROW>
    c = gbd.trace.check(['S_' tag], x.S(2), '>', x.needed);
    if c.pass
        checks = [checks; c]; %#ok<AGROW>
    end
    if ~isnan(x.hold(2))
        rows(end + 1, :) = {['I_' tag], x.hold(2), 'µm'}; %#ok<AGROW>
        c = gbd.trace.check(['I_' tag], x.hold(2), '>', 0);
        if c.pass
            checks = [checks; c]; %#ok<AGROW>
        end
    end
end
G = {guideOf('tr'), guideOf('en')};
e = gbd.trace.entry('layout.heat', gbd.ui.str('size_heat_title', 'tr'), gbd.ui.str('size_heat_title', 'en'), ...
    'S = S_0 - \Delta S > 0', gbd.trace.inTable(inputs), gbd.trace.outTable(rows), ...
    ['Schaeffler medias, silindirik makaralı ve dört nokta temaslı bilyalı rulmanlar (boşluk sınıfları); ' ...
    'JTEKT, Bearing knowledge, Tablo 10-8 (makaralıların karşılaştırması); bu uygulamanın sıcaklık sayfası (ΔS)'], ...
    ['Schaeffler medias, cylindrical roller and four-point contact ball bearings (clearance classes); ' ...
    'JTEKT, Bearing knowledge, Table 10-8 (comparison of the rollers); the temperature page of this app (ΔS)'], ...
    checks, gbd.ui.str('size_heat_note', 'tr'), gbd.ui.str('size_heat_note', 'en'), G{:});

    function g = guideOf(lang)
        w = @(id) gbd.ui.str(id, lang);
        method = {[w('size_heat_method_play') newline 'S = S_0 − ΔS > 0'], w('size_heat_method_class'), w('size_heat_method_seat'), ...
            w('size_heat_method_steel')};
        if any(cellfun(@isempty, {R.class}))
            method{end + 1} = w('size_heat_method_planet');
        end
        method{end + 1} = w('size_heat_method_oil');
        [play, oil, teeth] = gbd.size.heatSentences(sized, lang);
        g = gbd.trace.guide(w('size_heat_purpose'), method, ...
            gbd.trace.guideCalc(gbd.trace.guideValues(inputs, rows), rel, lang), [teeth, play, oil], w('size_heat_next'), {w('size_heat_assume')});
    end
end
