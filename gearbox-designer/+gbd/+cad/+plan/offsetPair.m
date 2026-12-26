function [parts, thin, sized] = offsetPair(t, s, in, x)
%OFFSETPAIR The input pinion on its shaft and the gear it drives, on the output axis.
%   [parts, thin, sized] = gbd.cad.plan.offsetPair(t, s, in, x) for M0 and the first stage of M1:
%   'pinion', a gear shaft on the axis [0 a], and 'gear', a disc on [0 0]. t: z1 and z2; s
%   the sized stage (mn, b, g); in the inputs of the run. Fields of x, lengths in mm:
%     z              the first face of the teeth, in the frame of the assembly
%     src, srcT      the places of s and t in the design; group 1 or 2
%     d_o, srcBore   the shaft under the gear and its place in the design
%     inp, bearings  the input shaft of the design (its sh) and its bearings, as
%                    gbd.cad.plan.pinionPart takes them
%     rear           the rearmost face of the housing, 0 without a nose behind its rear wall
%     mass, massPinion   the gear, and the pinion with its shaft, of the mass model [kg]
%   Hands as in the 3-D view: the pinion right-handed, the gear left-handed. The gear has the
%   turn 0, the pinion that which puts it in mesh. thin: the finding thin_rim, [] where the
%   gear has the rim its rating takes. sized: what gbd.cad.plan.pinionPart gives.

beta = rad2deg(s.g.beta);
G = struct('z', {t.z1, t.z2}, 'mn', s.mn, 'alpha_n', in.alpha_n, 'b', s.b, 'beta', beta, ...
    'hand', {'right', 'left'}, 'mate', {'gear', 'pinion'});
srcOf = @(z) struct('z', [x.srcT z], 'mn', [x.src 'mn'], 'alpha_n', 'in.alpha_n', ...
    'beta', [x.src 'g.beta'], 'x', 'calc:gear_geometry', 'b', [x.src 'b']);

pinion = G(1);
pinion.phase = gbd.cad.plan.meshPhase(90, t.z2, 0, t.z1, false);
[p1, sized] = gbd.cad.plan.pinionPart(pinion, struct('in', in, 'z', x.z, 'xy', [0 s.g.a], 'sh', x.inp.sh, 'bearings', x.bearings, ...
    'src', srcOf('z1'), 'group', x.group, 'mass', x.massPinion, 'rear', x.rear));

opts = struct('group', x.group, 'src', srcOf('z2'));
opts.src.bore = x.srcBore;
opts.src.hub_len = [x.src 'b'];
p2 = gbd.cad.part.gear('gear', G(2), struct('bore', x.d_o, 'chamfer', gbd.cad.rule('shoulder_fillet'), ...
    'web', gbd.cad.plan.webOf(in)), opts);
p2.mass_model_kg = x.mass;
parts = [p1, gbd.cad.plan.place(p2, [0 0 x.z])];

[cut, thin] = gbd.cad.plan.rimOf({p2.name_tr, p2.name_en}, s.g.d2, s.mn, x.d_o);
if ~cut
    thin = thin([]);
end
end
