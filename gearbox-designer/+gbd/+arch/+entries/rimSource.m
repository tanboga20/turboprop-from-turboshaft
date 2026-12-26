function s = rimSource(in, src)
%RIMSOURCE The source of the rim of a planet in the trace: the assumption of the app or the input.
%   s = gbd.arch.entries.rimSource(in, src): in the inputs of the run, src the step that gives the
%   module.

s = ['varsayım: rgb_inputs.rim × m; ' src];
base = rgb_inputs();
if in.rim ~= base.rim
    s = ['parametre: planet_rim_m; ' src];
end
end
