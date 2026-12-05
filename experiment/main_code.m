%% For the PTB screen error, I add ptb's path to here.
% addpath(genpath('<path to Psychtoolbox>'));  % only if Psychtoolbox is not already on the path
% setup_screen;
setup_screen(2,0,0);  %%% Important make this (2,0,0) in the real experiment

data = {};  

% Original Stimulus Set Preparation
DrawFormattedText(window, [
   '\n\nPlease wait for the next screen...'], 'center', screenData.yPos, [0, 0, 0]);  % Black color
Screen('Flip', window);

stimulusSet;

original_StimulusSet;

MRT_stimulusSet(SbjNo);

DrawFormattedText(window, [
   '\n\nPlease wait a few more...'], 'center', screenData.yPos, [0, 0, 0]);  % Black color
Screen('Flip', window);
% The following takes a lot of time
save(['sbj' num2str(SbjNo) '_stimulusSets.mat'], 'StimulusSet', 'originalStimulusSet', 'StimulusSet_MRT');


% Main Loop
for iBlock= 1:3
    startIdx = (iBlock-1)*12 + 1;
    endIdx = iBlock*12;

    % Encoding Phase
    encoding_phase;

    % % Saturation Testing Phase
    saturationTesting_phase2;
    data(iBlock).SaturationTest_Resp = SaturationTest_Resp;
    save(['sbj' num2str(SbjNo) '_block' num2str(iBlock) '_saturationTesting_phase.mat'], 'data');
    %
    % % Experimental Phase
    ExperimentalPhase;
    data(iBlock).experimentalPhase = experimentalPhase;
    save(['sbj' num2str(SbjNo) '_block' num2str(iBlock) '_experimental_phase.mat'], 'data');
    %
    %
    % % 3. satırdaki hücreyi al (CD görevine ait satır)
    phaseRow = [data(iBlock).experimentalPhase.CD_trialData];
    %
    %
    % % ve gönder:
    showCDFeedback_fromCellColumn(window, screenData, phaseRow, iBlock);

    DrawFormattedText(window, '\n\nPlease wait for the next screen...', 'center', screenData.yPos, [0, 0, 0]);  % Black color
    Screen('Flip', window);

    % Mental Rotation Test
    if iBlock < 3
        runMRT;
        data(iBlock).MRT_data = MRT_data;
    else
        data(iBlock).MRT_data = NaN;
    end

end

%%
VVIQ_m;
%% Surprise Task
surprise_Test;

save(['sbj' num2str(SbjNo) '_wholedata.mat'], 'data');

sca;

% **Temizle ve kapat**
Screen('CloseAll');



%-------function----

function showCDFeedback_fromCellColumn(window, screenData, phaseRow, iBlock)

    [~, numTrials] = size(phaseRow);
    RTs = [];
    correct = [];
    
    for i = 1:numTrials
        trialStruct = phaseRow(1, i);
    
        % Geçerli rt ve accuracy değerlerini kontrol et
        if isfield(trialStruct, "rt") && isfield(trialStruct, "accuracy") ...
                && ~isnan(trialStruct.rt) && ~isnan(trialStruct.accuracy)

            RTs(end+1) = trialStruct.rt;
            correct(end+1) = trialStruct.accuracy;
        end
    end


    meanRT = mean(RTs);
    accuracyPercent = mean(correct) * 100;

    feedbackText = sprintf(['\n\nChange Detection Task Performance (Block %d):' ...
        '\n\nMean Reaction Time: %.2f seconds' ...
        '\nAccuracy: %.1f%%' ...
        '\n\nPlease press the SPACEBAR to continue.'], ...
        iBlock, meanRT, accuracyPercent);

    
    DrawFormattedText(window, feedbackText, 'center', screenData.yPos, [0 0 0]);
    Screen('Flip', window);
    KbStrokeWait;
end

