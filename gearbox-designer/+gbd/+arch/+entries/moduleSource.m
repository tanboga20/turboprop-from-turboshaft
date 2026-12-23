function s = moduleSource(in)
%MODULESOURCE The source of the module list in the trace of a stage.
%   s = gbd.arch.entries.moduleSource(in): the list of the earlier project
%   (rgb_inputs.modules, ISO 54); with modules below its smallest, 2 mm, also the input
%   that adds them (gbd.arch.baseInputs).

s = 'varsayım: rgb_inputs.modules (ISO 54)';
if min(in.modules) < 2
    s = ['parametre: m_min_mm; ' s];
end
end
