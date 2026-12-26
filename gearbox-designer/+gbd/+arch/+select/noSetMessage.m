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
%   tr (Turkish) and en (English) start with the code and give, in whole sentences, the
%   ratio needed, the planet counts, the count of
%   each rule, what to change and the ratios the architecture can give, with the same
%   numbers in the number format of each
%   language (gbd.ui.fmt; the target ratio with two decimals, the window as the screening
%   writes it, gbd.arch.windowText).
%   noun (optional, as for gbd.arch.select.causes) says that the last rule pairs the
%   sets of two stages and that its count counts pairs: the message then gives the sets
%   passing each rule of a stage and then the pairs that pass the last one
%   (gbd.arch.m2.run, gbd.arch.m3.run).
%   cause (optional; {} or left out: none) is a sentence in each language, {tr, en}, that
%   names the rule that removes every set or pair, given before the advice
%   (gbd.arch.m3.run: the hunting rule near the ends of its window).

pairs = nargin > 6 && ~isempty(noun);
because = {'', ''};                         % the cause, each sentence with its space
if nargin > 7 && ~isempty(cause)
    because = cellfun(@(s) [s ' '], cause, 'UniformOutput', false);
end
c = cellfun(@(x) gbd.ui.fmt(x, 'tr'), num2cell(reshape(counts, 1, [])), 'UniformOutput', false);
if pairs
    passed = [strjoin(cellfun(@(r, x) [r ' ' x], reshape(rules.tr(1:end - 1), 1, []), c(1:end - 1), ...
        'UniformOutput', false), ', ') ' bileşim geçti. Bunlardan ' rules.tr{end} ' ' c{end} ' ' noun.tr ' geçti.'];
else
    passed = [strjoin(cellfun(@(r, x) [r ' ' x], reshape(rules.tr, 1, []), c, 'UniformOutput', false), ', ') ...
        ' bileşim geçti.'];
end
if isempty(N_list)
    [sets, advice] = deal('', 'Pervane devrini değiştir, gereken oran o zaman değişir.');
elseif isscalar(N_list)
    sets = sprintf('Yalnız %s planetli bileşimler denendi. ', list(N_list, 'tr'));
    advice = 'Denenecek planet sayılarını ya da pervane devrini değiştir.';
else
    sets = sprintf('Planet sayıları %s denendi ve bileşimler her planet sayısı için ayrı sayıldı. ', list(N_list, 'tr'));
    advice = 'Denenecek planet sayılarını ya da pervane devrini değiştir.';
end
tr = sprintf(['%s: Gereken dişli oranı %s. Bu oranı bütün diş sayısı kurallarına uyarak veren bir bileşim ' ...
    '%s yok. %sKurallar sırayla uygulandı: %s %s%s Bu düzen yalnız %s aralığındaki oranları verebilir.'], code, ...
    gbd.ui.fmt(i_target, 'tr', 'Decimals', 2), rules.set_tr, sets, passed, because{1}, advice, ...
    gbd.arch.windowText(win, 'tr'));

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
passed = [passed '.'];
if pairs
    plural = {[noun.en ' pass '], [noun.en_one ' passes ']};
    passed = sprintf('%s Of these, %s %s%s.', passed, c{end}, plural{1 + (counts(end) == 1)}, rules.en{end});
end
if isempty(N_list)
    [sets, advice] = deal('', 'Change the propeller speed, the ratio needed then changes too.');
elseif isscalar(N_list)
    sets = sprintf('Only the planet count %s was tried. ', list(N_list, 'en'));
    advice = 'Change the planet counts to try or the propeller speed.';
else
    sets = sprintf('The planet counts %s were tried, and the combinations are counted once for each of them. ', ...
        list(N_list, 'en'));
    advice = 'Change the planet counts to try or the propeller speed.';
end
en = sprintf(['%s: The gear ratio needed is %s. No combination of tooth counts %s gives it and meets every ' ...
    'tooth-count rule. %sThe rules were applied in turn: %s %s%s This arrangement gives only ratios in the range %s.'], ...
    code, gbd.ui.fmt(i_target, 'en', 'Decimals', 2), rules.set_en, sets, passed, because{2}, advice, ...
    gbd.arch.windowText(win, 'en'));
end

function s = list(x, lang)
s = strjoin(arrayfun(@(v) gbd.ui.fmt(v, lang), reshape(x, 1, []), 'UniformOutput', false), ', ');
end
