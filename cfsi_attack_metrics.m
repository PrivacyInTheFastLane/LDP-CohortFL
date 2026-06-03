function metrics = cfsi_attack_metrics(dataset, sigA, sigB, cfg)
% cfsi_attack_metrics
% Implements the CFSI attack metrics:
%
%   Acc_h(r) = fraction of users whose inferred home cell is within radius r
%   Acc_w(r) = fraction of users whose inferred work cell is within radius r
%   AUC_sens = probability sensitive cell score > non-sensitive cell score
%   AUC_link = probability same-user linkage score > different-user score

N = dataset.N;

homePred = zeros(N, 1);
workPred = zeros(N, 1);
homeTrue = zeros(N, 1);
workTrue = zeros(N, 1);

homeDistKm = zeros(N, 1);
workDistKm = zeros(N, 1);

%% 1. Home/work inference
for i = 1:N
    [~, homePred(i)] = max(sigA(i).homeScore);
    [~, workPred(i)] = max(sigA(i).workScore);

    homeTrue(i) = dataset.user(i).homeCell;
    workTrue(i) = dataset.user(i).workCell;

    homeDistKm(i) = cell_distance_km(dataset, homePred(i), homeTrue(i));
    workDistKm(i) = cell_distance_km(dataset, workPred(i), workTrue(i));
end

metrics.AccHome = mean(homeDistKm <= cfg.evalRadiusKm);
metrics.AccWork = mean(workDistKm <= cfg.evalRadiusKm);
metrics.MedHomeKm = median(homeDistKm);
metrics.MedWorkKm = median(workDistKm);

%% 2. Sensitive-region proximity AUC
sensScores = [];
sensLabels = [];

for i = 1:N
    labels = dataset.user(i).sensitiveMask(:);
    scores = sigA(i).sensScore(:);

    sensScores = [sensScores; scores];
    sensLabels = [sensLabels; labels];
end

metrics.AUCSensitive = binary_auc(sensScores, sensLabels);

%% 3. Cross-window linkage AUC
S = zeros(N, N);
for i = 1:N
    for j = 1:N
        S(i, j) = cosine_similarity(sigA(i).linkVec, sigB(j).linkVec);
    end
end

linkScores = [];
linkLabels = [];

for i = 1:N
    for j = 1:N
        linkScores = [linkScores; S(i, j)];
        linkLabels = [linkLabels; double(i == j)];
    end
end

metrics.AUCLink = binary_auc(linkScores, linkLabels);

posScores = linkScores(linkLabels == 1);
negScores = linkScores(linkLabels == 0);

metrics.MeanLinkPos = mean(posScores);
metrics.MeanLinkNeg = mean(negScores);

end
