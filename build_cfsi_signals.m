function [sigA, sigB, aux] = build_cfsi_signals(dataset, cfg)
% build_cfsi_signals
% Builds RSU-visible attack representations for different cohorting signals.
%
% For each vehicle and each participation window, the output structure has:
%   homeScore : cell-level score for home-like inference
%   workScore : cell-level score for work-like inference
%   sensScore : cell-level score for sensitive proximity inference
%   linkVec   : vector used for cross-window linkage
%
% This implements v_i = phi(O_i) in the paper.

N = dataset.N;
m = dataset.m;
g = dataset.gridSize;

sigA = repmat(empty_signal(m), N, 1);
sigB = repmat(empty_signal(m), N, 1);
aux = struct();

switch lower(cfg.signalType)

    case 'raw'
        for i = 1:N
            u = dataset.user(i);

            sigA(i) = make_signal_from_hist(u.histA, u.nightHist, u.workHist);
            sigB(i) = make_signal_from_hist(u.histB, u.nightHist, u.workHist);
        end

    case 'perturbed'
        for i = 1:N
            u = dataset.user(i);

            cellsA = perturb_cells(u.cells(u.idxA), g, cfg.perturbStdCells);
            cellsB = perturb_cells(u.cells(u.idxB), g, cfg.perturbStdCells);

            hA = normalized_hist(cellsA, m);
            hB = normalized_hist(cellsB, m);

            sigA(i) = make_signal_from_hist(hA, hA, hA);
            sigB(i) = make_signal_from_hist(hB, hB, hB);
        end

    case 'histogram'
        for i = 1:N
            u = dataset.user(i);

            sigA(i) = make_signal_from_hist(u.histA, u.histA, u.histA);
            sigB(i) = make_signal_from_hist(u.histB, u.histB, u.histB);
        end

    case 'embedding'
        H_A = zeros(N, m);
        H_B = zeros(N, m);

        for i = 1:N
            H_A(i, :) = dataset.user(i).histA;
            H_B(i, :) = dataset.user(i).histB;
        end

        H_all = [H_A; H_B];
        mu = mean(H_all, 1);
        X = H_all - mu;

        [~, ~, V] = svd(X, 'econ');
        d = min(cfg.embeddingDim, size(V, 2));
        basis = V(:, 1:d);

        ZA = (H_A - mu) * basis;
        ZB = (H_B - mu) * basis;

        reconA = max(0, ZA * basis' + mu);
        reconB = max(0, ZB * basis' + mu);

        for i = 1:N
            sigA(i) = make_signal_from_hist(normalize_row(reconA(i, :)), ...
                                            normalize_row(reconA(i, :)), ...
                                            normalize_row(reconA(i, :)));
            sigB(i) = make_signal_from_hist(normalize_row(reconB(i, :)), ...
                                            normalize_row(reconB(i, :)), ...
                                            normalize_row(reconB(i, :)));
        end

        aux.embeddingDim = d;

    case 'cluster'
        H_A = zeros(N, m);
        H_B = zeros(N, m);

        for i = 1:N
            H_A(i, :) = dataset.user(i).histA;
            H_B(i, :) = dataset.user(i).histB;
        end

        [labA, centA] = simple_kmeans_local(H_A, cfg.numClusters, cfg.kmeansMaxIter);
        [labB, centB] = simple_kmeans_local(H_B, cfg.numClusters, cfg.kmeansMaxIter);

        for i = 1:N
            cA = labA(i);
            cB = labB(i);

            repA = normalize_row(centA(cA, :));
            repB = normalize_row(centB(cB, :));

            oneA = one_hot(cA, cfg.numClusters);
            oneB = one_hot(cB, cfg.numClusters);

            sigA(i) = make_signal_from_hist(repA, repA, repA);
            sigB(i) = make_signal_from_hist(repB, repB, repB);

            sigA(i).linkVec = oneA;
            sigB(i).linkVec = oneB;
        end

        aux.numClusters = cfg.numClusters;

    case 'ldp'
        H_A = zeros(N, m);
        H_B = zeros(N, m);
        S = zeros(N, m);

        for i = 1:N
            H_A(i, :) = dataset.user(i).histA;
            H_B(i, :) = dataset.user(i).histB;
            S(i, :) = dataset.user(i).sensitiveMask;
        end

        R = randn(m, cfg.lshBits);

        yA = zeros(N, 1);
        yB = zeros(N, 1);
        betaA = zeros(N, 1);
        betaB = zeros(N, 1);

        for i = 1:N
            [yA(i), betaA(i), info] = ldp_cohortfl_symbol(H_A(i, :), S(i, :), R, cfg);
            [yB(i), betaB(i)] = ldp_cohortfl_symbol(H_B(i, :), S(i, :), R, cfg);
        end

        % Under LDP-CohortFL, the RSU receives only y_i. It has no
        % cell-level evidence, so semantic scores are non-informative.
        uniformScore = ones(1, m) / m;

        for i = 1:N
            sigA(i) = make_signal_from_hist(uniformScore, uniformScore, uniformScore);
            sigB(i) = make_signal_from_hist(uniformScore, uniformScore, uniformScore);

            sigA(i).linkVec = one_hot(yA(i), cfg.B);
            sigB(i).linkVec = one_hot(yB(i), cfg.B);
        end

        aux.ldp = info;
        aux.yA = yA;
        aux.yB = yB;
        aux.betaA = betaA;
        aux.betaB = betaB;

        fprintf('LDP check: p*/q* = %.4f, exp(epsilon_c) = %.4f\n', ...
            info.pstar / info.qstar, exp(cfg.epsilon_c));

    otherwise
        error('Unknown signal type: %s', cfg.signalType);
end

end

function s = empty_signal(m)
s.homeScore = zeros(1, m);
s.workScore = zeros(1, m);
s.sensScore = zeros(1, m);
s.linkVec = zeros(1, m);
end

function s = make_signal_from_hist(genericHist, homeHist, workHist)
genericHist = normalize_row(genericHist);
homeHist = normalize_row(homeHist);
workHist = normalize_row(workHist);

s.homeScore = homeHist;
s.workScore = workHist;
s.sensScore = genericHist;
s.linkVec = genericHist;
end

function y = one_hot(idx, K)
y = zeros(1, K);
idx = max(1, min(K, idx));
y(idx) = 1;
end
