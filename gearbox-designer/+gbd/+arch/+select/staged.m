function in = staged(in, o)
%STAGED The inputs of an architecture run whose module and width come from a design.
%   in = gbd.arch.select.staged(in, o)
%
%   in are the sizing inputs and o the options of the run (runOptions). With a chosen
%   design in gets its stages and the goal it was found for (stage, goal), and after a search
%   over every width (o.wide) those of the lightest design and variants, the number of
%   combinations of teeth, modules and widths of that search. A design kept from such a search (o.keep)
%   gets its own stages and the number of that search. The entries of the trace then
%   say where module and width come from (gbd.arch.stage.shown). Else in is returned as it is.

if ~isempty(o.choice)
    [in.stage, in.goal] = deal(o.choice.stage, o.choice.goal);
    if ~isempty(o.keep)
        in.variants = o.keep.in.variants;
    end
elseif ~isempty(o.wide)
    [in.stage, in.goal, in.variants] = deal(o.wide.designs(o.wide.best).stage, 'mass', o.wide.variants);
end
end
