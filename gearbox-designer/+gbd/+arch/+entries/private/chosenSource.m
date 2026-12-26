function s = chosenSource(in, s)
% The source of the face width ratio or the face load factor of a stage: that of the
% ordinary search, s, or the chosen design (in.chosen: gbd.arch.stage.shown).
if isfield(in, 'chosen')
    s = gbd.ui.str('label_selected', 'tr');
end
end
