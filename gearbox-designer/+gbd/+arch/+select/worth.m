function share = worth(S)
%WORTH The share by which a design has to be lighter for a search to go on for it.
%   share = gbd.arch.select.worth(S): S are the inputs of a run (gbd.run). It is the one
%   limit of all searches (gbd.calc.shared.leastGain), 1 %: a choice of the app, as the estimates of an
%   early design do not tell less and the user waits for the search. With the complete proof it is 0.

share = gbd.calc.shared.leastGain();
if gbd.arch.select.complete(S)
    share = 0;
end
end
