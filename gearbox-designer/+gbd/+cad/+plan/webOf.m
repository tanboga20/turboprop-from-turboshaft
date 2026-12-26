function share = webOf(in)
%WEBOF The web the user gives the gears, as a share of the face width; [] for the drawing rule.
%   share = gbd.cad.plan.webOf(in): in the inputs of a run (gbd.arch.baseInputs, input web_ratio).
%   gbd.cad.part.gear takes it as the field web of its blank.

share = [];
if isfield(in, 'web_ratio')
    share = in.web_ratio;
end
end
