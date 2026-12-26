function [rows, notes] = flatRatingRows(F, S, lang)
%FLATRATINGROWS The calculation of a flat rating for an engine, as rows of label and value.
%   [rows, notes] = gbd.ui.flatRatingRows(F, S, lang) with F the flat rating of the values S
%   (gbd.phys.flatRatingOf(S)) and lang 'tr' or 'en' is a struct array with the fields
%     label   the label of the row in lang (dictionary rows flat_row_*)
%     value   its number (a scalar; NaN when it is not known), or a text in lang
%     unit    the unit of the number, '' for a text
%     none    the text in lang a NaN value is shown as: "girilmedi" (not given) for a
%             value that waits for an input, "seçilmedi" (none chosen) for the rating
%             and what follows from it, "yok" (none) for a recommendation there is not;
%             when the engine falls short, that no rating meets the request and what
%             resolves it (flat_none_insufficient)
%     round   the rounding its number is shown with (gbd.ui.fmt 'Round'), inward for a
%             value read off as a bound: 'up' for the smallest rating, 'down' for the
%             largest and the recommended one, the hottest day a rating holds and the
%             power the engine gives on the hottest day (the upper bound of the power
%             the aircraft may need, as its allowed range shows it); 'nearest' otherwise
%     significant   the significant digits its number is shown with: for the ratings
%             the fewest from three that keep the range from crossing once rounded
%             inward (gbd.ui.rangeDigits), as the engine's banner shows them; three for
%             the temperatures; five otherwise
%     number  the number a text of the row is written from, for a reader that writes
%             numbers its own way (the HTML report, six significant digits), to be rounded
%             as round says: the offset from ISA [°C] of the hottest day a rating holds,
%             which its value writes, and the power the engine gives on the hottest day
%             [kW], which its none text writes when the engine falls short
%             (flat_none_insufficient); NaN for the other rows
%   The hottest day a rating holds is a text, ISA+20 °C or ISA−25 °C below ISA
%   (gbd.ui.isaText, three digits rounded down), as the engine's banner writes it.
%   in this order: the state (flat_status_*), the hottest day above ISA and the power the
%   engine gives on it, the smallest and the largest rating, the recommended and the
%   chosen one, the flat-rated power, the hottest day it is held on, the take-off torque,
%   the flat-rated torque limit, the design torque and the drop of the power k. The
%   largest rating is F.pct_hi, the one the input allows; the other derived values are
%   those of S (P_rated_kW, flat_pct_min, T_TO_Nm, T_lim_rated_Nm, T_design_Nm), the
%   others those of F. The engine's page shows them
%   in its panel "Flat rating nedir?", the HTML report under the inputs of step 1.
%   notes holds the text in lang of each note of F.notes (the dictionary row of its code;
%   that of 'flat_beyond_examples' names the largest derating of the real examples). No
%   rows and no notes without an engine (F.engine false).

rows = struct('label', {}, 'value', {}, 'unit', {}, 'none', {}, 'round', {}, 'significant', {}, ...
    'number', {});
notes = {};
if ~F.engine
    return
end
R = F.R;
T = gbd.ui.str(lang);
notes = cell(1, numel(F.notes));
for j = 1:numel(F.notes)
    notes{j} = T.(F.notes{j});
    if strcmp(F.notes{j}, 'flat_beyond_examples')
        notes{j} = sprintf(notes{j}, gbd.ui.fmt(gbd.phys.flatRatingData().pct_examples_max, lang));
    end
end
notGiven = T.flat_not_given;
chosen = T.flat_none_chosen;
none = T.flat_none;
add('flat_row_status', T.(['flat_status_' R.status]), '', '');
add('flat_row_hot_day', value('dT_hot_C'), '°C', notGiven);
add('flat_row_hot_power', R.P_avail_hot, 'kW', notGiven, 'down');
add('flat_row_min', value('flat_pct_min'), '%', notGiven, 'up');
add('flat_row_max', F.pct_hi, '%', notGiven, 'down');
if strcmp(R.status, 'insufficient')         % the range is empty: say so, and what resolves it
    none = sprintf(T.flat_none_insufficient, gbd.ui.fmt(R.P_avail_hot, lang, 'Round', 'down'));
    add('flat_row_rec', R.pct_rec, '%', none, 'down', R.P_avail_hot);
else
    add('flat_row_rec', R.pct_rec, '%', none, 'down');
end
add('flat_row_chosen', F.pct, '%', chosen);
add('flat_row_rated', value('P_rated_kW'), 'kW', notGiven);
if isnan(R.T_corner_new_dT)
    add('flat_row_corner_new', NaN, '°C', chosen, 'down');
else                                       % a day below ISA as ISA−25 °C, as the banner writes it
    add('flat_row_corner_new', gbd.ui.isaText(R.T_corner_new_dT, @(y) gbd.ui.fmt(y, lang, ...
        'Significant', 3, 'Round', 'down')), '', '', 'down', R.T_corner_new_dT);
end
add('flat_row_takeoff_torque', value('T_TO_Nm'), 'N·m', notGiven);
add('flat_row_torque_limit', value('T_lim_rated_Nm'), 'N·m', notGiven);
add('flat_row_design_torque', value('T_design_Nm'), 'N·m', notGiven);
add('flat_row_k', R.k, '1/°C', '');

    function add(id, v, unit, noneText, direction, number)
        if nargin < 5
            direction = 'nearest';
        end
        if nargin < 6
            number = NaN;                   % no text written from a number
        end
        digits = 5;
        if strcmp(unit, '%')
            digits = gbd.ui.rangeDigits(R.pct_min, F.pct_hi, 3);
        elseif strcmp(unit, '°C')
            digits = 3;
        end
        rows(end + 1) = struct('label', T.(id), 'value', v, 'unit', unit, 'none', noneText, ...
            'round', direction, 'significant', digits, 'number', number);
    end

    function x = value(id)
        % The value of id in S, NaN when it is not known.
        x = gbd.params.numberOf(S, id);
    end
end
