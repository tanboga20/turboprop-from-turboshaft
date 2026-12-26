function [C, note] = massRows(res)
%MASSROWS The mass of the accessory gearbox as every output shows it.
%   [C, note] = gbd.agb.massRows(res) for a design whose field agb holds the result of
%   gbd.agb.run. C is an nx2 cell: what it is and its value, each as {tr, en}. The mass of the
%   drawn parts comes first (gbd.agb.drawn), beside it the estimate of the search and the
%   difference, last both gearboxes together. note {tr, en} says what the values are; for a box that
%   fails, first why and what to do. The HTML
%   report, the workbook and the package take their rows from here. C is 0x2 without a box.

C = cell(0, 2);
note = {'', ''};
if ~isfield(res, 'agb') || ~isstruct(res.agb) || ~isfield(res.agb, 'drawn') || isempty(res.agb.drawn)
    return
end
D = res.agb.drawn;
note = gbd.calc.shared.say('agb_mass_note');
say = @(key) gbd.calc.shared.say(['agb_mass_' key]);
kg = @(x) strcat(number(x, 2), {' kg'});
if D.known
    C(end + 1, :) = {say('box'), kg(D.total)};
    if D.longer_kg > 5e-3
        C(end + 1, :) = {say('longer'), kg(D.longer_kg)};
    end
    C(end + 1, :) = {say('estimate'), kg(D.estimate)};
    C(end + 1, :) = {say('delta'), strcat(signed(D.delta, 2), {' kg ('}, percent(D.pct), {')'})};
else
    C(end + 1, :) = {say('estimate'), kg(D.estimate)};
    note = gbd.calc.shared.say('agb_mass_note_0');
end
C(end + 1, :) = {say('both'), kg(D.both)};
if ~res.agb.ok                              % what it fails and what to do
    note = strcat({res.agb.msg_tr, res.agb.msg_en}, {' '}, note);
end
end

function t = number(x, n)
t = {gbd.ui.fmt(x, 'tr', 'Decimals', n), gbd.ui.fmt(x, 'en', 'Decimals', n)};
end

function t = signed(x, n)
sign_ = {'+', '−'};
t = strcat(sign_(1 + (x < 0)), number(abs(x), n));
end

function t = percent(x)
% With the sign in front of the number and the per cent sign where the language has it.
s = signed(x, 0);
t = {[s{1}(1) '%' s{1}(2:end)], [s{2} ' %']};
end
