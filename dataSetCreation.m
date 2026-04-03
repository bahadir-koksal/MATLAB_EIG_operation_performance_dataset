% NYCU AI Project #1: Hardware Performance Dataset Generator
% Objective: dataset creation by matrix operations and resulting processing time 

clear;
clc;

% --- Configuration ---
total_samples = 444; 
filename = 'dataset.csv';
N_range = [400, 4000];

% Pre-allocate results matrix
% Features: [N, Sparsity, IsSingle, AvailRAM_GB, CPULoad, time]
dataset = zeros(total_samples, 6);

fprintf('Starting data collection \n');

for i = 1:total_samples
    % 1. Randomize Features
    N = randi(N_range);                   % Matrix size
    density = 0.05 + (0.45 * rand());     % Sparsity (full(A) used in operation!!)
    isSingle = rand() > 0.5;              % Precision toggle
    
    % 2. Capture Real-Time System State
    [~, mem] = memory;
    availRAM = mem.PhysicalMemory.Available / (1024^3); 
    
    [~, load_raw] = system('powershell -Command "Get-CimInstance Win32_Processor | Select-Object -ExpandProperty LoadPercentage"');
    cpuLoad = str2double(regexp(load_raw, '\d+', 'match'));
    if isempty(cpuLoad) || isnan(cpuLoad)
        cpuLoad = 0; 
    end
    
    % 3. Generate Matrix
    if isSingle
        A = rand(N, N, 'single');
    else
        A = rand(N, N); %double-precision matrix
    end
    A(rand(N, N) > density) = 0;
    
    % 4. Measure Operation Eigenvalue Decomposition
    try
        tic;
        eig(full(A)); %converting full(A) make sures sparse matrices treaded as dense matrices. No use for sparsity feature.
        execTime = toc;
    catch
        execTime = NaN; % If something does not work
    end
    
    % 5. Store data
    dataset(i, :) = [N, density, double(isSingle), availRAM, cpuLoad, execTime];
    
    % Progress Update
    if mod(i, 25) == 0
        fprintf('Collected %d/%d samples \n', i, total_samples);
    end
end

% --- Data Cleaning ---
% Removes any failed samples (NaN) (I dont expect any NaN)
dataset = dataset(~any(isnan(dataset), 2), :);

% Convert to Table for easy CSV export
T = array2table(dataset, 'VariableNames', ...
    {'MatrixSize', 'Sparsity', 'IsSingle', 'AvailRAM_GB', 'CPULoad_Pct', 'ExecTime_Sec'});

writetable(T, filename);
fprintf('\nSuccess! Final count: %d samples.\n', size(dataset, 1));