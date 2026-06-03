function cfg = cfg_attack_eval()
% cfg_attack_eval
% Configuration for CFSI attack evaluation.
%
% Edit cfg.dataDir to point to the GeoLife "Data" folder, for example:
% C:\Users\hp\OneDrive\Desktop\Cohort\Geolife Trajectories 1.3\Geolife Trajectories 1.3\Data

cfg = struct();

%% Dataset path
cfg.dataDir = 'C:\Users\hp\OneDrive\Desktop\Cohort\Geolife Trajectories 1.3\Geolife Trajectories 1.3\Data';

%% General settings
cfg.seed = 7;
cfg.maxUsers = 50;
cfg.maxPointsPerUser = 20000;
cfg.gridSize = 50;

%% Time windows used to define semantic anchors
cfg.nightHours = [0, 1, 2, 3, 4, 5, 6];
cfg.workHours = [9, 10, 11, 12, 13, 14, 15, 16, 17];

%% Attack tolerance
% Home/work inference is counted correct if predicted cell is within this
% radius of the ground-truth cell.
cfg.evalRadiusKm = 1.0;

%% Sensitive proximity setting
% Cells within this many grid steps of home/work are treated as sensitive.
cfg.sensitiveRadiusCells = 2;

%% Perturbation setting for perturbed-trajectory baseline
cfg.perturbStdCells = 1.5;

%% Embedding baseline
cfg.embeddingDim = 8;

%% Cluster baseline
cfg.numClusters = 8;
cfg.kmeansMaxIter = 50;

%% LDP-CohortFL settings
cfg.epsilon_c = 2.0;
cfg.lshBits = 3;                 % k
cfg.B = 2 ^ cfg.lshBits;         % B = 2^k
cfg.maskFloor = 0.15;            % rho for sensitive cells

%% Output directory
cfg.outDir = fullfile(pwd, 'results_attack_eval');

end
