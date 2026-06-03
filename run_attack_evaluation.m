%% run_attack_evaluation.m
% Main script for CFSI attack evaluation.
%
% This script evaluates how much mobility semantics can be inferred from
% different RSU-visible cohorting signals O_i. It implements the attack
% metrics used in the paper:
%   1) Home-like region accuracy Acc_h(r)
%   2) Work-like region accuracy Acc_w(r)
%   3) Sensitive-region proximity AUC
%   4) Cross-window linkage AUC
%
% The compared signal types represent different exposed cohorting channels:
%   raw          : raw trajectory-derived visit evidence
%   perturbed    : perturbed trajectory-derived visit evidence
%   histogram    : visit-frequency vector x_i
%   embedding    : low-dimensional mobility embedding e_i
%   cluster      : exposed cluster/cohort label chi_i
%   ldp          : LDP-CohortFL protected symbol y_i

clear; clc; close all;

cfg = cfg_attack_eval();
rng(cfg.seed);

fprintf('\n================ CFSI Attack Evaluation ================\n');
fprintf('Dataset directory: %s\n', cfg.dataDir);
fprintf('Grid: %d x %d\n', cfg.gridSize, cfg.gridSize);
fprintf('Max users: %d\n', cfg.maxUsers);

%% 1. Load GeoLife users
users = load_geolife_users(cfg.dataDir, cfg.maxUsers, cfg.maxPointsPerUser);

%% 2. Build grid, trajectories, windows, and ground-truth semantic anchors
dataset = build_mobility_dataset(users, cfg);

fprintf('\nLoaded valid users: %d\n', dataset.N);
fprintf('Grid cells m = %d\n', dataset.m);
fprintf('Home/work ground truth derived from timestamped stay patterns.\n');

%% 3. Evaluate CFSI for each RSU-visible cohorting signal
signalTypes = {'raw', 'perturbed', 'histogram', 'embedding', 'cluster', 'ldp'};

results = struct([]);
for s = 1:numel(signalTypes)
    cfg.signalType = signalTypes{s};

    fprintf('\n--- Evaluating signal type: %s ---\n', cfg.signalType);

    [sigA, sigB, aux] = build_cfsi_signals(dataset, cfg);

    metrics = cfsi_attack_metrics(dataset, sigA, sigB, cfg);

    results(s).signalType = cfg.signalType;
    results(s).AccHome = metrics.AccHome;
    results(s).AccWork = metrics.AccWork;
    results(s).MedHomeKm = metrics.MedHomeKm;
    results(s).MedWorkKm = metrics.MedWorkKm;
    results(s).AUCSensitive = metrics.AUCSensitive;
    results(s).AUCLink = metrics.AUCLink;
    results(s).MeanLinkPos = metrics.MeanLinkPos;
    results(s).MeanLinkNeg = metrics.MeanLinkNeg;

    if isfield(aux, 'ldp')
        results(s).epsilon_c = aux.ldp.epsilon_c;
        results(s).B = aux.ldp.B;
        results(s).pstar = aux.ldp.pstar;
        results(s).qstar = aux.ldp.qstar;
        results(s).p_over_q = aux.ldp.pstar / aux.ldp.qstar;
    else
        results(s).epsilon_c = NaN;
        results(s).B = NaN;
        results(s).pstar = NaN;
        results(s).qstar = NaN;
        results(s).p_over_q = NaN;
    end

    fprintf('Acc_h(r): %.4f\n', metrics.AccHome);
    fprintf('Acc_w(r): %.4f\n', metrics.AccWork);
    fprintf('Sensitive AUC: %.4f\n', metrics.AUCSensitive);
    fprintf('Linkage AUC: %.4f\n', metrics.AUCLink);
end

%% 4. Save results
if ~exist(cfg.outDir, 'dir')
    mkdir(cfg.outDir);
end

T = struct2table(results);
disp(T);

writetable(T, fullfile(cfg.outDir, 'cfsi_attack_results.csv'));

%% 5. Plot attack results
plot_attack_results(T, cfg);

fprintf('\nSaved results to: %s\n', cfg.outDir);
fprintf('=========================================================\n');
