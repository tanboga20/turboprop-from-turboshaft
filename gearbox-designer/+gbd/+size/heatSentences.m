function [play, oil] = heatSentences(sized, lang)
%HEATSENTENCES What the heat of a design changed at its bearings and at its oil.
%   [play, oil] = gbd.size.heatSentences(sized, lang): sized is res.R.sized of
%   gbd.size.withRunning, lang 'tr' or 'en'. Both are 1xn cells of texts: play a text per bearing
%   whose clearance changed or is still too small, oil what was done against scuffing, what it
%   costs, and what is only offered.

w = @(id, varargin) sprintf(gbd.ui.str(id, lang), varargin{:});
n = @(x) gbd.ui.fmt(x, lang, 'Significant', 3);
i = 1 + strcmp(lang, 'en');
play = cell(1, 0);
for x = reshape(sized.running, 1, [])
    if isempty(x.class)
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
    if ~strcmp(x.seat, x.seat_from)
        play{end + 1} = w('size_heat_seat', x.name{i}, x.seat_from, x.seat, n(-x.hold(1)), n(x.hold(2))); %#ok<AGROW>
    end
    if x.hold(2) <= 0
        play{end + 1} = w('size_heat_seat_open', x.name{i}, n(-x.hold(2)), x.seat); %#ok<AGROW>
    end
    if ~strcmp(x.class, x.from)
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
[a, z] = deal(s.tried(1), s.tried(max([1, find([s.tried.pass], 1, 'last')])));     % the last that passes is the one taken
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
    oil{end + 1} = w('size_oil_result', n(a.T), n(z.T), n(z.limit));
    oil{end + 1} = w('size_oil_cost', n(s.Q(1)), n(s.Q(2)), n(s.UA(1)), n(s.UA(2)));
else
    oil = {w('size_oil_open', n(a.T), n(a.limit), n(s.tried(2).T))};
    if isempty(s.offer)
        oil{end + 1} = w('size_oil_none');
    else
        oil{end + 1} = w('size_oil_offer', n(s.offer.T), n(s.offer.limit));
    end
end
end
