
%%%% Data Wrangling Code %%%%


%% Whole Data

% Open the files based on SbjNo

% Initialize global containers
all_mrt = [];
all_sat = [];
all_sca = [];
all_vviq = [];
all_surp = [];

headers_mrt = {'ID', 'image', 'response1', 'response2', 'RT1', 'RT2'};
headers_sat = {'ID', 'block', 'trial', 'imageID', 'sat_response', 'targetSat', 'sat_accuracy', 'sat_deviationRate', 'sat_RT'};
headers_sca = {'ID', 'block', 'trial', 'cd_setSize', 'cd_change', 'cd_accuracy', 'cd_RT', 'image', 'imageID' 'scale_response', 'scale_targetScale', 'scale_accuracy', 'scale_deviationRate'};
headers_vviq = {'ID', 'rating', 'RT'};
headers_surp = {'ID', 'response', 'RT', 'imageID'};


for sbjNo = 1:58

    sbj = sbjNo;
    
    wd = [fullfile(fileparts(mfilename('fullpath')), 'Data', ['Sbj_' num2str(sbj)]) filesep];  % raw per-participant folders (not shared)

    if isempty(dir([wd '*']))
        continue;
    end    

    try
        fprintf('Loading file for subject %d\n', sbj);
        load([wd 'sbj' num2str(sbj) '_surpriseTest.mat']); % Load MRT
        load([wd 'sbj' num2str(sbj) '_wholedata.mat']); % Load wholedata
        load([wd 'sbj' num2str(sbj) '_VVIQ_data.mat']); % Load VVIQ
        load([wd 'sbj' num2str(sbj) '_MRT_data.mat']); % Load MRT
        
    catch
        fprintf('Failed to load file for subject %d\n', sbj);
        continue; % Skip to next iteration
    end    
 
    
    % Convert MRT_data struct into a matrix
    image_numbers = [MRT_data.image_number];
    responses1 = [MRT_data.response1];
    responses2 = [MRT_data.response2];
    rts1 = [MRT_data.rt1];
    rts2 = [MRT_data.rt2];
    id = repmat(sbj, length(image_numbers), 1);
    
    sbj_mrt = [id'; image_numbers; responses1; responses2; rts1; rts2]'; % Combine them
    
    % VVIQ data is already a matrix.
    % Add subject ID as the first column to VVIQ data
    id_col = repmat(sbj, size(VVIQ_data, 1), 1);
    sbj_vviq = [id_col, VVIQ_data];

    % Surprise data is already a matrix.
    % Number of entries
    n = numel(surpriseTest);
    
    % Extract fields manually
    responses = [surpriseTest.response]';        % Numeric column
    RTs = [surpriseTest.RT]';                    % Numeric column
    imageIDs = str2double({surpriseTest.imageID}');  % Column vector of numbers    
    % Create subject ID column
    id_col = repmat(sbj, n, 1);                  % Numeric subject ID
    
    % Combine into cell array
    sbj_surp = [id_col, responses, RTs, imageIDs];
    
        
    %% Convert wholedata struct into a matrix
    
    nTrialsTotal = length(data(1).experimentalPhase) + length(data(2).experimentalPhase) +length(data(3).experimentalPhase);
    % Preallocate output matrix
    %scaling = zeros(nTrials, 9);
    
    % Preallocate a large enough array to hold all trials
    sbj_saturation = [];
    
    % Preallocate output matrix
    sbj_scaling = [];
    
    
    for iBlock = 1:3
        % Extract the cell array
        satCell = data(iBlock).SaturationTest_Resp;
    
        % Convert to string, then to numeric
        satCellStr = string(satCell);
        satMat = str2double(satCellStr);  % size: nTrials x 6
    
        % Add block index column and trial number column, id Column
        nTrials = size(satMat, 1);
        id = repmat(sbj, nTrials, 1);
        blockCol = repmat(iBlock, nTrials, 1);
        trialCol = (1:nTrials)';
    
        % Combine: [BlockNumber, TrialNumber, imageID, response, targetSat, accuracy, deviationRGB, RT]
        fullMat = [id, blockCol, trialCol, satMat];
    
        % Append to master matrix
        sbj_saturation = [sbj_saturation; fullMat];
    
        % ScalingTest Data
        nTrials = length(data(iBlock).experimentalPhase);
        scaling = zeros(nTrials, 10);
    
        for i = 1:nTrials
        
            % Get the structs
            if ~isempty(data(iBlock).experimentalPhase)
                cdData = data(iBlock).experimentalPhase(i).CD_trialData;
                scaleData = data(iBlock).experimentalPhase(i).scalingTestOutput;
            
                % Extract required fields
                setSize       = cdData.setSize;
                change        = cdData.change;
                cd_accuracy   = cdData.accuracy;
                cd_rt         = cdData.rt;
                
                imageID       = scaleData.imageID;
                response      = scaleData.response;
                image = scaleData.imageID;

    
                % Extract all IDs from the StimulusSet
                allIDs = {data(1).StimulusSet.ID}; % Use this if ID is a string or char
                imageID_str = num2str(imageID);
                % Find the index where the imageID matches
                imageIndex = iBlock *12 -12 + imageID;
                
                imageID = data(1).StimulusSet(imageIndex).ID;

                startIdx = (iBlock-1)*12 + 1;
                endIdx = iBlock*12;

                minScale = 1;
                maxScale = 1.5;
                numSteps_scaling = 128;

                scaling_index = response;
                responseScale = minScale + (scaling_index - 1) * (maxScale- minScale) / (numSteps_scaling - 1);
                response = responseScale;
    
                minScale_target = 1;
                maxScale_target = 1.6;
                numSteps_scaling = 128;
                targetIndex = data(1).StimulusSet(imageIndex).scaleIdx;
                scaleIdx = targetIndex;
                targetScale = minScale_target + (scaleIdx - 1) * (maxScale_target - minScale_target) / (numSteps_scaling - 1);
    
                scale_accuracy = scaleData.accuracy;
                deviationRate  = response-targetScale;
                imageID = str2double(imageID);
    
            else
                % If experimentalPhase is empty, assign NaNs
                setSize = NaN;
                change = NaN;
                cd_accuracy = NaN;
                cd_rt = NaN;
                image = NaN;
                imageID = NaN;
                response = NaN;

                % Also make sure the following are defined if used
                targetScale = NaN;
                scale_accuracy = NaN;
                deviationRate = NaN;
            end
            % Store in matrix
            scaling(i, :) = [
                setSize, change, cd_accuracy, cd_rt, ...
                image, imageID, response, targetScale, scale_accuracy, deviationRate
                ];

        end
    
        % Add block index column and trial number column
        id = repmat(sbj, nTrials, 1);
        blockCol = repmat(iBlock, nTrials, 1);
        trialCol = (1:nTrials)';
    
        scalingFull = [id, blockCol, trialCol, scaling];
        sbj_scaling = [sbj_scaling; scalingFull];
    end
    %%
    writematrix(sbj_mrt, 'sbj_mrt.csv');
    writematrix(sbj_saturation, 'sbj_saturation.csv');
    writematrix(sbj_scaling, 'sbj_scaling.csv');
    writematrix(sbj_surp, 'sbj_surp.csv');


    % Append to global matrices
    all_mrt   = [all_mrt; sbj_mrt];
    all_sat   = [all_sat; sbj_saturation];
    all_sca   = [all_sca; sbj_scaling];
    all_vviq  = [all_vviq; sbj_vviq]; 
    all_surp =  [all_surp; sbj_surp];
    

    % Combine headers with data
    cell_mrt = [headers_mrt; num2cell(sbj_mrt)];
    cell_sat = [headers_sat; num2cell(sbj_saturation)];
    cell_sca = [headers_sca; num2cell(sbj_scaling)];
    cell_vviq = [headers_vviq; num2cell(sbj_vviq)];
    cell_surp = [headers_surp; num2cell(sbj_surp)];
    
    % Write to CSV
    % Example: sbj = 3 or sbj = '03'
    filename_mrt  = sprintf('sbj_%s_mrt.csv',  num2str(sbj));
    filename_sat  = sprintf('sbj_%s_sat.csv',  num2str(sbj));
    filename_sca  = sprintf('sbj_%s_sca.csv',  num2str(sbj));
    filename_vviq = sprintf('sbj_%s_vviq.csv', num2str(sbj));
    filename_surp = sprintf('sbj_%s_surp.csv', num2str(sbj));

    
    % Write CSVs
    writecell(cell_mrt,  [wd filename_mrt]);
    writecell(cell_sat,  [wd filename_sat]);
    writecell(cell_sca,  [wd filename_sca]);
    writecell(cell_vviq, [wd filename_vviq]);
    writecell(cell_surp, [wd filename_surp]);

end

% Combine headers with data
combined_mrt  = [headers_mrt;  num2cell(all_mrt)];
combined_sat  = [headers_sat;  num2cell(all_sat)];
combined_sca  = [headers_sca;  num2cell(all_sca)];
combined_vviq = [headers_vviq; num2cell(all_vviq)];
combined_surp = [headers_surp; num2cell(all_surp)];


% Write combined CSVs
writecell(combined_mrt,  'all_mrt_data.csv');
writecell(combined_sat,  'all_saturation_data.csv');
writecell(combined_sca,  'all_scaling_data.csv');
writecell(combined_vviq, 'all_vviq_data.csv');
writecell(combined_surp, 'all_surp_data.csv');

% end
% Number of trials (rows)












    




