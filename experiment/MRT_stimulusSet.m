function MRT_stimulusSet(SbjNo)

    % Set image folder
    imageFolder_MRT = fullfile(fileparts(mfilename('fullpath')), 'MRT_images');  % stimuli not included, see README


    % Load images into StimulusSet_MRT struct
    StimulusSet_MRT = struct('image', {}, 'imageID', {});
    for i = 1:24
        filename = fullfile(imageFolder_MRT, sprintf('%d.png', i));
        img = imread(filename);
        StimulusSet_MRT(i).image = img;
        StimulusSet_MRT(i).imageID = i;
    end

    % Shuffle the stimulus set
    StimulusSet_MRT = StimulusSet_MRT(randperm(length(StimulusSet_MRT)));

    % Load intro and practice images
    MRT_intro = imread(fullfile(imageFolder_MRT, '25.png'));
    MRT_practice = imread(fullfile(imageFolder_MRT, '26.png'));

    assignin('base', 'StimulusSet_MRT', StimulusSet_MRT);
    assignin('base', 'MRT_intro', MRT_intro);
    assignin('base', 'MRT_practice', MRT_practice);
    assignin('base', 'imageFolder_MRT', imageFolder_MRT);


    save(['sbj' num2str(SbjNo) '_StimulusSet_MRT.mat'], 'StimulusSet_MRT');
end

