function g = planetaryMass(b, tag, plain, in)
%PLANETARYMASS The guide items of a planetary stage in the mass breakdown.
%   g = gbd.arch.entries.planetaryMass(b)
%   g = gbd.arch.entries.planetaryMass(b, tag)
%   g = gbd.arch.entries.planetaryMass(b, tag, plain, in)
%
%   The mass entry (gbd.arch.entries.mass) of an architecture with a planetary stage names
%   the two dimensions the drawing takes from the stage: the outer diameter D_h of its ring
%   and the thickness t_c of its carrier plates. b is the symbol of the stage's face width
%   ('b_2', 'b_1'); tag ('', the default, for the only planetary stage) is added after a comma
%   to every symbol of the stage (d_r,tag, D_h,tag), and the texts name the stage in words by
%   its number (gbd.arch.entries.stageName). g is a struct with
%     method_tr, method_en  the item of the method with its relations; that the planets weigh
%                           with their rollers (plain true: down to the bore of the bearing)
%                           (in: the inputs of the run, whose rim of the ring it names)
%     design                the item of gbd.trace.guideCalc with these relations
%     face                  the face width of the stage by its tag, struct('tag', tag,
%                           'b', b): the mass entry names it in its reading of a tagged
%                           carrier (its data field faces, gbd.arch.entries.mass)
%   An architecture puts them into txt.guide (gbd.arch.entries.massTexts); gbd.arch.m1.run,
%   gbd.arch.m2.run (once for each stage, with its tag) and gbd.arch.m4.run use it.

if nargin < 2
    tag = '';
end
with = {'Planetlerin kütlesine makaraları da girer.', 'The mass of the planets includes their rollers.'};
if nargin > 2 && plain
    with = {'Planetler, yatak deliğine kadar çelik halka sayılır.', ...
        'The planets count as steel rings down to the bore of the bearing.'};
end
t = '';
if ~isempty(tag)
    t = [',' tag];
end
w = @(name) [name t];
[dr, m, Dh, tc] = deal(w('d_r'), w('m'), w('D_h'), w('t_c'));
head = {'Planet kademesinin', 'the planetary stage', 'Planet kademesi', 'Planetary stage'};
if ~isempty(tag)                            % a tagged stage named in words
    head = {gbd.ui.upperFirst(gbd.arch.entries.stageName(tag, 'tr', 'gen'), 'tr'), ...
        ['the ' gbd.arch.entries.stageName(tag, 'en')], ...
        gbd.ui.upperFirst(gbd.arch.entries.stageName(tag, 'tr'), 'tr'), ...
        gbd.ui.upperFirst(gbd.arch.entries.stageName(tag, 'en'), 'en')};
end
rim = 3.5;                                  % the rim of the ring in modules (gbd.arch.stage.ringMass)
if nargin > 3 && isfield(in, 'ring_rim')
    rim = in.ring_rim;
end
k = 2.5 + 2 * rim;
all = sprintf(' + %s·', gbd.ui.fmt(k, 'en'));
rel = [Dh ' = ' dr all m ',  ' tc ' = 0.25·' b];
g.method_tr = {gbd.trace.guideItem([head{1} ' halkasında dişlerin dibi ile dış çap (D_h) arasında ' gbd.ui.fmt(rim, 'tr') ...
    ' modül kalınlık ' ...
    'kalır. Taşıyıcı plakalarının kalınlığı (t_c) diş genişliğinin dörtte biridir. ' with{1}], ...
    regexprep(rel, '(?<=\d)\.(?=\d)', ','))};
g.method_en = {gbd.trace.guideItem(['The ring of ' head{2} ' has ' gbd.ui.fmt(rim, 'en') ' modules of thickness between the roots of its ' ...
    'teeth ' ...
    'and its outer diameter (D_h). The carrier plates are a quarter of the face width thick (t_c). ' with{2}], rel)};
g.design = {[head{3} '.'], [head{4} '.'], ...
    {Dh, [dr all m], @(v) v(dr) + k * v(m), 'mm'}, ...
    {tc, ['0.25·' b], @(v) 0.25 * v(b), 'mm'}};
g.face = struct('tag', tag, 'b', b);
end
