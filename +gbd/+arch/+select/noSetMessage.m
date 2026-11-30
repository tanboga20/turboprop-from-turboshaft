function [tr, en] = noSetMessage(code, i_target, N_list, rules, counts, win)
%NOSETMESSAGE Why an architecture finds no tooth set: the sets passing each rule in turn.
%   [tr, en] = gbd.arch.select.noSetMessage(code, i_target, N_list, rules, counts, win)
%
%   The message of an architecture run when no tooth set meets every tooth-count rule.
%   code is the architecture code ('M1'), i_target the target ratio, N_list the planet
%   counts searched ([] for an architecture without planets), win = [lo hi] the ratio
%   window of the architecture. rules names the set and the rules in both languages, in
%   the order they are applied:
%     set_tr, set_en   the set, e.g. '(z_1, z_2, z_s, z_p, N)'
%     tr               the rules in the Turkish ablative, e.g. {'oran penceresinden',
%                      'montaj kuralından'}
%     en               the rules in English, e.g. {'the ratio window', 'the assembly rule'}
%   counts(k) is the number of sets that pass rule k after the rules before it.
%   tr (Turkish) and en (English) give the target ratio, the planet counts, the count of
%   each rule and the window, with the same numbers in the number format of each
%   language (gbd.ui.fmt; the target ratio with two decimals, the window with three,
%   rounded inward as the screening writes windows). The Turkish text adds the case
%   endings of the code by its last digit (M1'de, M4'te; M1'in, M4'ün).

c = cellfun(@(x) gbd.ui.fmt(x, 'tr'), num2cell(reshape(counts, 1, [])), 'UniformOutput', false);
passed = strjoin(cellfun(@(r, x) [r ' ' x], reshape(rules.tr, 1, []), c, 'UniformOutput', false), ', ');
[loc, gen] = endings(code);
if isempty(N_list)
    [sets, advice] = deal(sprintf('%s takımlarından', rules.set_tr), 'Hedef oranı değiştirin.');
else
    sets = sprintf('Planet sayıları %s; her planet sayısı için ayrı sayılan %s takımlarından', ...
        list(N_list, 'tr'), rules.set_tr);
    advice = 'Planet sayılarını ya da hedef oranı değiştirin.';
end
tr = sprintf(['Hedef oran i = %s için %s''%s bütün diş sayısı kurallarını sağlayan takım yok. ' ...
    '%s %s takım geçti. %s %s''%s izinli oran aralığı: %s.'], two(i_target, 'tr'), code, loc, ...
    sets, passed, advice, code, gen, windowText(win, 'tr'));

c = cellfun(@(x) gbd.ui.fmt(x, 'en'), num2cell(reshape(counts, 1, [])), 'UniformOutput', false);
p = cellfun(@(r, x) [x ' ' r], reshape(rules.en, 1, []), c, 'UniformOutput', false);
p{1} = [c{1} ' pass ' rules.en{1}];
if numel(p) > 1
    passed = [strjoin(p(1:end - 1), ', ') ' and ' p{end}];
else
    passed = p{1};
end
if isempty(N_list)
    [sets, advice] = deal(sprintf('Of the %s sets,', rules.set_en), 'Change the target ratio.');
else
    sets = sprintf('Planet counts %s; of the %s sets, counted once for each planet count,', ...
        list(N_list, 'en'), rules.set_en);
    advice = 'Change the planet counts or the target ratio.';
end
en = sprintf(['No tooth set of %s meets every tooth-count rule for the target ratio i = %s. ' ...
    '%s %s. %s Allowed ratio range of %s: %s.'], code, two(i_target, 'en'), sets, passed, ...
    advice, code, windowText(win, 'en'));
end

function s = list(x, lang)
s = strjoin(arrayfun(@(v) gbd.ui.fmt(v, lang), reshape(x, 1, []), 'UniformOutput', false), ', ');
end

function s = two(x, lang)
% The target ratio for a message: two decimals in the number format of lang.
s = gbd.ui.fmt(x, lang, 'Decimals', 2);
end

function [loc, gen] = endings(code)
% The Turkish locative and genitive endings of a code, by the way its last digit is read
% (sıfır, bir, iki, üç, dört, beş, altı, yedi, sekiz, dokuz).
loc = {'da', 'de', 'de', 'te', 'te', 'te', 'da', 'de', 'de', 'da'};
gen = {'ın', 'in', 'nin', 'ün', 'ün', 'in', 'nın', 'nin', 'in', 'un'};
d = code(end) - '0' + 1;
[loc, gen] = deal(loc{d}, gen{d});
end
