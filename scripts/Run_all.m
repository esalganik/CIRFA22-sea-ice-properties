clc; close all; clear;

% Run from any working directory using paths relative to this repository.
scriptDir = fileparts(mfilename('fullpath'));
projectRoot = fileparts(scriptDir);
addpath(scriptDir);

fprintf('\nStep 1/5: Process SIMBA data...\n');
A01_CIRFA_SIMBA(projectRoot);

fprintf('\nStep 2/5: Process CIRFA cores...\n');
A02_CIRFA_full_data(projectRoot);

fprintf('\nStep 3/5: Export publication products...\n');
A03_CIRFA_export(projectRoot);

fprintf('\nStep 4/5: Export profile figures...\n');
A04_CIRFA_plot_profiles(projectRoot);

fprintf('\nStep 5/5: Export sampling-site map...\n');
A05_CIRFA_site_map(projectRoot);

fprintf('\nCIRFA processing completed.\n');