function C = conditions(part, id, S, figure)
%CONDITIONS What a material has to keep for a part, each with its value and its limit.
%   C = gbd.mat.conditions(part, id, S, figure) for a component of the inputs of materials
%   (gbd.mat.inputs), a grade, the values S of the registry and the mass figure of the grade
%   (gbd.mat.massFigure). Struct array:
%     id          'temperature'  the oil that leaves the gearbox (T_oil_out_C; for the
%                                bearings T_brg_C) against the highest temperature of the grade. After
%                                a design the warmest of these parts in it (S.mat_seen, gbd.mat.review).
%                                Where no source gives one, the tempering temperature; where
%                                that is missing too, the lowest one of the grades with the same
%                                metal and heat treatment, an assumption
%                 'surface'      gear and pin: at least 58 HRC; ring: carburized or nitrided
%                 'spline'       shaft and carrier carry splines: gbd.mat.data('uses') has to know the
%                                grade as a spline that flew, was tested or designed
%                 'steel'        race: the grade is the one whose life factor the bearings have
%                                (shaft_brg_steel, planet_steel; gbd.calc.bearing.steel). Not asked
%                                where they have catalogue steel or a factor of the user's own
%                 'values'       the strengths and moduli the calculation takes are known
%                                (gbd.mat.missing)
%                 'size'         shaft: some shaft up to the largest diameter is strong enough
%                 'making'       only where a design has shown a finding of the production with it
%                                (S.mat_seen): the text names it
%                 'tilt'         carrier, only where a design has shown that the pins lean too far in it
%                 'seat'         housing, only where a design has shown that a bearing liner finds no fit in it
%     text_tr/en  the condition with its value and its limit
%     value, limit   numbers, NaN where there is none or nobody gives it
%     margin      the part of the limit that is left; NaN without numbers
%     pass        true only when the condition is known to hold
%     sure        false where it holds with the best estimate of the temperature only and not with
%                 the coefficients that make the part warmest; else pass
%   58 HRC is the least hardness of a rolling bearing (NASA TN D-6632, 1972, introduction): the
%   rollers run on the pin itself. The app asks the same of the flanks, as an assumption.

C = struct('id', {}, 'text_tr', {}, 'text_en', {}, 'value', {}, 'limit', {}, 'margin', {}, 'pass', {}, 'sure', {});
G = gbd.mat.data('grades');
g = G(G.id == string(id), :);

T = 100;
if strcmp(part, 'race')
    T = 120;
end
x = {'T_oil_out_C', 'T_brg_C'};
x = x{1 + strcmp(part, 'race')};
if isfield(S, x) && ~isempty(S.(x)) && ~isnan(S.(x))
    T = S.(x);
end
seen = [];
top = T;
if isfield(S, 'mat_seen') && isfield(S.mat_seen, part)
    seen = S.mat_seen.(part);
    [T, top] = deal(max(T, seen.T_C), max(T, seen.T_hi_C));
end
[most, key] = gbd.mat.highest(id);
add('temperature', key, T, most, (most - T) / most, most >= T);
if C(end).pass && top > most
    t = gbd.calc.shared.say('materials_check_unsure', round(T), round(most), round(top));
    [C(end).text_tr, C(end).text_en] = deal(t{:});
    [C(end).sure, C(end).margin] = deal(false, (most - top) / most);
end

switch part
    case {'gear', 'pin'}
        H = gbd.mat.value(id, 'case_HRC_lo', 20);
        if isnan(H) && g.treatment == "through"
            H = gbd.mat.value(id, 'core_HRC_lo', 20);     % hard all through
        end
        add('surface', 'hard', H, 58, (H - 58) / 58, H >= 58);
    case 'ring'
        ok = ismember(g.treatment, ["carburize", "nitride"]);
        add('surface', 'case', NaN, NaN, NaN, ok);
    case {'shaft', 'carrier'}
        U = gbd.mat.data('uses');
        u = U(U.component == "spline" & U.grade == string(id), :);
        ok = ~isempty(u) && ismember(u.status, ["flown", "tested", "designed"]);
        add('spline', 'spline', NaN, NaN, NaN, ok);
end
if strcmp(part, 'race')
    of = struct('cevm', '52100', 'vimvar', 'M50');         % what the published life factors were given for
    took = {};
    for f = {'shaft_brg_steel', 'planet_steel'}
        if isfield(S, f{1}) && isfield(of, char(S.(f{1})))
            took{end + 1} = of.(char(S.(f{1}))); %#ok<AGROW>
        end
    end
    if ~isempty(took)
        add('steel', 'steel', NaN, NaN, NaN, any(strcmp(id, took)));
    end
end
lost = gbd.mat.missing(part, id);
add('values', 'values', NaN, NaN, NaN, isempty(lost));
if strcmp(part, 'shaft') && ~isnan(figure)
    add('size', 'size', NaN, NaN, NaN, isfinite(figure));
end
if ~isempty(seen)
    k = find(strcmp(seen.grade, id), 1);
    for f = {'making', 'tilt', 'seat', 'fatigue'}
        if ~isempty(k) && ~isempty(seen.([f{1} '_tr']){k})
            C(end + 1) = struct('id', f{1}, 'text_tr', seen.([f{1} '_tr']){k}, 'text_en', seen.([f{1} '_en']){k}, ...
                'value', NaN, 'limit', NaN, 'margin', NaN, 'pass', false, 'sure', false); %#ok<AGROW>
            if strcmp(f{1}, 'fatigue')
                [C(end).value, C(end).limit] = deal(seen.safe(k), seen.safe_least);
                C(end).margin = C(end).value / C(end).limit - 1;
            end
        elseif ~isempty(k) && strcmp(f{1}, 'fatigue') && ~isnan(seen.safe(k))
            add('fatigue', 'fatigue', round(seen.safe(k), 2), seen.safe_least, seen.safe(k) / seen.safe_least - 1, true);
            if ~(seen.safe_bare(k) >= seen.safe_least)      % only with the treatments of its pin bores
                t = gbd.calc.shared.say('materials_check_fatigue_cured', round(seen.safe(k), 2), round(seen.safe_bare(k), 2), ...
                    seen.safe_least);
                [C(end).text_tr, C(end).text_en] = deal(t{:});
            end
        end
    end
end

    function add(name, key, value, limit, margin, pass)
        % One condition: its text says whether it holds, does not hold or is not known.
        word = 'yes';
        if ~pass
            word = 'no';
            if isnan(value + limit) && any(strcmp(key, {'like', 'hard'}))
                word = 'unknown';
            end
        end
        x = num2cell([value, limit]);
        if isnan(value + limit)
            x = {};
        end
        t = gbd.calc.shared.say(['materials_check_' key '_' word], x{:});
        C(end + 1) = struct('id', name, 'text_tr', t{1}, 'text_en', t{2}, 'value', value, 'limit', limit, ...
            'margin', margin, 'pass', logical(pass), 'sure', logical(pass));
    end
end
