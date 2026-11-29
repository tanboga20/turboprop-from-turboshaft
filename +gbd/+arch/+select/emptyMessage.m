function [tr, en] = emptyMessage(D, why, lim)
%EMPTYMESSAGE Why no valid design passes the limits of the selection, with the numbers.
%   [tr, en] = gbd.arch.select.emptyMessage(D, why, lim)
%
%   The message of a run whose selection is left without a design
%   (gbd.arch.select.pick: D the valid designs with their keys, why the number each
%   filter removed, lim the limits). tr (Turkish) and en (English) carry the same
%   numbers, each in the number format of its language (gbd.ui.fmt). They name each
%   filter that removed a design with that number, in the order of the filters, and for
%   each of them a number taken over all the valid designs D that shows how far the
%   limit is:
%     mass     the lightest mass [kg] (two decimals) beside m_max_kg
%     plv      the smallest v/v_max among the designs, each taken at its worst stage,
%              with the pitch line speed v and the limit v_max of that stage [m/s]
%     offset   the largest axis offset [mm] (two decimals) beside offset_min_mm
%   An architecture run gives it as the message of the checks that these filters fail:
%   v <= v_max of a stage entry and n_keep >= 1 of the select entry.

keys = reshape([D.key], 1, []);
n = numel(keys);
% the worst stage of each design, then the design nearest to its limit
worst = arrayfun(@(k) find(k.v ./ k.v_max == max(k.v ./ k.v_max), 1), keys);
ratio = arrayfun(@(k, j) k.v(j) / k.v_max(j), keys, worst);
[r_min, k_v] = min(ratio);
[v, v_max] = deal(keys(k_v).v(worst(k_v)), keys(k_v).v_max(worst(k_v)));
tr = message('tr');
en = message('en');

    function s = message(lang)
        num = @(x) gbd.ui.fmt(x, lang);
        two = @(x) gbd.ui.fmt(x, lang, 'Decimals', 2);
        tr_ = strcmp(lang, 'tr');
        parts = {};
        if why.mass > 0
            if tr_
                parts{end + 1} = sprintf(['kütle sınırı %s tasarımı eledi (m_max_kg = %s kg; en hafif ' ...
                    'geçerli tasarım %s kg)'], num(why.mass), two(lim.m_max), two(min([keys.mass])));
            else
                parts{end + 1} = sprintf(['the mass limit removed %s (m_max_kg = %s kg; the lightest ' ...
                    'valid design is %s kg)'], num(why.mass), two(lim.m_max), two(min([keys.mass])));
            end
        end
        if why.plv > 0
            if tr_
                parts{end + 1} = sprintf(['çevre hızı sınırı %s tasarımı eledi (sınıra en yakın tasarımda ' ...
                    'v = %s m/s, v_max = %s m/s, v/v_max = %s)'], num(why.plv), num(v), num(v_max), two(r_min));
            else
                parts{end + 1} = sprintf(['the pitch line speed limit removed %s (the design nearest to ' ...
                    'the limit has v = %s m/s, v_max = %s m/s, v/v_max = %s)'], num(why.plv), num(v), ...
                    num(v_max), two(r_min));
            end
        end
        if why.offset > 0
            if tr_
                parts{end + 1} = sprintf(['en küçük eksen kaçıklığı %s tasarımı eledi (offset_min_mm = %s mm; ' ...
                    'en büyük eksen kaçıklığı %s mm)'], num(why.offset), two(lim.offset_min), ...
                    two(max([keys.offset])));
            else
                parts{end + 1} = sprintf(['the minimum axis offset removed %s (offset_min_mm = %s mm; ' ...
                    'the largest axis offset is %s mm)'], num(why.offset), two(lim.offset_min), ...
                    two(max([keys.offset])));
            end
        end
        if tr_
            s = sprintf(['Seçim sınırlarından geçen tasarım yok: %s geçerli tasarımdan %s. ' ...
                'Tasarımları eleyen sınırı gevşetin ya da girdileri değiştirin.'], num(n), strjoin(parts, '; '));
        else
            s = sprintf(['No design passes the limits of the selection: of %s valid designs, %s. ' ...
                'Relax the limit that removes them or change the inputs.'], num(n), strjoin(parts, '; '));
        end
    end
end
