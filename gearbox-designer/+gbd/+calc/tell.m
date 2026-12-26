function Y = tell(prefix, lead, steps, meaning, unused)
%TELL The story of a calculation put together from its parts (the story of a calculator).
%   Y = gbd.calc.tell(prefix, lead, steps, meaning, unused) has the fields
%     lead_tr, lead_en         the answer in one to three sentences, from lead {tr, en}
%     purpose_tr, purpose_en   what the calculation answers, a paragraph per cell: the
%                              dictionary texts <prefix>_purpose_1, _2, ...
%     steps                    the steps with their formulas (gbd.calc.step)
%     meaning                  per check id its texts (gbd.calc.meaning). meaning is a cell
%                              with a row per check, {id, key; ...}: the texts
%                              <prefix>_<key>_pass, _finding and _next
%     limits_tr, limits_en     what the reader must check besides: <prefix>_limit_1, ...
%     unused                   the ids of the inputs this result does not use
%   gbd.report.calcDocument writes the report of the calculation from it.

[tr, en] = numbered([prefix '_purpose_']);
Y = struct('lead_tr', lead{1}, 'lead_en', lead{2}, 'purpose_tr', {tr}, 'purpose_en', {en}, 'steps', steps, ...
    'meaning', struct(), 'limits_tr', '', 'limits_en', '', 'unused', {reshape(unused, 1, [])});
for k = 1:size(meaning, 1)
    Y.meaning.(meaning{k, 1}) = gbd.calc.meaning([prefix '_' meaning{k, 2}]);
end
[Y.limits_tr, Y.limits_en] = numbered([prefix '_limit_']);
end

function [tr, en] = numbered(start)
% The dictionary texts start1, start2, ... as a list per language.
[T, E] = deal(gbd.ui.str('tr'), gbd.ui.str('en'));
tr = {};
en = {};
while isfield(T, [start num2str(numel(tr) + 1)])
    key = [start num2str(numel(tr) + 1)];
    tr{end + 1} = T.(key); %#ok<AGROW>
    en{end + 1} = E.(key); %#ok<AGROW>
end
end
