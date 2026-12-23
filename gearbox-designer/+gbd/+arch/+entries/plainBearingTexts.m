function txt = plainBearingTexts(txt)
%PLAINBEARINGTEXTS The texts of the bearings' entry of a design with plain planet bearings.
%   txt = gbd.arch.entries.plainBearingTexts(txt) takes the texts (gbd.arch.entries.texts) an
%   architecture gives gbd.arch.entries.bearings for roller planet bearings and puts those of
%   the plain ones (gbd.arch.stage.plainPlanet) in their place: in the title, in the formula
%   up to the equivalent load P_eq of the main bearings and in the reference. The notes keep
%   only what they say from the main bearings on, as the guide explains the plain bearing
%   (private/plainPlanetBearings).

txt.title_tr = strrep(strrep(txt.title_tr, 'iki kademenin planet rulmanlarının ömrü', ...
    'iki kademenin kaymalı planet yatakları'), 'planet rulmanı ömrü', 'kaymalı planet yatağı');
txt.title_en = strrep(strrep(txt.title_en, 'planet bearing life of both stages', ...
    'plain planet bearings of both stages'), 'planet bearing life', 'plain planet bearing');
formula = ['P_{100} = \sqrt{F_{gear}^2 + F_c^2},\quad p_m = \frac{P_{100}}{D\,B} \le p_{lim},\quad So = ' ...
    '\frac{P_{100}\,\psi_{eff}^2}{D\,B\,\eta\,\omega_h},\quad h_{min} = \frac{D\,\psi_{eff}}{2}\,' ...
    '(1 - \varepsilon) \ge h_{lim},\quad P_f = \psi_{eff}\left(\frac{\pi}{So\sqrt{1 - \varepsilon^2}} + ' ...
    '\frac{\varepsilon}{2}\sin\beta\right) P_{100}\,U,\quad T_{ex} = T_{en} + \frac{P_f}{\rho c\,Q} \le ' ...
    'T_{ex,lim},\quad Re = \frac{\rho_{oil}\,U\,D\,\psi_{eff}}{2\,\eta} \le 41.3\sqrt{1/\psi_{eff}},\quad '];
at = strfind(txt.formula_tex, 'P_{eq,b} =');
txt.formula_tex = [formula txt.formula_tex(at(1):end)];
txt.note_tr = from(txt.note_tr, 'Ana rulmanlar');
txt.note_en = from(txt.note_en, {'Main bearings b:', 'The main bearings are'});
[ref_tr, ref_en] = gbd.arch.entries.stepReference('layout.bearings', 'parallel');   % main bearings alone
txt.reference_tr = [ref_tr '; ISO 7902-1:2026, (14), (17)–(21) ve bölüm 7.4 (yağ filmi ve ısı dengesi); ' ...
    'ISO 7902-3:1998, Tablo 1 (film kalınlığı sınırı); ISO 7902-3:2026, Tablo 3 ve 4 (ortalama basınç ve ' ...
    'sıcaklık sınırları)'];
txt.reference_en = [ref_en '; ISO 7902-1:2026, (14), (17)–(21) and Section 7.4 (oil film and heat balance); ' ...
    'ISO 7902-3:1998, Table 1 (limit of the film thickness); ISO 7902-3:2026, Tables 3 and 4 (limits of the ' ...
    'mean pressure and temperature)'];
end

function s = from(s, words)
% The text s from the first of the words on.
at = cellfun(@(w) [strfind(s, w), numel(s) + 1], cellstr(words), 'UniformOutput', false);
s = s(min([at{:}]):end);
end
