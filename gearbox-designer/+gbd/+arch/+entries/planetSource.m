function src = planetSource(s, step)
%PLANETSOURCE The source of the planet mass m_planet in the mass breakdown.
%   src = gbd.arch.entries.planetSource(s, step) for the planetary stage s sized in the
%   trace step step: with roller planet bearings the mass of legacy planet_stage, with its
%   rollers; with plain ones that of the bearings' step.

src = ['iz: ' step ' (' gbd.ui.str('srcnote_24', 'tr') ')'];
if gbd.arch.stage.isPlain(s.brg)
    src = 'iz: layout.bearings';
end
end
