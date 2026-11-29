function C = catalog()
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
%                 tooth      'helical' or 'spur'
%                 search     [lo hi] stage ratio the tooth-count search ranges give
%                 published  [lo hi] published ratio limits of the stage type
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
%               and n_pruned (1xG), designs (the valid designs), best_N (1xG cell: the
%               selected design of each group or []) and best (the selected design); each
%               selected design carries its key (fields mass [kg], ratio, ratio_err =
%               |ratio/i_target - 1|, hunt (hunting teeth in every mesh), v and v_max
%               (1xS pitch line speed and its limit [m/s]), offset [mm], NaN on a coaxial
%               axis). Otherwise R is [] and msg (Turkish) and msg_en (English) say why,
%               each in the number format of its language.
%     describe  its description for the result views, a fixed handle:
%               d = describe(L, lang) for one of its designs L (R.best or an element of
%               R.best_N) and lang 'tr' or 'en', with the fields name (the dictionary row
%               arch_<code>_name), short (arch_<code>_short), teeth (tooth counts in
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
%               stand, any margin from the drawing already added; a legend names each
%               part by the dictionary row fig_<part>, its %s filled from counts
%               (gbd.viz.partTexts)
%   The result views (gbd.report.summaryText, gbd.report.figures, gbd.report.writeHtml,
%   GearboxDesigner) take these two handles from the catalog of the run (res.catalog)
%   by the code of the shown architecture (res.arch); of a design L they read no field
%   but its mass, L.mass.total.
%   The windows are fixed numbers here, so the parameter model, which bounds the
%   propeller speed by them (gbd.arch.hull), does not depend on the sizing code; the
%   test of each architecture computes its window again from the ranges it searches.
%   The result is built once and kept for the MATLAB session.
%
%   Published stage limits (the screening, gbd.arch.screen, shows them with these
%   sources): a parallel helical stage 1 to 10 and a spur stage 1 to 5 (NASA RP-1152,
%   Table 1, PDF p. 9: nominal ratio range); a planetary stage with a fixed ring and the
%   carrier as output 2 to 10 (Lynwander, Gear Drive Systems, chapter 9; the note of the
%   screening gives the narrower ranges of other sources).
%
%   M1, an offset helical first stage and a planetary stage (sun input, fixed ring,
%   carrier output): the external first-stage mesh turns the propeller opposite to the
%   engine output shaft, and the planetary stage keeps that direction. Its stage ranges
%   are those of its tooth-count search (turboprop-from-turboshaft
%   calc/rgb_sizing/rgb_inputs.m:36-41): u1 = z2/z1 from 2.6 to 3.8, and the planetary
%   ratio 2 + 2 zp/zs from 2 + 2 x 15/45 = 2.667 to 2 + 2 x 70/18 = 9.778 (zs 18 to 45,
%   zp 15 to 70), both within their published limits; its window is 2.6 x 2.667 = 6.933
%   to 3.8 x 9.778 = 37.156 (gbd.arch.m1.ratioRange of legacy rgb_inputs; M1Test checks
%   both). Source: the file above; Lynwander, Gear Drive Systems, chapter 9 (planetary
%   gear trains). It reads planet_counts and, as an architecture with an offset axis,
%   offset_min_mm. Its description is gbd.arch.m1.describe, its drawing gbd.viz.drawM1.

persistent cache
if isempty(cache)
    cache = struct('code', {'M1'}, 'axis', {'offset'}, 'rotation', {'opposite'}, ...
        'paths', {1}, 'stages', {m1Stages()}, 'window', {[6.933 37.156]}, ...
        'reads', {{'planet_counts', 'offset_min_mm'}}, 'run', {@gbd.arch.m1.run}, ...
        'describe', {@gbd.arch.m1.describe}, 'draw', {@gbd.viz.drawM1});
end
C = cache;
end

function s = m1Stages()
% The two stages of M1: the offset helical first stage and the planetary stage.
s = struct('kind', {'parallel', 'planetary'}, 'tooth', {'helical', 'spur'}, ...
    'search', {[2.6 3.8], [2 + 2 * 15 / 45, 2 + 2 * 70 / 18]}, ...
    'published', {[1 10], [2 10]}, ...
    'ref_tr', {'NASA RP-1152 (Tablo 1, PDF s. 9)', 'Lynwander, Gear Drive Systems (bölüm 9)'}, ...
    'ref_en', {'NASA RP-1152 (Table 1, PDF p. 9)', 'Lynwander, Gear Drive Systems (chapter 9)'});
end
