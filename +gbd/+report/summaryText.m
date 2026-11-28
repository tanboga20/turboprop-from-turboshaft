function txt = summaryText(res, lang)
%SUMMARYTEXT Short text summary of a gbd.run result.
%   txt = gbd.report.summaryText(res, lang)   lang is 'tr' or 'en'
%
%   For a successful run: the architecture (M1), the selected design (tooth counts,
%   modules, total mass), the lowest S_H and S_F of that design and the lightest mass
%   for each planet count N. A planet count without a design within the mass limit says
%   so. When res.ok is false the text is the message of the run in that language.
%   Numbers use a decimal point (a later task adds the Turkish number format); every
%   number carries its unit.

if ~((ischar(lang) && isrow(lang)) || (isstring(lang) && isscalar(lang))) ...
        || ~any(strcmp(char(lang), {'tr', 'en'}))
    error('gbd:report:lang', 'lang must be ''tr'' or ''en''.');
end
tr = strcmp(char(lang), 'tr');
if ~res.ok
    if tr
        txt = res.message;
    else
        txt = res.message_en;
    end
    return
end

b = res.R.best;
t = b.t;
SH = min([b.s1.r.S_H, b.s2.S_H_sp, b.s2.S_H_ring]);
SF = min([b.s1.r.S_F1, b.s1.r.S_F2, b.s2.S_F_sun, b.s2.S_F_planet_sp, ...
    b.s2.S_F_planet_pr, b.s2.S_F_ring]);
if tr
    L = {'Mimari: M1, ofset helisel birinci kademe + planet kademesi';
        sprintf('Seçilen dişli sayıları: z1 = %d, z2 = %d, zs = %d, zp = %d, zr = %d, N = %d planet', ...
        t.z1, t.z2, t.zs, t.zp, t.zr, t.N);
        sprintf('Modüller: birinci kademe mn = %.2f mm, planet kademesi m = %.2f mm', b.s1.mn, b.s2.m);
        sprintf('Toplam kütle: %.1f kg', b.mass.total);
        sprintf('En düşük S_H = %.2f, en düşük S_F = %.2f (seçilen tasarım)', SH, SF);
        'Planet sayısına göre en hafif kütle:'};
else
    L = {'Architecture: M1, offset helical first stage + planetary stage';
        sprintf('Selected tooth counts: z1 = %d, z2 = %d, zs = %d, zp = %d, zr = %d, N = %d planets', ...
        t.z1, t.z2, t.zs, t.zp, t.zr, t.N);
        sprintf('Modules: first stage mn = %.2f mm, planetary stage m = %.2f mm', b.s1.mn, b.s2.m);
        sprintf('Total mass: %.1f kg', b.mass.total);
        sprintf('Lowest S_H = %.2f, lowest S_F = %.2f (selected design)', SH, SF);
        'Lightest mass per planet count:'};
end
N = planetCounts(res.R);
for j = 1:numel(res.R.best_N)
    d = res.R.best_N{j};
    if ~isempty(d)
        L{end + 1} = sprintf('  N = %d: %.1f kg', N(j), d.mass.total); %#ok<AGROW>
    elseif tr
        L{end + 1} = sprintf('  N = %d: kütle sınırı içinde tasarım yok', N(j)); %#ok<AGROW>
    else
        L{end + 1} = sprintf('  N = %d: no design within the mass limit', N(j)); %#ok<AGROW>
    end
end
txt = strjoin(L, newline);
end

function N = planetCounts(R)
% Planet counts in the order of R.best_N (the N list of the search inputs).
N = R.in.N_list;
end
