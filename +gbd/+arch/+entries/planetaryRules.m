function g = planetaryRules(lang, tag)
%PLANETARYRULES The guide items of the tooth-count rules of a planetary stage in teeth.rules.
%   g = gbd.arch.entries.planetaryRules(lang)
%   g = gbd.arch.entries.planetaryRules(lang, tag)
%
%   The entry teeth.rules of an architecture with a planetary stage states the rules of
%   its planets: the assembly rule, the gap between neighbouring planet tips in modules
%   (c_min), the ring tied to the sun and planet without profile shift, and hunting teeth
%   in the planet meshes as a preference of the selection. lang is 'tr' or 'en'; tag ('',
%   the default, for the only planetary stage) is added after a comma to the symbols of
%   the stage (z_s,tag, z_p,tag, z_r,tag, N,tag), as gbd.arch.entries.planetaryMass does,
%   and with a tag each assumption names its stage by the symbols of its sun and planet
%   teeth ("the planetary stage with the teeth z_s,2 and z_p,2"), so an architecture with
%   two planetary stages states each stage's own. g is a struct with
%     method       the two method items: the assembly rule (Lynwander, Gear Drive
%                  Systems, chapter 9) and the planet gap (Dudley's Handbook of Practical
%                  Gear Design and Manufacture, chapter 22, equation 22.4), each a
%                  sentence and its relation
%     assumptions  the two assumptions: no profile shift with the ring tied by
%                  z_r = z_s + 2·z_p, and hunting teeth in the planet meshes a preference
%                  of the selection, the mesh phasing of the planets not assessed
%   gbd.arch.m1.run and gbd.arch.m4.run build their guides of teeth.rules with it;
%   gbd.arch.m2.run, with two planetary stages, calls it once for each.

if nargin < 2
    tag = '';
end
t = '';
if ~isempty(tag)
    t = [',' tag];
end
[zs, zp, zr, N] = deal(['z_s' t], ['z_p' t], ['z_r' t], ['N' t]);
if strcmp(lang, 'tr')
    g.method = {
        ['Montaj: ' N ' planetin eşit aralıkla yerleşebilmesi için (Lynwander, Gear Drive Systems, bölüm 9):' ...
         newline '(' zs ' + ' zr ')/' N ' bir tam sayı']
        ['Planet boşluğu, modülün katı olarak: komşu planetlerin merkezleri arasındaki kirişten bir ' ...
         'planetin diş başı çapı çıkınca kalan boşluk en az c_min modül olmalıdır (Dudley''s Handbook of ' ...
         'Practical Gear Design and Manufacture, bölüm 22, denklem 22.4):' newline ...
         '(' zs ' + ' zp ')·sin(π/' N ') − (' zp ' + 2) ≥ c_min']}';
    g.assumptions = {
        ['Profil kaydırması yoktur (x = 0); çemberin diş sayısı ' zr ' = ' zs ' + 2·' zp ' ile bağlıdır, ' ...
         'çembere fazladan diş eklenmez.']
        ['Planet kavramalarında (güneş-planet, planet-çember) hunting diş kural değil, seçimin tercihidir ' ...
         '(select); planetlerin kavrama fazı değerlendirilmez.']}';
    if ~isempty(tag)
        stage = [zs ' ve ' zp ' dişli planet kademesi'];   % a symbol begins it: no capital
        g.assumptions = {[stage 'nde profil kaydırması yoktur (x = 0); çemberinin diş sayısı ' zr ' = ' ...
            zs ' + 2·' zp ' ile bağlıdır, çembere fazladan diş eklenmez.'], [stage 'nin planet ' ...
            'kavramalarında (güneş-planet, planet-çember) hunting diş kural değil, seçimin tercihidir ' ...
            '(select); planetlerin kavrama fazı değerlendirilmez.']};
    end
else
    g.method = {
        ['Assembly: for ' N ' planets to be spaced equally (Lynwander, Gear Drive Systems, chapter 9):' ...
         newline '(' zs ' + ' zr ')/' N ' a whole number']
        ['Planet gap, in modules: the chord between the centres of neighbouring planets less the tip ' ...
         'diameter of a planet must leave at least c_min modules (Dudley''s Handbook of Practical Gear ' ...
         'Design and Manufacture, chapter 22, equation 22.4):' newline ...
         '(' zs ' + ' zp ')·sin(π/' N ') − (' zp ' + 2) ≥ c_min']}';
    g.assumptions = {
        ['There is no profile shift (x = 0); the ring tooth count is tied by ' zr ' = ' zs ' + 2·' zp ...
         ', no extra tooth is added to the ring.']
        ['Hunting teeth in the planet meshes (sun-planet, planet-ring) are not a rule but a preference of ' ...
         'the selection (select); the mesh phasing of the planets is not assessed.']}';
    if ~isempty(tag)
        stage = ['the planetary stage with the teeth ' zs ' and ' zp];
        g.assumptions = {[gbd.ui.upperFirst(stage, lang) ' has no profile shift (x = 0); its ring tooth count ' ...
            'is tied by ' zr ' = ' zs ' + 2·' zp ', no extra tooth is added to the ring.'], ['Hunting teeth ' ...
            'in the planet meshes of ' stage ' (sun-planet, planet-ring) are not a rule but a preference of the ' ...
            'selection (select); the mesh phasing of the planets is not assessed.']};
    end
end
end
