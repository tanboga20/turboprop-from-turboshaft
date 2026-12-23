function in = only(in, v)
%ONLY The inputs of one stage of a design whose module, face width or face load factor is chosen.
%   in = gbd.arch.stage.only(in, v)
%   in = gbd.arch.stage.only(in, k)
%
%   in are the legacy-form inputs (gbd.arch.baseInputs) and v a struct with the fields
%     mn    module [mm] (normal module of a helical stage)
%     psi   ratio of the face width: b = ceil(psi d), d the pinion diameter of a parallel
%           stage, the smaller of the sun and planet diameters of a planetary one
%     KHb   face load factor K_Hbeta; NaN, empty or left out: that of in (rgb_inputs, 1.15)
%   The result sizes the stage at this variant alone: the blocks of the sizing (legacy
%   size_stage1 and size_stage2, gbd.arch.stage.parallelSize and planetarySize) try the one
%   module mn, with psi1 = psi2 = psi and f.KHb = KHb. It has one field more, list, the
%   modules of the search (in.modules as it was), by which the entries of the trace tell a
%   chosen stage (gbd.arch.entries.parallelStage, planetaryStage) and say which module of
%   the list would be the smallest.
%   With a number k, v is the k-th element of in.stage, the stages of a chosen design
%   (gbd.arch.choice; res.R.in of such a run has the field). Without that field in is
%   returned as it is: the stages of the ordinary search, whose module is the smallest that
%   passes and whose width and factor are those of rgb_inputs.

if isnumeric(v)
    if ~isfield(in, 'stage')
        return
    end
    v = in.stage(v);
end
if ~isfield(in, 'list')
    in.list = in.modules;
end
in.modules = v.mn;
[in.psi1, in.psi2] = deal(v.psi);
if isfield(v, 'KHb') && ~isempty(v.KHb) && ~isnan(v.KHb)
    in.f.KHb = v.KHb;
end
end
