function L = engineList(engine)
%ENGINELIST The published accessories of an engine.
%   L = gbd.agb.engineList(engine) for the id of an engine of gbd.lib.engines:
%     engine         the id, char
%     rgb            the accessories the reduction gearbox drives: rows of
%                    data/agb/accessories.csv (gbd.agb.data)
%     own            the accessories on the gearbox of the engine itself, the same columns
%     free_turbine   1 when an accessory is driven by a gas generator, which then turns apart
%                    from the propeller; 0 when none is (one shaft); NaN without a list
%   The rows are those of this engine only. A value nobody published is NaN or "". ratio is
%   the speed over that of ref: the power turbine (the engine's output shaft), the gas
%   generator or the propeller. applies_to names the model a value was published for,
%   relation is 'own' when that is this engine and 'family' when it is a near relative.
%   An engine without a list, the user's own for instance, gives tables of no rows; so does
%   no engine at all ('' or []).

T = gbd.agb.data('accessories');
if isempty(engine)
    engine = '';                % char(string([])) has no row to compare with
end
engine = char(string(engine));
T = T(T.engine == string(engine), :);
L = struct('engine', engine, 'rgb', T(T.on == "rgb", :), 'own', T(T.on == "engine", :), 'free_turbine', NaN);
if height(T) > 0
    L.free_turbine = double(any(T.ref == "gas"));
end
end
