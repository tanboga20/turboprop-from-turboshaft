function [tr, en] = emptyMessage(D, why, lim)
%EMPTYMESSAGE Why no valid design passes the limits of the selection, with the numbers.
%   [tr, en] = gbd.arch.select.emptyMessage(D, why, lim)
%
%   The message of a run whose selection is left without a design
%   (gbd.arch.select.pick: D the valid designs with their keys, why the number each
%   filter removed, lim the limits). tr (Turkish) and en (English) carry the same
%   numbers, each in the number format of its language (gbd.ui.fmt).
%   It names each filter that removed a design with that number, in the order of the
%   filters, and for each of them a number that shows how far the limit is:
%     plv      the smallest v/v_max among the designs the pitch line speed limit removed
%              (v/v_max > 1), each taken at its worst stage, with the pitch line speed v
%              and the limit v_max of that stage [m/s]: the design nearest to the limit
%     offset   the largest axis offset among the designs within the pitch line speed
%              limit [mm] (two decimals) beside offset_min_mm: only these can be reached
%              by lowering the minimum, and the text names that set
%   It ends with what to do. With designs that only the minimum axis offset removed, that
%   input is decreased to the largest offset named, rounded down so that the value as
%   shown is reached. The pitch line speed limit is no input: when it alone removed the
%   designs, the inputs that lower the speed are named (at a given power the diameter
%   goes about with n^(-1/3), so v = pi d n/60000 falls with the speed n and the power).
%   A pruned search leaves no candidate unevaluated when no design passes the limits
%   (gbd.arch.select.prunedSearch), so D is every valid design of the run.
%   An architecture run gives it as the message of the checks that these filters fail:
%   v <= v_max of a stage entry and n_keep >= 1 of the select entry
%   (gbd.arch.select.apply).

keys = reshape([D.key], 1, []);
n = numel(keys);
% the worst stage of each design; then, among the designs the pitch line speed limit
% removed, the one nearest to that limit, and among those within it the largest offset
% (each set holds a design when its filter removed one)
worst = arrayfun(@(k) find(k.v ./ k.v_max == max(k.v ./ k.v_max), 1), keys);
ratio = arrayfun(@(k, j) k.v(j) / k.v_max(j), keys, worst);
fast = arrayfun(@(k) any(k.v > k.v_max), keys);          % the speed rule of pick
[r_min, v, v_max, a_max] = deal(NaN);
if any(fast)
    from = find(fast);
    [r_min, j] = min(ratio(from));
    k_v = from(j);
    [v, v_max] = deal(keys(k_v).v(worst(k_v)), keys(k_v).v_max(worst(k_v)));
end
if any(~fast)
    a_max = max([keys(~fast).offset]);
end
tr = message('tr');
en = message('en');

    function s = message(lang)
        num = @(x) gbd.ui.fmt(x, lang);
        parts = {};
        if why.plv > 0
            nearest = gbd.ui.byLang(lang, 'Sınıra en yakın olanında hız', 'In the one nearest to the limit it is');
            if why.plv == 1
                nearest = gbd.ui.byLang(lang, 'Hız', 'It is');
            end
            parts{end + 1} = sprintf(gbd.ui.byLang(lang, ['%s sınırı aşıyor. %s %s m/s çıktı, en çok %s m/s ' ...
                'olabilir (v/v_max = %s).'], ...
                ['The pitch line speed is above its limit%s. %s %s m/s and may be at most %s m/s ' ...
                '(v/v_max = %s).']), share(why.plv, 'çevre hızı'), nearest, num(v), num(v_max), ...
                gbd.ui.fmt(r_min, lang, 'Decimals', 2));
        end
        if why.offset > 0
            largest = gbd.ui.byLang(lang, 'En büyük eksen kaçıklığı %s mm.', 'The largest axis offset is %s mm.');
            if why.plv > 0
                largest = gbd.ui.byLang(lang, 'Çevre hızı uygun olanlarda en büyük eksen kaçıklığı %s mm.', ...
                    'Among those with an allowed pitch line speed the largest axis offset is %s mm.');
            elseif n == 1
                largest = gbd.ui.byLang(lang, 'Bu tasarımda %s mm çıktı.', 'In this design it is %s mm.');
            end
            parts{end + 1} = sprintf([gbd.ui.byLang(lang, ...
                '%s istenen en küçük değere ulaşmıyor (%s mm). ', ...
                'The axis offset does not reach the smallest value asked for%s (%s mm). ') largest], ...
                share(why.offset, 'eksen kaçıklığı'), gbd.ui.fmt(lim.offset_min, lang, 'Decimals', 2), ...
                gbd.ui.fmt(a_max, lang, 'Decimals', 2));
            todo = sprintf(gbd.ui.byLang(lang, ['“En küçük eksen kaçıklığı” değerini azalt, en çok %s mm ' ...
                'olabilir. Ya da diğer girdileri değiştir.'], ...
                'Reduce “Smallest axis offset” to at most %s mm. Or change the other inputs.'), ...
                gbd.ui.fmt(a_max, lang, 'Decimals', 2, 'Round', 'down'));
        else
            todo = gbd.ui.byLang(lang, 'Motorun çıkış devrini ya da gücünü azalt. İkisi de çevre hızını düşürür.', ...
                'Reduce the output speed or the power of the engine. Both lower the pitch line speed.');
        end
        found = gbd.ui.byLang(lang, '%s geçerli tasarım bulundu, ama hiçbiri seçim sınırlarına uymuyor.', ...
            '%s valid designs were found, but none meets the limits of the choice.');
        if n == 1
            found = gbd.ui.byLang(lang, '%s geçerli tasarım bulundu, ama o da seçim sınırlarına uymuyor.', ...
                '%s valid design was found, but it does not meet the limits of the choice.');
        end
        s = strjoin([{sprintf(found, num(n))}, parts, {todo}], ' ');

        function w = share(k, what)
            % In how many of the n designs, before the quantity what in Turkish: '3 tasarımda
            % çevre hızı', 'Hepsinde çevre hızı', of one design alone 'Çevre hızı'; in English
            % the end of the clause: ' in 3 of them', ' in all of them', ''.
            if strcmp(lang, 'en')
                w = sprintf(' in %s of them', num(k));
                if k == n
                    w = ' in all of them';
                end
                if n == 1
                    w = '';
                end
            elseif n == 1
                w = [upper(what(1)) what(2:end)];
            elseif k == n
                w = ['Hepsinde ' what];
            else
                w = [num(k) ' tasarımda ' what];
            end
        end
    end
end
