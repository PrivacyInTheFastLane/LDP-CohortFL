function plot_attack_results(T, cfg)
% plot_attack_results
% Generates paper-ready summary plots for attack evaluation.

if ~exist(cfg.outDir, 'dir')
    mkdir(cfg.outDir);
end

labels = string(T.signalType);

%% Plot 1: Semantic inference accuracy
figure('Color', 'w', 'Position', [100 100 900 360]);
Y = [T.AccHome, T.AccWork];

bar(Y);
grid on;
set(gca, 'XTickLabel', labels, 'FontName', 'Times New Roman', 'FontSize', 12);
ylabel('Distance-tolerant accuracy');
legend({'Acc_h(r)', 'Acc_w(r)'}, 'Location', 'northoutside', 'Orientation', 'horizontal');
title('CFSI Home/Work Inference');

saveas(gcf, fullfile(cfg.outDir, 'attack_home_work_accuracy.png'));
saveas(gcf, fullfile(cfg.outDir, 'attack_home_work_accuracy.pdf'));

%% Plot 2: Sensitive and linkage AUC
figure('Color', 'w', 'Position', [100 100 900 360]);
Y = [T.AUCSensitive, T.AUCLink];

bar(Y);
grid on;
hold on;
yline(0.5, '--', 'Chance level', 'FontName', 'Times New Roman');
hold off;

set(gca, 'XTickLabel', labels, 'FontName', 'Times New Roman', 'FontSize', 12);
ylabel('AUC');
legend({'AUC_{sens}', 'AUC_{link}'}, 'Location', 'northoutside', 'Orientation', 'horizontal');
title('CFSI Sensitive-Proximity and Linkage Leakage');

saveas(gcf, fullfile(cfg.outDir, 'attack_auc_summary.png'));
saveas(gcf, fullfile(cfg.outDir, 'attack_auc_summary.pdf'));

%% Plot 3: Median distance error
figure('Color', 'w', 'Position', [100 100 900 360]);
Y = [T.MedHomeKm, T.MedWorkKm];

bar(Y);
grid on;
set(gca, 'XTickLabel', labels, 'FontName', 'Times New Roman', 'FontSize', 12);
ylabel('Median distance error (km)');
legend({'Home error', 'Work error'}, 'Location', 'northoutside', 'Orientation', 'horizontal');
title('Median Semantic Inference Error');

saveas(gcf, fullfile(cfg.outDir, 'attack_distance_error.png'));
saveas(gcf, fullfile(cfg.outDir, 'attack_distance_error.pdf'));

end
