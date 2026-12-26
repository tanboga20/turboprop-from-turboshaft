function s = stageName(tag, lang, form)
%STAGENAME A stage of a gearbox named in words by its number, the tag of its rows.
%   s = gbd.arch.entries.stageName(tag, lang)
%   s = gbd.arch.entries.stageName(tag, lang, form)
%
%   tag is the stage number as the rows carry it after a comma ('1' in d_pin,1); lang is
%   'tr' or 'en'. In English s is 'first stage' (without an article); in Turkish form
%   picks the case: 'nom' (the default, 'birinci kademe'), 'gen' ('birinci kademenin') or
%   'loc' ('birinci kademede'). The shared builders name a tagged stage with it
%   (gbd.arch.entries.bearings, planetaryMass, planetaryRules), so a guide reads
%   'Birinci kademenin planet rulmanı' rather than an id and a tag.

if nargin < 3
    form = 'nom';
end
k = str2double(tag);
tr = {'birinci', 'ikinci', 'üçüncü', 'dördüncü'};
en = {'first', 'second', 'third', 'fourth'};
if strcmp(lang, 'tr')
    ending = struct('nom', '', 'gen', 'nin', 'loc', 'de');
    s = [tr{k} ' kademe' ending.(form)];
else
    s = [en{k} ' stage'];
end
end
