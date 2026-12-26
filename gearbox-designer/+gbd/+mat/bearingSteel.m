function B = bearingSteel(res)
%BEARINGSTEEL What the bearings of a design are made of, for the page of the materials.
%   B = gbd.mat.bearingSteel(res) for a gbd.run result with a design is a struct array, one element for the
%   bearings of the shafts and one for those inside the planets (none where the design has no planets or
%   plain ones):
%     input        the id of its input ('shaft_brg_steel', 'planet_steel')
%     id           the steel, one of gbd.calc.bearing.steel
%     name_tr/en   which bearings
%     steel_tr/en  the steel
%     roller, ball   what the calculation multiplies the fatigue life of a roller bearing and of a ball
%                  bearing with (gbd.arch.steelFactors), 1 for catalogue steel; ball NaN for the planets
%     text_tr/en   one sentence that says so
%     source       the documents, '' where no factor is taken from one
%   How clean the steel is sets the fatigue life. Which steel the rings are of sets how hot they may get:
%   that is the input mat_race, and gbd.mat.conditions asks that the two go together.

B = struct('input', {}, 'id', {}, 'name_tr', {}, 'name_en', {}, 'steel_tr', {}, 'steel_en', {}, 'roller', {}, 'ball', {}, ...
    'text_tr', {}, 'text_en', {}, 'source', {});
if ~isstruct(res) || ~isfield(res, 'R') || ~isfield(res.R, 'best') || isempty(res.R.best)
    return
end
run = gbd.arch.brgRun(res.params);
a = gbd.arch.steelFactors(res.params);
A = gbd.arch.parts(res).planetary;
rolls = ~isempty(A) && any(arrayfun(@(x) ~gbd.arch.stage.isPlain(x.ref.brg), A));
for k = 1:1 + rolls
    if k == 1
        [input, id, name, x] = deal('shaft_brg_steel', char(run.steel), 'steel_shaft', [a.roller, a.ball]);
    else
        [input, id, name, x] = deal('planet_steel', char(run.planet_steel), 'steel_planet', [a.planet, NaN]);
    end
    s = gbd.calc.bearing.steel(id, 'cyl_roller', run.steel_a);
    n = gbd.calc.shared.say(['matpage_' name]);
    switch id
        case 'catalogue'
            t = gbd.calc.shared.say('matpage_steel_same');
        case 'own'
            t = gbd.calc.shared.say('matpage_steel_own', gbd.calc.shared.short(x(1)));
        otherwise
            t = gbd.calc.shared.say('matpage_steel_rollers', gbd.calc.shared.short(x(1)));
            if k == 1
                t = gbd.calc.shared.say('matpage_steel_both', gbd.calc.shared.short(x(1)), gbd.calc.shared.short(x(2)));
            end
    end
    B(k) = struct('input', input, 'id', id, 'name_tr', n{1}, 'name_en', n{2}, 'steel_tr', s.name_tr, 'steel_en', s.name_en, ...
        'roller', x(1), 'ball', x(2), 'text_tr', t{1}, 'text_en', t{2}, ...
        'source', gbd.calc.bearing.steelText(id, 'cyl_roller', run.steel_a).source);
end
end
