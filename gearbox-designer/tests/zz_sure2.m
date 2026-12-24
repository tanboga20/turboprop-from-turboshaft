function zz_sure2()
% Time of "Hesapla" (search + settling) of the six library engines on this computer, without the profiler.
for id = {'pt6a_1971', 'study_t700', 'ct7_9', 'm601e', 'twd10b', 't56_a1'}
    t = tic; res = gbd.run(gbd.accept.inputsOf(id{1})); a = toc(t);
    t = tic; res = gbd.size.settle(res); b = toc(t);
    fprintf('SURE %s search %.0f s, settling %.0f s, together %.0f s, %.2f kg\n', id{1}, a, b, a + b, gbd.arch.massOf(res.R.best));
end
end
