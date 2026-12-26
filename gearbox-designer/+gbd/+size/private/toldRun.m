function res = toldRun(params, options, progress)
%TOLDRUN A run of the settling that says how far it is and that the user can stop.
%   res = toldRun(params, options, progress) is gbd.run(params, options{:}) with the option
%   'Progress'. gbd.run makes a message of an error that progress raises, and the settling would take
%   that for a run without a design. The error is raised again here instead.

halt = [];
res = gbd.run(params, options{:}, 'Progress', @told);
if ~isempty(halt)
    rethrow(halt);
end

    function told(code, k, K)
        try
            progress(code, k, K);
        catch err
            halt = err;
            rethrow(err);
        end
    end
end
