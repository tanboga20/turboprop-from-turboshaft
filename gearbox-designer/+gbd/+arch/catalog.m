function [C, types] = catalog()
%CATALOG The gearbox architectures of the app, one entry per architecture.
%   C = gbd.arch.catalog() returns a 1xK struct array in code order with the fields
%     code      architecture code, e.g. 'M1'
%     axis      propeller axis the architecture gives: 'offset' (parallel to the engine
%               axis) or 'coaxial'
%     rotation  direction of rotation of the propeller relative to the engine output
%               shaft: 'opposite' or 'same'
%     paths     number of power paths from the input to the propeller shaft
%     stages    1xS struct array, one per stage from the input, with the fields
%                 kind       'parallel' or 'planetary' (fixed ring, carrier output)
%                 tooth      'helical' or 'spur', or 'input' for a stage whose tooth an
%                            input chooses (the first stage of M1: stage1_tooth)
%                 search     [lo hi] stage ratio the tooth-count search ranges give
%                 published  [lo hi] published ratio limits of the stage type; for a
%                            tooth 'input' the narrowest limits of the types it can be,
%                            so that the window holds for either
%                 ref_tr, ref_en   source of the published limits (document and place),
%                            in Turkish and English (the screening shows them)
%     window    [lo hi] overall gear ratio window: the product of the lower ends of the
%               stage ranges, each its search range within its published limits
%               (max(search lo, published lo)), and of the upper ends (min(search hi,
%               published hi)), rounded outward to 0.001
%     reads     the architecture-specific inputs it reads (cellstr)
%     run       its run, a fixed handle: [R, ok, msg, msg_en] = run(S, rec) with the
%               parameter values S (gbd.params.Registry toStruct, derived values too) and
%               a gbd.trace.Recorder rec of its own; it writes its entries (teeth.rules
%               ... select) into rec and never throws. ok is true when it gave a design:
%               R is then its result, with the fields arch (its code), in (its
%               legacy-form inputs), groups (1xG struct: key, a row of numbers, and
%               label, the same in both languages, such as 'N = 5'), n_sets, n_designs
%               and n_pruned (1xG: the tooth sets, the evaluated valid designs and the
%               candidates a pruned search left unevaluated, gbd.arch.select.prunedSearch,
%               of each group), designs (the evaluated valid designs), best_N (1xG cell:
%               the selected design of each group or []) and best (the selected design); each
%               selected design carries its key (fields mass [kg], ratio, ratio_err =
%               |ratio/i_target - 1|, hunt (hunting teeth in every mesh), v and v_max
%               (1xS pitch line speed and its limit [m/s]), offset [mm], NaN on a coaxial
%               axis). Otherwise R is [] and msg (Turkish) and msg_en (English) say why,
%               each in the number format of its language.
%               With the option 'Choice' (gbd.arch.readChoice) it builds the design of the
%               choice instead of searching and writes the same entries for it.
%     build     the design of given tooth counts and stages, a fixed handle: [L, why] =
%               build(in, t, s, e_min) with R.in, the tooth set t (L.t; for M2 a struct
%               with t1 and t2), the sized stages s in a cell and the smallest axis offset
%               e_min (NaN: none); L is the design as R.designs holds it, or [] with why =
%               {cause, reading}. The search of run and a chosen design go through it
%     points    the sizing point of each stage, a fixed handle: p = points(in, t), 1xS with
%               the fields t, T, n and n_lo that gbd.arch.stage.variant takes
%     space     the tooth sets and stages its search tries, a fixed handle: X = space(S)
%               (gbd.arch.m0.space lists the fields); gbd.goal.search searches it with every
%               module and face width
%     describe  its description for the result views, a fixed handle:
%               d = describe(L, lang) for one of its designs L (R.best or an element of
%               R.best_N) and lang 'tr' or 'en', with the fields name (the dictionary row
%               arch_<code>_name), short (arch_<code>_short; a design an input makes
%               another variant of has rows of its own, as the spur first stage of M1:
%               arch_M1_name_spur, arch_M1_short_spur), teeth (tooth counts in
%               symbols, the same in both languages), modules (in the number format of
%               lang), offset (axis offset [mm], NaN on a coaxial axis), ratio (overall
%               ratio) and line (teeth and modules joined by ' · '). teeth and modules
%               hold symbols and numbers only, so those of lang 'en' carry a decimal
%               point, which the report, the script and the figures write
%     draw      its drawing, a fixed handle: p = draw(ax, L) draws design L into the axes
%               ax (replacing its content) and returns parts (the ids of its parts in
%               legend order), h (one graphics object of each part, whose Tag is the
%               part id, as is that of every object of the part), counts (struct of
%               text for a part that names a count, such as counts.planet = '5') and the
%               points input and output [x y z] where the labels of the power flow
%               stand, any margin from the drawing already added (the views place the
%               labels at these points and add none); a legend names each part by the
%               dictionary row fig_<part>, its %s filled from counts (gbd.viz.partTexts)
%   The trace of a run: every entry an architecture writes carries, beside its tables,
%   checks, formula, notes and reference, its guide in Turkish and English (guide_tr,
%   guide_en; gbd.trace.guide), which the trace view and the HTML report show above the
%   tables. Its six parts, in this order: purpose (what the step finds and why), method
%   (each relation after a sentence that says what it computes and defines its symbols,
%   with the standard or source and its place), design (the main relations with this
%   design's numbers substituted from the entry's own rows: gbd.trace.guideCalc, which
%   refuses a relation that does not give the row's value), meaning (each check against
%   its limit with its margin, the one that governs and what moves it:
%   gbd.trace.guideChecks), next (the later steps it feeds, by title and id, or that it
%   is the last) and assumptions (its fixed assumptions in plain words). The shared
%   builders of gbd.arch.entries write the guide of the steps the architectures share
%   from the rows they are given and say only what follows from them: parallelStage and
%   planetaryStage (any stage, each defining the rating factors it uses; planetaryStage
%   reads opt.ratio, the lead row of the ratio before it that drives its sun, none for a
%   sun the engine output shaft drives, and opt.sizing, the lead rows of the torque and
%   speed a stage is sized at when they are not those of its drive), shafts, bearings
%   (planet-bearing text only for the planetary stages given, each by its tag when two
%   share the entry, gear-shaft text only for the gear shafts given), critical
%   (no part 'next' of its own: which later step reads its rows is the architecture's
%   to say), mass (part texts only for the parts given) and select (the offset limit only
%   for keys with an offset, one speed limit per stage, the group reading only for two or
%   more groups); shafts, bearings and critical write the propeller shaft as one that
%   carries a gear (its moments, reactions, load steps and critical speed with the gear's
%   share) when they are given that share (prop.gear of gbd.arch.layout.gearPropShaft), and
%   parallelStage words K_gamma by the power paths the architecture names (opt.paths) and
%   names its rows by the gears it is given (opt.gear: σ_F,3, S_F,4 for gears 3 and 4).
%   An architecture adds what is its own through the field guide of its texts
%   (gbd.arch.entries.texts), whose fields are, each optional: purpose_tr/en
%   (after the builder's purpose), method_tr/en and design (before the builder's: its own
%   relations, its moments, spans and part masses), meaning_tr/en, next_tr/en and
%   assumptions_tr/en (after the builder's), and the data some builders read: shafts (the
%   loads of each of its shafts, gbd.arch.entries.shafts), spans (the span and disc of
%   each of its shafts, gbd.arch.entries.critical), hunt (the meshes whose hunting teeth
%   it names, each a rule or a preference, gbd.arch.entries.select) and ranked (true when
%   an automatic run ranks its selected design, so that select names arch.select), and
%   for mass envelope (what sets D_z), propShaft (the checks of the propeller shaft),
%   propGear (true when that shaft carries a gear) and faces (the face width of each
%   tagged planetary stage). Two planetary stages that
%   share an entry (layout.bearings, mass, select) keep their rows apart by the tag of
%   each, the stage number written as a subscript (d_pin,2, m_sun,2, N,2), and their
%   texts name each stage in words (gbd.arch.entries.stageName); a stage entry keeps its
%   own rows untagged. Shared helpers give the items several architectures need:
%   gbd.arch.entries.planetaryMass (the part masses of a planetary stage, once for each
%   tagged stage), planetaryRules (the tooth-count rules of the planetary stages, once,
%   with the tags of all of them), ratioItems (the ratios of the selected design),
%   teethFunnel (the funnel and strongest filter of teeth.rules; 'Window', false where
%   the window filters pairs, not sets), undercut (the undercut limit, the search ranges
%   below it and the design's teeth), planetaryCounts (the count rows of teeth.rules) and
%   stepReference (the references of the shafts, bearings, critical speed and mass steps;
%   kind 'parallel' gives the bearings reference without the planet bearing, M0 and M3),
%   parallelTexts (the title, formula, reference and notes of a parallel stage, M0, M1
%   and M3) and sharedNotes (the sentences of the notes of layout.shafts, mass and select
%   that M0, M1 and M3 share); in gbd.arch.layout, shaftFailure (the first check the
%   shafts of a design fail, with the DN of the own shafts on bearings), boxMass (the
%   mass tail: the bearings of the own shafts on bearings, the propeller shaft, its
%   bearings, housing, accessory drives, misc share and total) and gearPropShaft (the
%   propeller shaft that carries the gear of the last mesh, M0 and M3).
%   The guide of its own entry teeth.rules an architecture writes itself with
%   gbd.trace.guide (gbd.arch.m0.run, gbd.arch.m1.run, gbd.arch.m2.run, gbd.arch.m3.run,
%   gbd.arch.m4.run). No builder text can be replaced; a statement a builder cannot
%   derive from its rows comes from the architecture in these fields. So every
%   architecture gets the six parts of every
%   shared step from the builders and gives its stage indices, opt.ratio and opt.sizing,
%   its own relations, meaning, next steps (those of layout.critical among them) and
%   assumptions, and the data above. A
%   guide text names no raw id: its symbols are those of the tables (F_t1, σ_H,sp),
%   typeset on the page (gbd.ui.typesetHtml). The tests check every entry of a trace with
%   verifyGuide (the next steps against the sources' flow among them) and verifyTraceTexts.
%   The result views (gbd.report.summaryText, gbd.report.figures, gbd.report.writeHtml,
%   GearboxDesigner) take these two handles from the catalog of the run (res.catalog)
%   by the code of the shown architecture (res.arch); of a design L they read no field
%   but its mass, L.mass.total.
%   The windows are fixed numbers here, so the parameter model, which bounds the
%   propeller speed by them (gbd.arch.hull), does not depend on the sizing code; the
%   test of each architecture computes its window again from the ranges it searches.
%   [C, types] = gbd.arch.catalog() also gives the stage types with their published
%   ratio limits, a 1x3 struct array with the fields kind, tooth, published, ref_tr and
%   ref_en: a parallel helical, a parallel spur and a planetary stage. The stages of C
%   take their limits and sources from it, and the screening shows, for a stage whose
%   tooth is 'input', those of the type the input asks for.
%   The result is built once and kept for the MATLAB session.
%
%   Published stage limits (types; the screening, gbd.arch.screen, shows them with these
%   sources): a parallel helical stage 1 to 10 and a spur stage 1 to 5 (NASA RP-1152,
%   Table 1, PDF p. 9: nominal ratio range); a planetary stage with a fixed ring and the
%   carrier as output 2 to 10 (Lynwander, Gear Drive Systems, chapter 9; the note of the
%   screening gives the narrower ranges of other sources).
%
%   M0, a single offset helical stage: the engine output shaft drives the pinion, the gear
%   sits on the propeller shaft midway between its bearings and the propeller overhangs the
%   outer bearing (gbd.arch.layout.gearPropShaft); the propeller axis is offset from the
%   engine axis by the centre distance, and the one external mesh turns the propeller
%   opposite to the engine output shaft. Its stage is of the parallel helical type (helix
%   angle 15 deg, rgb_inputs.beta1), its range that of its tooth-count search
%   (gbd.arch.m0.ranges: z1 17 to 40, u = z2/z1 from 2 to 4), within the published limits
%   1 to 10: its window is 2 to 4 (M0Test computes it again). The range is an assumption
%   of the app: one stage for an engine whose output shaft turns at 2 to 4 times the
%   propeller speed, an engine with a reduction of its own. Hunting teeth are a
%   preference of its selection, not a rule as on the first stage of M1: within the ratio
%   tolerance an integer ratio has only sets without them (its only gear count z2 = i z1
%   shares the divisor z1), and the selection then takes one of those, the trace and the
%   summary naming the nearest hunting ratios with the propeller speed each gives. It reads
%   offset_min_mm, as an architecture with an offset axis; without planets it does not
%   read planet_counts. Its run is gbd.arch.m0.run, its description gbd.arch.m0.describe,
%   its drawing gbd.viz.drawM0.
%
%   M1, an offset first stage and a planetary stage (sun input, fixed ring, carrier
%   output): the first stage is helical or spur as stage1_tooth asks (a spur stage keeps
%   the other factors of the helical one: gbd.arch.m1.toLegacyInputs); its external mesh
%   turns the propeller opposite to the engine output shaft, and the planetary stage
%   keeps that direction. Its stage ranges are those of its tooth-count search
%   (turboprop-from-turboshaft calc/rgb_sizing/rgb_inputs.m:36-41): u1 = z2/z1 from 2.6
%   to 3.8, within the limits of a helical and of a spur stage, and the planetary ratio
%   2 + 2 zp/zs from 2 + 2 x 15/45 = 2.667 to 2 + 2 x 70/18 = 9.778 (zs 18 to 45, zp 15
%   to 70), within its published limits; its window, the same for either tooth, is
%   2.6 x 2.667 = 6.933 to 3.8 x 9.778 = 37.156 (gbd.arch.m1.ratioRange of legacy
%   rgb_inputs; M1Test checks both). Source: the file above; Lynwander, Gear Drive
%   Systems, chapter 9 (planetary gear trains). It reads planet_counts, stage1_tooth
%   and, as an architecture with an offset axis, offset_min_mm. Its description is
%   gbd.arch.m1.describe, its drawing gbd.viz.drawM1.
%
%   M2, two planetary stages in series (each with sun input, fixed ring, carrier output)
%   on the axis of the engine output shaft, the gearbox type of the PT6A: that shaft
%   drives the first sun through a floating quill shaft, the first carrier drives the
%   second sun through the floating intermediate shaft, and the second carrier drives
%   the propeller shaft, so the propeller axis is coaxial; each stage with its fixed ring
%   keeps the direction of rotation, and the propeller turns the same way as the engine
%   output shaft (Lynwander, Gear Drive Systems, chapter 9). Its two stages are of the
%   planetary stage type, each with the ranges of M4 (gbd.arch.m2.ranges: zs 17 to 60,
%   zp 17 to 70), 2.5667 to 10 within the published limits: its window is the product
%   of the two, (2 + 2 x 17/60)^2 = 6.5878 rounded outward to 6.587, to 10 x 10 = 100
%   (M2Test computes it again). It reads planet_counts, which both stages take. At a
%   high input speed the life of roller planet bearings can leave no first stage (in the
%   PT6A-like case, 33,000 rpm, 559.3 kW and i = 15, it does; the run names that cause);
%   planet_bearing takes plain bearings instead.
%   Its run is gbd.arch.m2.run (the pairs of the two stages' tooth sets, gbd.arch.m2.pairs,
%   searched by gbd.arch.select.prunedSearch with the lower bound of every mass known
%   before a pair is evaluated), its description gbd.arch.m2.describe, its drawing
%   gbd.viz.drawM2.
%
%   M3, an offset compound gearbox with two power paths: the engine output shaft drives
%   the input pinion (z1), which drives the gears (z2) of two identical idler shafts on
%   either side of the plane of the input and propeller axes; the pinion (z3) of each
%   idler drives the output gear (z4) on the propeller shaft, midway between its
%   bearings, the propeller overhanging the outer bearing (gbd.arch.layout.gearPropShaft),
%   i = (z2/z1)(z4/z3). The propeller axis is offset from the engine axis by the offset e
%   at which the two idlers clear each other and the four meshes phase
%   (gbd.arch.m3.offset), and the two external meshes in series turn the propeller the
%   same way as the engine output shaft. The app assumes that the torque splits equally
%   between the two paths, the input pinion floating between the idlers (US 4,312,244), a
%   split exact when the idlers face each other across the pinion; the phasing of
%   identical idlers is an assumption of the app too. Its two stages are of the parallel
%   spur type, each with the range of its tooth-count search (gbd.arch.m3.ranges: pinions
%   of 17 to 40 teeth, a stage ratio of 2 to 5, the lower end the app's own), within the
%   published limits 1 to 5: its window is 2 x 2 = 4 to 5 x 5 = 25 (M3Test computes it
%   again). Hunting teeth are a rule in both meshes. It reads offset_min_mm, as an
%   architecture with an offset axis; without planets it does not read planet_counts. Its
%   run is gbd.arch.m3.run (the pairs of the two stages' tooth sets searched by
%   gbd.arch.select.prunedSearch, the second stage sized once per set at the upper end of
%   the ratio window, as in M2), its description gbd.arch.m3.describe, its drawing
%   gbd.viz.drawM3.
%
%   M4, a single planetary stage (sun input, fixed ring, carrier output) on the axis of
%   the engine output shaft: that shaft drives the sun through a floating quill shaft and
%   the carrier drives the propeller shaft, so the propeller axis is coaxial, and the
%   stage with its fixed ring keeps the direction of rotation: the propeller turns the
%   same way as the engine output shaft (Lynwander, Gear Drive Systems, chapter 9). Its
%   stage is of the planetary stage type, its range that of its tooth-count search
%   (gbd.arch.m4.ranges: zs 17 to 60, zp 17 to 70), 2 + 2 x 17/60 = 2.5667 to
%   2 + 2 x 70/17 = 10.235, within its published limits 2 to 10: its window is 2.566 to
%   10 (M4Test computes it again). It reads planet_counts; without an axis offset it does
%   not read offset_min_mm. Its run is gbd.arch.m4.run, its description
%   gbd.arch.m4.describe, its drawing gbd.viz.drawM4.

persistent cache stageTypes
if isempty(cache)
    stageTypes = typesOfStages();
    bearing = {'planet_bearing', 'p_plain_MPa', 'T_oil_in_C', 'T_oil_out_C', ...
        'planet_play_um'};     % of an architecture with planets
    cache = struct('code', {'M0', 'M1', 'M2', 'M3', 'M4'}, ...
        'axis', {'offset', 'offset', 'coaxial', 'offset', 'coaxial'}, ...
        'rotation', {'opposite', 'opposite', 'same', 'same', 'same'}, 'paths', {1, 1, 1, 2, 1}, ...
        'stages', {m0Stages(stageTypes), m1Stages(stageTypes), m2Stages(stageTypes), m3Stages(stageTypes), ...
                   m4Stages(stageTypes)}, ...
        'window', {[2 4], [6.933 37.156], [6.587 100], [4 25], [2.566 10]}, ...
        'reads', {{'offset_min_mm'}, [{'planet_counts', 'stage1_tooth', 'offset_min_mm'}, bearing], ...
                  [{'planet_counts'}, bearing], {'offset_min_mm'}, [{'planet_counts'}, bearing]}, ...
        'run', {@gbd.arch.m0.run, @gbd.arch.m1.run, @gbd.arch.m2.run, @gbd.arch.m3.run, @gbd.arch.m4.run}, ...
        'build', {@gbd.arch.m0.build, @gbd.arch.m1.build, @gbd.arch.m2.build, @gbd.arch.m3.build, @gbd.arch.m4.build}, ...
        'points', {@gbd.arch.m0.points, @gbd.arch.m1.points, @gbd.arch.m2.points, @gbd.arch.m3.points, ...
                   @gbd.arch.m4.points}, ...
        'space', {@gbd.arch.m0.space, @gbd.arch.m1.space, @gbd.arch.m2.space, @gbd.arch.m3.space, @gbd.arch.m4.space}, ...
        'describe', {@gbd.arch.m0.describe, @gbd.arch.m1.describe, @gbd.arch.m2.describe, ...
                     @gbd.arch.m3.describe, @gbd.arch.m4.describe}, ...
        'draw', {@gbd.viz.drawM0, @gbd.viz.drawM1, @gbd.viz.drawM2, @gbd.viz.drawM3, @gbd.viz.drawM4});
end
C = cache;
types = stageTypes;
end

function T = typesOfStages()
% The stage types with their published ratio limits and the sources of these.
nasa = {['NASA RP-1152 (' gbd.ui.str('srcnote_28', 'tr') ')'], 'NASA RP-1152 (Table 1, PDF p. 9)'};
T = struct('kind', {'parallel', 'parallel', 'planetary'}, 'tooth', {'helical', 'spur', 'spur'}, ...
    'published', {[1 10], [1 5], [2 10]}, ...
    'ref_tr', {nasa{1}, nasa{1}, ['Lynwander, Gear Drive Systems (' gbd.ui.str('srcnote_29', 'tr') ')']}, ...
    'ref_en', {nasa{2}, nasa{2}, 'Lynwander, Gear Drive Systems (chapter 9)'});
end

function s = m0Stages(T)
% The one stage of M0: a parallel helical stage, its ratio u = z2/z1 over the search
% ranges of gbd.arch.m0.ranges (2 to 4), within the published limits of its type.
helical = T(strcmp({T.kind}, 'parallel') & strcmp({T.tooth}, 'helical'));
r = gbd.arch.m0.ranges();
s = struct('kind', helical.kind, 'tooth', helical.tooth, 'search', r.u, 'published', helical.published, ...
    'ref_tr', helical.ref_tr, 'ref_en', helical.ref_en);
end

function s = m1Stages(T)
% The two stages of M1: the offset first stage, whose tooth stage1_tooth chooses, within
% the narrower limits of a helical and a spur parallel stage (both of NASA RP-1152,
% Table 1), and the planetary stage.
parallel = T(strcmp({T.kind}, 'parallel'));
limits = [max(arrayfun(@(t) t.published(1), parallel)), min(arrayfun(@(t) t.published(2), parallel))];
planetary = T(strcmp({T.kind}, 'planetary'));
s = struct('kind', {'parallel', planetary.kind}, 'tooth', {'input', planetary.tooth}, ...
    'search', {[2.6 3.8], [2 + 2 * 15 / 45, 2 + 2 * 70 / 18]}, ...
    'published', {limits, planetary.published}, ...
    'ref_tr', {parallel(1).ref_tr, planetary.ref_tr}, 'ref_en', {parallel(1).ref_en, planetary.ref_en});
end

function s = m2Stages(T)
% The two stages of M2: each the stage of M4, a planetary stage over the same search
% ranges (gbd.arch.m2.ranges takes those of gbd.arch.m4.ranges).
s = repmat(m4Stages(T), 1, 2);
end

function s = m3Stages(T)
% The two stages of M3: two parallel spur stages, each with the stage ratio u = z_gear/
% z_pinion over the search ranges of gbd.arch.m3.ranges (2 to 5), within the published
% limits of its type.
spur = T(strcmp({T.kind}, 'parallel') & strcmp({T.tooth}, 'spur'));
r = gbd.arch.m3.ranges();
s = repmat(struct('kind', spur.kind, 'tooth', spur.tooth, 'search', r.u, 'published', spur.published, ...
    'ref_tr', spur.ref_tr, 'ref_en', spur.ref_en), 1, 2);
end

function s = m4Stages(T)
% The one stage of M4: a planetary stage, its ratio 2 + 2 zp/zs over the search ranges
% of gbd.arch.m4.ranges (zs 17 to 60, zp 17 to 70).
planetary = T(strcmp({T.kind}, 'planetary'));
s = struct('kind', planetary.kind, 'tooth', planetary.tooth, ...
    'search', [2 + 2 * 17 / 60, 2 + 2 * 70 / 17], 'published', planetary.published, ...
    'ref_tr', planetary.ref_tr, 'ref_en', planetary.ref_en);
end
