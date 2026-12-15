function [tr, en] = noSetMessage(code, i_target, N_list, rules, counts, win, noun, cause)
%NOSETMESSAGE Why an architecture finds no tooth set: the sets passing each rule in turn.
%   [tr, en] = gbd.arch.select.noSetMessage(code, i_target, N_list, rules, counts, win)
%   [tr, en] = gbd.arch.select.noSetMessage(code, i_target, N_list, rules, counts, win, noun)
%   [tr, en] = gbd.arch.select.noSetMessage(..., noun, cause)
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
%   language (gbd.ui.fmt; the target ratio with two decimals, the window as the screening
%   writes it, gbd.arch.windowText). The Turkish text adds the case endings of the code
%   by its last digit (M1'de, M4'te; M1'in, M4'ün).
%   noun (optional, as for gbd.arch.select.causes) says that the last rule pairs the
%   sets of two stages and that its count counts pairs: the message then says that no
%   pair of sets meets the rules, gives the sets passing each rule of a stage and then
%   the pairs ('of these, 0 pairs of tooth sets pass the overall ratio window';
%   gbd.arch.m2.run, gbd.arch.m3.run).
%   cause (optional; {} or left out: none) is a sentence in each language, {tr, en}, that
%   names the rule that removes every set or pair, given before the advice
%   (gbd.arch.m3.run: the hunting rule near the ends of its window).

pairs = nargin > 6 && ~isempty(noun);
because = {'', ''};                         % the cause, each sentence with its space
if nargin > 7 && ~isempty(cause)
    because = cellfun(@(s) [s ' '], cause, 'UniformOutput', false);
end
c = cellfun(@(x) gbd.ui.fmt(x, 'tr'), num2cell(reshape(counts, 1, [])), 'UniformOutput', false);
[loc, gen] = endings(code);
if pairs
    passed = [strjoin(cellfun(@(r, x) [r ' ' x], reshape(rules.tr(1:end - 1), 1, []), c(1:end - 1), ...
        'UniformOutput', false), ', ') ' takım geçti; bunlardan ' rules.tr{end} ' ' c{end} ' ' noun.tr];
    what = noun.tr;
else
    passed = [strjoin(cellfun(@(r, x) [r ' ' x], reshape(rules.tr, 1, []), c, 'UniformOutput', false), ', ') ...
        ' takım'];
    what = 'takım';
end
if isempty(N_list)
    [sets, advice] = deal(sprintf('%s takımlarından', rules.set_tr), 'Hedef oranı değiştirin.');
else
    sets = sprintf('Planet sayıları %s; her planet sayısı için ayrı sayılan %s takımlarından', ...
        list(N_list, 'tr'), rules.set_tr);
    advice = 'Planet sayılarını ya da hedef oranı değiştirin.';
end
tr = sprintf(['Hedef oran i = %s için %s''%s bütün diş sayısı kurallarını sağlayan %s yok. ' ...
    '%s %s geçti. %s%s %s''%s izinli oran aralığı: %s.'], gbd.ui.fmt(i_target, 'tr', 'Decimals', 2), code, loc, ...
    what, sets, passed, because{1}, advice, code, gen, gbd.arch.windowText(win, 'tr'));

c = cellfun(@(x) gbd.ui.fmt(x, 'en'), num2cell(reshape(counts, 1, [])), 'UniformOutput', false);
last = numel(c);
if pairs
    last = last - 1;
end
p = cellfun(@(r, x) [x ' ' r], reshape(rules.en(1:last), 1, []), c(1:last), 'UniformOutput', false);
p{1} = [c{1} ' pass ' rules.en{1}];
if numel(p) > 1
    passed = [strjoin(p(1:end - 1), ', ') ' and ' p{end}];
else
    passed = p{1};
end
what = 'tooth set';
if pairs
    plural = {noun.en, noun.en_one};
    passed = sprintf('%s; of these, %s %s pass %s', passed, c{end}, plural{1 + (counts(end) == 1)}, rules.en{end});
    what = noun.en_one;
end
if isempty(N_list)
    [sets, advice] = deal(sprintf('Of the %s sets,', rules.set_en), 'Change the target ratio.');
else
    sets = sprintf('Planet counts %s; of the %s sets, counted once for each planet count,', ...
        list(N_list, 'en'), rules.set_en);
    advice = 'Change the planet counts or the target ratio.';
end
en = sprintf(['No %s of %s meets every tooth-count rule for the target ratio i = %s. ' ...
    '%s %s. %s%s Allowed ratio range of %s: %s.'], what, code, gbd.ui.fmt(i_target, 'en', 'Decimals', 2), sets, ...
    passed, because{2}, advice, code, gbd.arch.windowText(win, 'en'));
end

function s = list(x, lang)
s = strjoin(arrayfun(@(v) gbd.ui.fmt(v, lang), reshape(x, 1, []), 'UniformOutput', false), ', ');
end

function [loc, gen] = endings(code)
% The Turkish locative and genitive endings of a code, by the way its last digit is read
% (sıfır, bir, iki, üç, dört, beş, altı, yedi, sekiz, dokuz).
loc = {'da', 'de', 'de', 'te', 'te', 'te', 'da', 'de', 'de', 'da'};
gen = {'ın', 'in', 'nin', 'ün', 'ün', 'in', 'nın', 'nin', 'in', 'un'};
d = code(end) - '0' + 1;
[loc, gen] = deal(loc{d}, gen{d});
end
