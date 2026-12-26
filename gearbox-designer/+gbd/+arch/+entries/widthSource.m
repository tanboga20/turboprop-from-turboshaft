function s = widthSource(in, stage)
%WIDTHSOURCE The source of the face width ratio of a stage in the trace.
%   s = gbd.arch.entries.widthSource(in, stage): stage is 1 for the ratio of a parallel stage
%   (rgb_inputs.psi1) and 2 for that of a planetary one (psi2). The ratio of rgb_inputs is an
%   assumption, any other one the user's (input face_width_ratio). A chosen design brings its
%   own (chosenSource).

name = sprintf('psi%d', stage);
base = rgb_inputs();
s = ['varsayım: rgb_inputs.' name];
if in.(name) ~= base.(name)
    s = 'parametre: face_width_ratio';
end
end
