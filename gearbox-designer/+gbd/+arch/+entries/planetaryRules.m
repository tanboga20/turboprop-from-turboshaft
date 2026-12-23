function g = planetaryRules(lang, tags)
%PLANETARYRULES The guide items of the tooth-count rules of a planetary stage in teeth.rules.
%   g = gbd.arch.entries.planetaryRules(lang)
%   g = gbd.arch.entries.planetaryRules(lang, tags)
%
%   The entry teeth.rules of an architecture with a planetary stage states the rules of
%   its planets: the assembly rule, the gap between neighbouring planet tips in modules
%   (c_min), the ring tied to the sun and planet without profile shift, and the mesh
%   phasing of the planets not assessed. lang is 'tr' or 'en'. Without tags (or with {})
%   the items are those of the only planetary stage, its hunting teeth a preference of
%   the selection. tags, a cellstr of stage numbers ({'1', '2'}: the tags the rows of
%   the stages carry after a comma, the stage number written as a subscript), states the
%   rules of these planetary stages once: each method item in the plain symbols (z_s,
%   z_p, z_r, N) and applied to these stages, the ring of each assumption with the tagged
%   teeth of each stage (z_r,1 = z_s,1 + 2·z_p,1), and leaves the hunting teeth to the
%   selection step, which states them. g is a struct with
%     method       the two method items: the assembly rule (Lynwander, Gear Drive
%                  Systems, chapter 9) and the planet gap (Dudley's Handbook of Practical
%                  Gear Design and Manufacture, chapter 22, equation 22.4), each a
%                  text and its relation
%     assumptions  the two assumptions: no profile shift with the ring tied by
%                  z_r = z_s + 2·z_p, and the mesh phasing of the planets not assessed
%   gbd.arch.m1.run and gbd.arch.m4.run build their guides of teeth.rules with it;
%   gbd.arch.m2.run, with two planetary stages, calls it once with both tags.

if nargin < 2
    tags = {};
end
tags = cellstr(tags);
tags = tags(~cellfun(@isempty, tags));
item = @gbd.trace.guideItem;
say = @(tr, en) gbd.ui.byLang(lang, tr, en);
scope = '';                                 % the stages the rules hold for
rings = {'z_r = z_s + 2·z_p'};
if isscalar(tags)
    scope = sprintf(say(' Bu kural %s için uygulanır.', ' This rule holds for the %s.'), ...
        gbd.arch.entries.stageName(tags{1}, lang));
elseif numel(tags) > 1
    scope = say(' Bu kural her planet kademesinde uygulanır.', ' This rule holds for each planetary stage.');
end
where = say('Dişlerde', 'The teeth have');
if ~isempty(tags)
    where = say('Planet kademelerinin dişlerinde', 'The teeth of the planetary stages have');
    rings = cellfun(@(t) sprintf('z_r,%s = z_s,%s + 2·z_p,%s', t, t, t), tags, 'UniformOutput', false);
end
g.method = {
    item([say(['Planetler ancak bazı diş sayılarında eşit aralıkla yerleşebilir. Bunun için aşağıdaki sayı bir tam sayı ' ...
        'olmalıdır (Lynwander, Gear Drive Systems, bölüm 9).'], ['The planets can be spaced equally only with some tooth ' ...
        'counts. For this the number below must be a whole number (Lynwander, Gear Drive Systems, chapter 9).']) scope], ...
        ['(z_s + z_r)/N ' say('bir tam sayı', 'a whole number')])
    item([say(['Komşu iki planetin diş uçları arasında boşluk kalmalıdır. Bu boşluk en az c_min modül olur (Dudley''s ' ...
        'Handbook of Practical Gear Design and Manufacture, bölüm 22, denklem 22.4).'], ['A gap must remain between the ' ...
        'tooth tips of two neighbouring planets. It is at least c_min modules (Dudley''s Handbook of Practical Gear Design ' ...
        'and Manufacture, chapter 22, equation 22.4).']) scope], ...
        '(z_s + z_p)·sin(π/N) − (z_p + 2) ≥ c_min')}';
if isempty(tags)
    hunt = say(['Güneş-planet ve planet-halka kavramalarında diş sayılarının aralarında asal olması kural değildir. Bu, ' ...
        'tasarım seçilirken bir tercihtir (select).'], ['Hunting tooth counts in the sun-planet and planet-ring meshes are ' ...
        'not a rule. They are a preference when the design is selected (select).']);
else
    hunt = say('Bu kademelerde diş sayılarının aralarında asal olmasına tasarım seçilirken bakılır (select).', ...
        'Whether the tooth counts of these stages are hunting counts when the design is selected (select).');
end
g.assumptions = {
    item([where say([' profil kaydırması yoktur (x = 0). Halkanın diş sayısını bu yüzden güneş ve planet belirler, ' ...
        'halkaya fazladan diş eklenmez.'], [' no profile shift (x = 0). The sun and the planet therefore fix the tooth ' ...
        'count of the ring, and no extra tooth is added to the ring.'])], strjoin(rings, ',  '))
    [hunt ' ' say('Planetlerin kavramaya aynı anda mı sırayla mı girdiği (kavrama fazı) değerlendirilmez.', ...
        'Whether the planets come into mesh together or in turn (the mesh phasing) is not evaluated.')]}';
end
