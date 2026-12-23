function b = brgRun(S)
%BRGRUN The running conditions of a design's bearings: one place for the life, the thermal page
%   and the drawings.
%   b = gbd.arch.brgRun(S) for the inputs S of a design (gbd.params.defaults) has the fields
%     class       the clearance class of the shaft bearings (ISO 5753-1)
%     accuracy    the accuracy class of every bearing (ISO 492): P5, twice as accurate as the
%                 class Normal, as fast gearbox shafts ask for
%     tilt_mrad   the tilt that comes from the housing [mrad]
%     T_C         the temperature of the bearings [°C]
%     clean       the cleanliness class of the oil
%     play_um     the smallest clearance of a roller planet bearing [µm]
%   A project saved before one of these inputs existed gets its default.

names = {'brg_class', 'case_tilt_mrad', 'T_brg_C', 'cleanliness', 'planet_play_um'};
for k = 1:numel(names)
    if ~isfield(S, names{k}) || isempty(S.(names{k}))
        d = gbd.params.definitions();
        S.(names{k}) = d(strcmp({d.id}, names{k})).default;
    end
end
b = struct('class', char(S.brg_class), 'accuracy', 'P5', 'tilt_mrad', S.case_tilt_mrad, 'T_C', S.T_brg_C, ...
    'clean', char(S.cleanliness), 'play_um', S.planet_play_um);
end
