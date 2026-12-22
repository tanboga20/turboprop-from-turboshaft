function s = states()
%STATES The states of a step of the library run, the one that needs most attention first.
%   s = gbd.accept.states() is the cellstr
%     'error'          the step stopped on an error of the app
%     'finding'        it ran, and the design has something to look at
%     'not_evaluated'  it could not be judged; the reason says what was missing
%     'ok'             it ran and nothing stood out
%     'skipped'        it was not run: the app or the design has nothing to run it on, or the
%                      run was stopped
%   Their words are accept_state_<state> of data/strings/accept.csv.

s = {'error', 'finding', 'not_evaluated', 'ok', 'skipped'};
end
