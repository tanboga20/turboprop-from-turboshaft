function [tr, en] = emptyMessage(D, why, lim)
%EMPTYMESSAGE Why no valid design passes the limits of the selection, with the numbers.
%   [tr, en] = gbd.arch.select.emptyMessage(D, why, lim)
%
%   The message of a run whose selection is left without a design
%   (gbd.arch.select.pick: D the valid designs with their keys, why the number each
%   filter removed, lim the limits). tr (Turkish) and en (English) carry the same
%   numbers, each in the number format of its language (gbd.ui.fmt). They name each
%   filter that removed a design with that number, in the order of the filters, and for
%   each of them a number that shows how far the limit is. The number is taken among
%   the designs the filters before it left, as only they can be reached by relaxing it,
%   and the text names that set:
%     mass     the lightest mass of all the valid designs [kg] (two decimals) beside
%              m_max_kg
%     plv      the smallest v/v_max among the designs within the mass limit that the
%              pitch line speed limit removed (v/v_max > 1), each taken at its worst
%              stage, with the pitch line speed v and the limit v_max of that stage
%              [m/s]: the design nearest to the limit
%     offset   the largest axis offset among the designs within the mass and pitch line
%              speed limits [mm] (two decimals) beside offset_min_mm
%   An architecture run gives it as the message of the checks that these filters fail:
%   v <= v_max of a stage entry and n_keep >= 1 of the select entry.

keys = reshape([D.key], 1, []);
n = numel(keys);
% the worst stage of each design; then, among the designs within the mass limit that
% the pitch line speed limit removed, the one nearest to that limit, and among those
% within both limits the largest offset (each set holds a design when its filter
% removed one)
worst = arrayfun(@(k) find(k.v ./ k.v_max == max(k.v ./ k.v_max), 1), keys);
ratio = arrayfun(@(k, j) k.v(j) / k.v_max(j), keys, worst);
in_mass = [keys.mass] <= lim.m_max;
in_plv = in_mass & ratio <= 1;
[r_min, v, v_max, a_max] = deal(NaN);
if any(in_mass & ~in_plv)
    from = find(in_mass & ~in_plv);
    [r_min, j] = min(ratio(from));
    k_v = from(j);
    [v, v_max] = deal(keys(k_v).v(worst(k_v)), keys(k_v).v_max(worst(k_v)));
end
if any(in_plv)
    a_max = max([keys(in_plv).offset]);
end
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
                parts{end + 1} = sprintf(['çevre hızı sınırı %s tasarımı eledi (kütle sınırı içinde bu sınırın ' ...
                    'eledikleri arasında sınıra en yakın olanında v = %s m/s, v_max = %s m/s, v/v_max = %s)'], ...
                    num(why.plv), num(v), num(v_max), two(r_min));
            else
                parts{end + 1} = sprintf(['the pitch line speed limit removed %s (among the designs ' ...
                    'within the mass limit that it removed, the nearest to it has v = %s m/s, v_max = %s m/s, ' ...
                    'v/v_max = %s)'], num(why.plv), num(v), num(v_max), two(r_min));
            end
        end
        if why.offset > 0
            if tr_
                parts{end + 1} = sprintf(['en küçük eksen kaçıklığı %s tasarımı eledi (offset_min_mm = %s mm; ' ...
                    'kütle ve çevre hızı sınırları içindeki tasarımlarda en büyük eksen kaçıklığı %s mm)'], ...
                    num(why.offset), two(lim.offset_min), two(a_max));
            else
                parts{end + 1} = sprintf(['the minimum axis offset removed %s (offset_min_mm = %s mm; ' ...
                    'the largest axis offset among the designs within the mass and pitch line speed ' ...
                    'limits is %s mm)'], num(why.offset), two(lim.offset_min), two(a_max));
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
