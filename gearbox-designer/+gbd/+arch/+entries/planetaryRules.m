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
%   z_p, z_r, N) and applied to these stages, each assumption naming the stages in words
%   with their tagged teeth ('Birinci (z_s,1, z_p,1) ve ikinci kademede (z_s,2, z_p,2)',
%   gbd.arch.entries.stageName) and leaving the hunting teeth to the selection step,
%   which states them. g is a struct with
%     method       the two method items: the assembly rule (Lynwander, Gear Drive
%                  Systems, chapter 9) and the planet gap (Dudley's Handbook of Practical
%                  Gear Design and Manufacture, chapter 22, equation 22.4), each a
%                  sentence and its relation
%     assumptions  the two assumptions: no profile shift with the ring tied by
%                  z_r = z_s + 2·z_p, and the mesh phasing of the planets not assessed
%   gbd.arch.m1.run and gbd.arch.m4.run build their guides of teeth.rules with it;
%   gbd.arch.m2.run, with two planetary stages, calls it once with both tags.

if nargin < 2
    tags = {};
end
tags = cellstr(tags);
tags = tags(~cellfun(@isempty, tags));
tr = strcmp(lang, 'tr');
[zs, zp, zr, N] = deal('z_s', 'z_p', 'z_r', 'N');
scope = {'', ''};
if ~isempty(tags)
    scope = scopeOf(tags);
end
if tr
    g.method = {
        ['Montaj' scope{1} ': ' N ' planetin eşit aralıkla yerleşebilmesi için (Lynwander, Gear Drive Systems, ' ...
         'bölüm 9):' newline '(' zs ' + ' zr ')/' N ' bir tam sayı']
        ['Planet boşluğu, modülün katı olarak' scope{1} ': komşu planetlerin merkezleri arasındaki kirişten bir ' ...
         'planetin diş başı çapı çıkınca kalan boşluk en az c_min modül olmalıdır (Dudley''s Handbook of ' ...
         'Practical Gear Design and Manufacture, bölüm 22, denklem 22.4):' newline ...
         '(' zs ' + ' zp ')·sin(π/' N ') − (' zp ' + 2) ≥ c_min']}';
    g.assumptions = {
        ['Profil kaydırması yoktur (x = 0); çemberin diş sayısı ' zr ' = ' zs ' + 2·' zp ' ile bağlıdır, ' ...
         'çembere fazladan diş eklenmez.']
        ['Planet kavramalarında (güneş-planet, planet-çember) hunting diş kural değil, seçimin tercihidir ' ...
         '(select); planetlerin kavrama fazı değerlendirilmez.']}';
else
    g.method = {
        ['Assembly' scope{2} ': for ' N ' planets to be spaced equally (Lynwander, Gear Drive Systems, chapter 9):' ...
         newline '(' zs ' + ' zr ')/' N ' a whole number']
        ['Planet gap, in modules' scope{2} ': the chord between the centres of neighbouring planets less the tip ' ...
         'diameter of a planet must leave at least c_min modules (Dudley''s Handbook of Practical Gear ' ...
         'Design and Manufacture, chapter 22, equation 22.4):' newline ...
         '(' zs ' + ' zp ')·sin(π/' N ') − (' zp ' + 2) ≥ c_min']}';
    g.assumptions = {
        ['There is no profile shift (x = 0); the ring tooth count is tied by ' zr ' = ' zs ' + 2·' zp ...
         ', no extra tooth is added to the ring.']
        ['Hunting teeth in the planet meshes (sun-planet, planet-ring) are not a rule but a preference of ' ...
         'the selection (select); the mesh phasing of the planets is not assessed.']}';
end
if ~isempty(tags)
    g.assumptions = taggedAssumptions(tags, lang);
end
end

function s = scopeOf(tags)
% The stages a method item applies to, after its heading: {Turkish, English}.
if numel(tags) == 2
    s = {', iki kademeye de uygulanır', ', applied to both stages'};
elseif numel(tags) > 2
    s = {', her kademeye uygulanır', ', applied to every stage'};
else
    s = {[', ' gbd.arch.entries.stageName(tags{1}, 'tr') 'ye uygulanır'], ...
        [', applied to the ' gbd.arch.entries.stageName(tags{1}, 'en')]};
end
end

function c = taggedAssumptions(tags, lang)
% The two assumptions for the stages of tags, each stage named in words with its teeth.
teeth = cellfun(@(t) sprintf('(z_s,%s, z_p,%s)', t, t), tags, 'UniformOutput', false);
rings = cellfun(@(t) sprintf('z_r,%s = z_s,%s + 2·z_p,%s', t, t, t), tags, 'UniformOutput', false);
if strcmp(lang, 'tr')
    words = cellfun(@(t) extractBefore(gbd.arch.entries.stageName(t, 'tr'), ' kademe'), tags, 'UniformOutput', false);
    names = cellfun(@(w, z) [w ' ' z], words, teeth, 'UniformOutput', false);
    if isscalar(tags)
        where = [gbd.ui.upperFirst(words{1}, 'tr') ' kademede ' teeth{1}];
        c = {[where ' profil kaydırması yoktur (x = 0); çemberinin diş sayısı ' rings{1} ' ile bağlıdır, ' ...
            'çembere fazladan diş eklenmez.'], [gbd.ui.upperFirst(gbd.arch.entries.stageName(tags{1}, 'tr', 'loc'), ...
            'tr') ' planetlerin kavrama fazı değerlendirilmez; hunting diş, seçim adımında (select) ele alınır.']};
        return
    end
    where = [strjoin(names(1:end - 1), ', ') ' ve ' words{end} ' kademede ' teeth{end}];
    c = {[gbd.ui.upperFirst(where, 'tr') ' profil kaydırması yoktur (x = 0); çemberlerin diş sayıları ' ...
        strjoin(rings(1:end - 1), ', ') ' ve ' rings{end} ' ile bağlıdır, çemberlere fazladan diş eklenmez.'], ...
        [gbd.ui.upperFirst(countWord(numel(tags)), 'tr') ' kademede de planetlerin kavrama fazı değerlendirilmez; ' ...
        'hunting diş, seçim adımında (select) ele alınır.']};
else
    words = cellfun(@(t) extractBefore(gbd.arch.entries.stageName(t, 'en'), ' stage'), tags, 'UniformOutput', false);
    names = cellfun(@(w, z) [w ' ' z], words, teeth, 'UniformOutput', false);
    if isscalar(tags)
        c = {['The ' words{1} ' stage ' teeth{1} ' has no profile shift (x = 0); its ring tooth count is tied by ' ...
            rings{1} ', no extra tooth is added to the ring.'], ['The mesh phasing of the planets is not assessed ' ...
            'in the ' words{1} ' stage; hunting teeth are dealt with in the selection (select).']};
        return
    end
    where = ['The ' strjoin(names(1:end - 1), ', ') ' and the ' words{end} ' stage ' teeth{end}];
    c = {[where ' have no profile shift (x = 0); the ring tooth counts are tied by ' ...
        strjoin(rings(1:end - 1), ', ') ' and ' rings{end} ', no extra tooth is added to the rings.'], ...
        ['The mesh phasing of the planets is not assessed in either stage; hunting teeth are dealt with in the ' ...
        'selection (select).']};
end
end

function s = countWord(n)
% The Turkish word of a small count of stages.
words = {'bir', 'iki', 'üç', 'dört'};
s = words{n};
end
