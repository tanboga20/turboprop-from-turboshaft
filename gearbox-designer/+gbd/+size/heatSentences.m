function [play, oil, teeth] = heatSentences(sized, lang)
%HEATSENTENCES What the heat of a design changed at its bearings and at its oil.
%   [play, oil, teeth] = gbd.size.heatSentences(sized, lang): sized is res.R.sized of
%   gbd.size.withRunning, lang 'tr' or 'en'. All are 1xn cells of texts: teeth why the teeth of the
%   lightest design were given up (gbd.size.otherTeeth) and which others were calculated at their
%   temperatures because it got heavier by them (gbd.size.settle), play a text per bearing
%   whose clearance, seat, oil or steel changed or is still not enough, and one for the liners of a housing
%   that gets hotter than their rule has it, oil what was done against scuffing, what it
%   costs, and what is only offered.

w = @(id, varargin) sprintf(gbd.ui.str(id, lang), varargin{:});
n = @(x) gbd.ui.fmt(x, lang, 'Significant', 3);
i = 1 + strcmp(lang, 'en');
word = {'fails', 'unsure', 'steady'};
[play, teeth] = deal(cell(1, 0));
if isfield(sized, 'teeth') && ~isempty(sized.teeth)
    t = sized.teeth;
    if strcmp(t.cause, 'hot_own')           % two masses of one design lie close together
        n4 = @(x) gbd.ui.fmt(x, lang, 'Significant', 4);
        teeth = {w('size_teeth_hot_own', n4(t.value), n4(t.limit))};
    else
        cause = t.cause;
        if strcmp(cause, 'hot_mass') && t.value >= t.limit
            cause = 'hot_other';            % another arrangement, although the first design got no heavier
        end
        teeth = {w(['size_teeth_' cause], gbd.ui.fmtShort(t.value, lang, t.limit), n(t.limit))};
    end
    mass = {n(t.from.mass), n(t.to.mass)};
    if i == 2
        mass = mass([2 1]);
    end
    if strcmp(t.cause, 'hot_mass')
        teeth{2} = w('size_hot_taken', n(t.to.mass));
    elseif ~strcmp(t.cause, 'hot_own')
        teeth{2} = w('size_teeth_taken', mass{:});
        if ~t.proven
            teeth{3} = w('size_teeth_unproven');
        end
    end
end
if isfield(sized, 'hot') && sized.hot.tried + sized.hot.rest > 0
    h = sized.hot;
    if h.tried > 0 && (~h.taken || strcmp(sized.teeth.cause, 'hot_own'))
        teeth{end + 1} = counted('size_hot_none', 'size_hot_one', h.tried);
    end
    if h.rest > 0
        said = {'size_hot_rest', 'size_hot_rest_one'};
        if h.tried == 0
            said = {'size_hot_left', 'size_hot_left_one'};
        end
        teeth{end + 1} = counted(said{:}, h.rest);
        if isfield(h, 'near') && h.near
            teeth{end + 1} = w('size_hot_near');
        end
    end
end
if isfield(sized, 'hot') && sized.hot.taken && sized.hot.rest == 0
    teeth{end + 1} = w('size_hot_open');
end
if isfield(sized, 'liner_T') && ~isempty(sized.liner_T)
    play{1} = w('size_heat_liner', n(max(sized.liner_T(:, 4))), n(gbd.cad.rule('liner_T_hot')));
end
for x = reshape(sized.running, 1, [])
    if isempty(x.class)
        warm(x);
        if x.S(2) > x.S(1)
            v = {n(x.S(1)), n(x.S(2))};
            if i == 2
                v = v([2 1]);
            end
            play{end + 1} = w('size_heat_play', x.name{i}, v{:}, n(x.needed), x.when{i}); %#ok<AGROW>
        elseif x.typed && x.needed >= x.S(2)
            play{end + 1} = w('size_heat_play_typed', x.name{i}, n(x.S(2)), n(x.needed), n(floor(x.needed) + 1)); %#ok<AGROW>
        end
        continue
    end
    warm(x);
    if ~strcmp(x.seat, x.seat_from) && x.hold(2) <= 0
        play{end + 1} = w('size_heat_seat_better', x.name{i}, x.seat_from, x.seat); %#ok<AGROW>
    elseif ~strcmp(x.seat, x.seat_from)
        play{end + 1} = w('size_heat_seat', x.name{i}, x.seat_from, x.seat, n(-x.hold(1)), n(x.hold(2))); %#ok<AGROW>
    end
    if x.hold(2) <= 0 && x.mid > 0
        play{end + 1} = w('size_heat_seat_unsure', x.name{i}, n(-x.hold(2)), n(x.mid)); %#ok<AGROW>
    elseif x.hold(2) <= 0
        play{end + 1} = w('size_heat_seat_open', x.name{i}, n(-x.hold(2)), x.seat); %#ok<AGROW>
    end
    if ~isempty(gbd.therm.special(x.class))
        play{end + 1} = w('size_heat_class_special', x.name{i}, n(x.needed), x.when{i}, x.class); %#ok<AGROW>
    elseif ~strcmp(x.class, x.from)
        play{end + 1} = w('size_heat_class', x.name{i}, x.from, x.class, n(x.needed), x.when{i}, n(x.S(1)), n(x.S(2))); %#ok<AGROW>
    end
    if x.needed >= x.S(2)
        play{end + 1} = w('size_heat_class_open', x.name{i}, x.class, n(x.needed), n(x.S(2))); %#ok<AGROW>
    end
end
if isempty(play)
    play = {w('size_heat_same')};
end
oil = cell(1, 0);
s = sized.scuffing;
if isempty(s) || isnan(s.tried(1).T)
    return
end
[a, z] = deal(s.tried(1), s.tried(s.taken));
if a.pass
    oil = {w('size_oil_enough', n(a.T), n(a.limit))};
elseif ~isempty(s.oil)
    if s.oil.flow > 1
        oil{end + 1} = w('size_oil_more', n(100 * (s.oil.flow - 1)));
    end
    if s.oil.colder_K > 0
        oil{end + 1} = w('size_oil_colder', n(s.oil.colder_K));
    end
    if ~isnan(s.oil.Ra_um)
        oil{end + 1} = w('size_oil_finish', n(s.oil.Ra_um));
    end
    oil{end + 1} = w('size_oil_result', n(a.T), n(a.limit), n(z.T), n(z.limit));
    if all(isfinite([s.Q, s.UA]))           % a cooler that cannot be sized has no value to name
        oil{end + 1} = w('size_oil_cost', n(s.Q(1)), n(s.Q(2)), n(s.UA(1)), n(s.UA(2)));
    end
else
    oil = {w(['size_oil_open' repmat('_mid', 1, ~a.best)], n(a.T), n(a.limit), n(s.tried(2).T), n(s.tried(2).limit))};
end
if a.over || z.over
    oil{end + 1} = w('size_oil_over');
end
if ~z.pass
    oil{end + 1} = w(['size_oil_' word{1 + z.best + z.steady}]);
    if ~isempty(s.offer)
        oil{end + 1} = w('size_oil_offer', n(s.offer.T), n(s.offer.limit));
    elseif z.best
        oil{end + 1} = w('size_oil_none');
    end
end

    function s = counted(many, one, k)
        s = w(one);
        if k > 1
            s = w(many, sprintf('%d', k));
        end
    end

    function warm(x)
        % What the heat of the bearing x asked for: more oil or another steel.
        limit = gbd.calc.bearing.steelLimit(x.steel);
        if x.more_oil(1) > 1
            play{end + 1} = w('size_heat_cooler', x.name{i}, n(x.more_oil(1)), n(x.more_oil(2)), n(x.hot(2)));
        end
        if x.hot(2) > limit
            play{end + 1} = w('size_heat_steel_open', x.name{i}, n(x.hot(2)), n(limit));
        elseif ~strcmp(x.steel, 'normal')
            play{end + 1} = w('size_heat_steel', x.name{i}, n(x.hot(2)), x.steel, n(limit));
        end
    end
end
